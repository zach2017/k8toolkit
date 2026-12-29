#!/usr/bin/env bats
# ---------------------------------------------------------------------------
# images.bats - the global image list and the image upgrade scripts
# (scripts/49-image-upgrades), tested with stand-ins for kubectl and helm
# (tests/mocks/bin). No cluster is touched. The image list that the tests
# change is a copy in a temporary folder.
#
# Run: bats tests/bats        (or: scripts/42-testing/run-unit-tests.sh)
# ---------------------------------------------------------------------------

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
  MOCKS="$ROOT/tests/mocks/bin"
  WORK="$(mktemp -d)"
  SYSTEM_PATH="/usr/bin:/bin"
  export TK_MOCK_LOG="$WORK/calls.log"
  : > "$TK_MOCK_LOG"
  export KUBECONFIG="$WORK/no-kubeconfig" TK_NON_INTERACTIVE=1 NO_COLOR=1
  unset TK_MOCK_MODE TK_MOCK_STDOUT TK_MOCK_RULES TK_PROFILE KUBE_CONTEXT TK_DRY_RUN TK_ASSUME_YES TK_DEBUG
  LIST="$WORK/images.yaml"
  cp "$ROOT/config/images.yaml" "$LIST"
  TAB="$(printf '\t')"
}

teardown() { rm -rf "$WORK"; }

script() { printf '%s/%s/%s.sh' "$ROOT" "$(awk -F '\t' -v n="$1" '$1 == n { print $2 }' "$ROOT/lib/common/script-map.tsv")" "$1"; }
tk() {
  local name="$1"
  shift
  PATH="$MOCKS:$SYSTEM_PATH" run bash "$(script "$name")" "$@"
}
# server_calls : calls that would reach a cluster (local "config" lookups left out).
server_calls() { grep -v -e "$(printf 'config\tcurrent-context')" -e "$(printf 'config\tview')" "$TK_MOCK_LOG" || true; }
# One route row as the route listing prints it: a plain gateway route to java-api-server.
route_row() { printf 'demo\tjava-api-server\t0\tg:istio-ingress/demo-gateway,\th:api.demo.local,\tjava-api-server\tp:8080\tw:<no value>\tdestination,\thost,port,\to:<no value>'; }

# lane_rules MAIN_READY NEW_READY NEW_SHARE : answers for single calls (see
# TK_MOCK_RULES in tests/mocks/bin/mock-tool.sh): the Ready pods of the main
# lane and of the new lane (two wanted each), and one gateway route that
# sends NEW_SHARE percent of the requests to the new lane.
lane_rules() {
  local row='demo\tjava-api-server\t0\tg:istio-ingress/demo-gateway,\th:api.demo.local,\t%s\tp:8080\tw:%s\tdestination,weight,\thost,port,\to:<no value>'
  {
    printf 'get deployment java-api-server-candidate \t2\\t%s\n' "$2"
    printf 'get deployment java-api-server \t2\\t%s\n' "$1"
    printf 'get virtualservices.networking.istio.io\t'
    # shellcheck disable=SC2059
    printf "$row" java-api-server "$((100 - $3))"
    printf '%s' '\n'
    # shellcheck disable=SC2059
    printf "$row" java-api-server-candidate "$3"
    printf '\n'
  } > "$WORK/rules"
  export TK_MOCK_RULES="$WORK/rules"
}

# ------------------------------------------------------------ the image list
@test "list-images shows services and pinned platform images without calling any tool" {
  PATH="$SYSTEM_PATH" run bash "$(script list-images)" --image-list "$LIST"
  [ "$status" -eq 0 ]
  [[ "$output" == *"java-api-server"*"application"*"upgrade-image"* ]]
  [[ "$output" == *"keycloak"*"platform"*"upgrade-keycloak"* ]]
  [[ "$output" == *"istiod"*"chart"*"upgrade-istiod"* ]]
  [ ! -s "$TK_MOCK_LOG" ]
}

@test "list-images --kind application leaves out platform images and charts" {
  tk list-images --kind application --image-list "$LIST"
  [ "$status" -eq 0 ]
  [[ "$output" == *"java-home"* ]]
  [[ "$output" != *"keycloak"* ]]
  [[ "$output" != *"chart"* ]]
}

@test "list-images gives exit code 14 when the image list is missing" {
  tk list-images --image-list "$WORK/images.yaml" --kind application
  [ "$status" -eq 0 ]
  rm "$LIST"
  IMAGE_LIST_FILE="$WORK/nope.yaml" tk list-images
  [ "$status" -eq 14 ]
}

@test "set-image-version writes the new version, keeps the old one as previous and touches nothing else" {
  tk set-image-version --name java-api-server --tag 1.0.1 --image-list "$LIST"
  [ "$status" -eq 0 ]
  run diff "$ROOT/config/images.yaml" "$LIST"
  [ "$status" -eq 1 ]
  [ "$(printf '%s\n' "$output" | grep -c '^[<>]')" -eq 4 ]
  [[ "$output" == *'>   current: "1.0.1"'* ]]
  [[ "$output" == *'>   previous: "1.0.0"'* ]]
}

@test "set-image-version --dry-run writes nothing" {
  tk set-image-version --name java-api-server --tag 1.0.1 --image-list "$LIST" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"PREVIEW ONLY"* ]]
  cmp "$ROOT/config/images.yaml" "$LIST"
}

@test "set-image-version refuses the tag latest (2) and an unknown service (6)" {
  tk set-image-version --name java-api-server --tag latest --image-list "$LIST"
  [ "$status" -eq 2 ]
  tk set-image-version --name no-such-service --tag 1.0.1 --image-list "$LIST"
  [ "$status" -eq 6 ]
  cmp "$ROOT/config/images.yaml" "$LIST"
}

@test "a broken entry in the image list stops an upgrade with exit code 14 before the cluster is asked" {
  sed -i.bak 's/steps: "10,50,100"/steps: "10;rm -rf x"/' "$LIST"
  tk upgrade-image --name java-api-server --tag 1.0.1 --image-list "$LIST"
  [ "$status" -eq 14 ]
  [[ "$output" == *"steps"* ]]
  [ -z "$(server_calls)" ]
}

@test "compare-images ends with exit code 20 when a service runs another version than the list says" {
  TK_MOCK_STDOUT="demo${TAB}java-api-server${TAB}java-api-server:0.9.0" tk compare-images --image-list "$LIST"
  [ "$status" -eq 20 ]
  [[ "$output" == *"java-api-server:0.9.0"*"DIFFERENT"* ]]
  [[ "$output" == *"java-home"*"NOT DEPLOYED"* ]]
}

@test "compare-images treats a copy of the image in another registry as the same image" {
  TK_MOCK_STDOUT="demo${TAB}java-api-server${TAB}registry.example.com:5000/java-api-server:1.0.0" tk compare-images --image-list "$LIST" --namespace demo
  [ "$status" -eq 0 ]
  [[ "$output" == *"registry.example.com:5000/java-api-server:1.0.0"*"SAME"* ]]
}

# ------------------------------------------------------------ moving requests
@test "set-image-traffic refuses a share above 100 with exit code 2 and changes nothing" {
  tk set-image-traffic --name java-api-server --percent 150 --image-list "$LIST"
  [ "$status" -eq 2 ]
  [ -z "$(server_calls | grep "$(printf '\tpatch\t')" || true)" ]
}

@test "set-image-traffic patches the route with both lanes and their weights" {
  TK_MOCK_STDOUT="$(route_row)" tk set-image-traffic --name java-api-server --percent 25 --image-list "$LIST"
  [ "$status" -eq 0 ]
  [[ "$output" == *"main lane 75%, new lane 25%"* ]]
  server_calls | grep "$(printf 'patch\tvirtualservices.networking.istio.io\tjava-api-server\t--namespace=demo\t--type=json\t--patch-file=')"
}

@test "set-image-traffic --dry-run sends every route change as a server-side dry run" {
  TK_MOCK_STDOUT="$(route_row)" tk set-image-traffic --name java-api-server --percent 25 --image-list "$LIST" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"DRY RUN"* ]]
  [ "$(server_calls | grep -c "$(printf '\tpatch\t')")" -ge 1 ]
  [ "$(server_calls | grep "$(printf '\tpatch\t')" | grep -c -- '--dry-run=server')" -eq "$(server_calls | grep -c "$(printf '\tpatch\t')")" ]
  [ "$(server_calls | grep "$(printf '\tapply\t')" | grep -v -c -- '--dry-run=server')" -eq 0 ]
}

@test "set-image-traffic without permission gives exit code 5 and says that no route was changed" {
  TK_MOCK_MODE=forbidden tk set-image-traffic --name java-api-server --percent 25 --image-list "$LIST"
  [ "$status" -eq 5 ]
  [[ "$output" == *"No route was changed."* ]]
  [ -z "$(server_calls | grep "$(printf '\tpatch\t')" || true)" ]
}

@test "requests are not sent back to a main lane without a Ready pod (15), and no route is changed" {
  lane_rules 0 2 100
  tk set-image-traffic --name java-api-server --percent 0 --image-list "$LIST"
  [ "$status" -eq 15 ]
  [[ "$output" == *"The main lane of java-api-server has no Ready pod (0 Ready, 2 wanted)"* ]]
  [[ "$output" == *"no route was changed"* ]]
  [ -z "$(server_calls | grep -e "$(printf '\tpatch\t')" -e "$(printf '\tdelete\t')" -e "$(printf '\tapply\t')" || true)" ]
  tk rollback-image-upgrade --name java-api-server --image-list "$LIST" --drain-seconds 0
  [ "$status" -eq 15 ]
  [ -z "$(server_calls | grep -e "$(printf '\tpatch\t')" -e "$(printf '\tuninstall\t')" || true)" ]
}

@test "more requests for the new lane are allowed while the main lane has no Ready pod" {
  lane_rules 0 2 50
  tk set-image-traffic --name java-api-server --percent 100 --image-list "$LIST"
  [ "$status" -eq 0 ]
  [[ "$output" == *"main lane 0%, new lane 100%"* ]]
  server_calls | grep "$(printf '\tpatch\t')"
}

@test "--force sends the requests back to a main lane without a Ready pod and says what that means" {
  lane_rules 0 2 100
  tk set-image-traffic --name java-api-server --percent 0 --image-list "$LIST" --force
  [ "$status" -eq 0 ]
  [[ "$output" == *"--force: the requests are sent there anyway"* ]]
  [[ "$output" == *"main lane 100%, new lane 0%"* ]]
  server_calls | grep "$(printf '\tpatch\t')"
}

@test "going back warns when the main lane has fewer Ready pods than the new lane, and goes on" {
  lane_rules 1 2 100
  tk set-image-traffic --name java-api-server --percent 0 --image-list "$LIST"
  [ "$status" -eq 0 ]
  [[ "$output" == *"The main lane of java-api-server has 1 Ready pod(s); the new lane ran with 2."* ]]
  server_calls | grep "$(printf '\tpatch\t')"
}

@test "check-image-upgrade-prerequisites names an autoscaler of the main lane" {
  printf 'get horizontalpodautoscalers.autoscaling\tkeda-hpa-java-api-server\\tDeployment\\tjava-api-server\\t1\\t5\\nother\\tDeployment\\tjava-admin\\t2\\t4\n' > "$WORK/rules"
  TK_MOCK_RULES="$WORK/rules" tk check-image-upgrade-prerequisites --name java-api-server --image-list "$LIST" --skip-http-tests
  [[ "$output" == *"[WARN] No autoscaler changes the size of java-api-server during the upgrade"* ]]
  [[ "$output" == *"HorizontalPodAutoscaler keda-hpa-java-api-server keeps java-api-server between 1 and 5 pod(s)"* ]]
  [[ "$output" != *"java-admin between"* ]]
  [[ "$output" == *"pause-scaled-object"* ]]
}

@test "shift-image-traffic refuses steps that are not numbers from 1 to 100" {
  tk shift-image-traffic --name java-api-server --steps 10,500 --image-list "$LIST"
  [ "$status" -eq 2 ]
  tk shift-image-traffic --name java-api-server --steps ten --image-list "$LIST"
  [ "$status" -eq 2 ]
}

# ------------------------------------------------------------ the upgrade
@test "start-image-upgrade refuses the tag latest with exit code 2" {
  tk start-image-upgrade --name java-api-server --tag latest --image-list "$LIST"
  [ "$status" -eq 2 ]
  [ -z "$(server_calls)" ]
}

@test "start-image-upgrade sends a service with strategy rolling to upgrade-image (16)" {
  tk start-image-upgrade --name java-mtls-server --tag 1.0.1 --image-list "$LIST"
  [ "$status" -eq 16 ]
  [[ "$output" == *"upgrade-image"* ]]
}

@test "upgrade-image names a cluster that cannot be reached (4) instead of calling the service not deployed" {
  TK_MOCK_MODE=refused tk upgrade-image --name java-api-server --tag 1.0.1 --image-list "$LIST"
  [ "$status" -eq 4 ]
  [[ "$output" != *"is not deployed"* ]]
}

@test "the scripts of an upgrade accept only services that are in the image list (6)" {
  for s in upgrade-image rollback-image-upgrade promote-image-upgrade get-image-upgrade-status test-image-candidate; do
    tk "$s" --name no-such-service --image-list "$LIST"
    [ "$status" -eq 6 ]
  done
}
