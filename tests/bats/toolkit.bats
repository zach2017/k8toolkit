#!/usr/bin/env bats
# ---------------------------------------------------------------------------
# toolkit.bats - behaviour of the Bash scripts, tested with stand-ins for
# kubectl, helm, docker and az (tests/mocks/bin). No cluster, registry or
# cloud account is touched; nothing is installed.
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
  unset TK_MOCK_MODE TK_MOCK_STDOUT TK_PROFILE KUBE_CONTEXT TK_DRY_RUN TK_ASSUME_YES TK_DEBUG
}

teardown() { rm -rf "$WORK"; }

# script NAME : path of a toolkit script, looked up in the catalog.
script() { printf '%s/%s/%s.sh' "$ROOT" "$(awk -F '\t' -v n="$1" '$1 == n { print $2 }' "$ROOT/lib/common/script-map.tsv")" "$1"; }

# tk NAME ARGS... : run a toolkit script with the stand-ins first in PATH.
tk() {
  local name="$1"
  shift
  PATH="$MOCKS:$SYSTEM_PATH" run bash "$(script "$name")" "$@"
}

# calls : what the script asked the tools to do (local "config" lookups left out).
calls() { grep -v -e "$(printf 'config\tcurrent-context')" -e "$(printf 'config\tview')" "$TK_MOCK_LOG" || true; }

# ------------------------------------------------------------------ help
@test "help works without tools, cluster or kubeconfig" {
  PATH="$SYSTEM_PATH" run bash "$(script get-pods)" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"PURPOSE"* ]]
  [[ "$output" == *"EXIT CODES"* ]]
  [ ! -s "$TK_MOCK_LOG" ]
}

@test "-h and /? print the same help as --help" {
  PATH="$SYSTEM_PATH" run bash "$(script get-pods)" --help
  expected="$output"
  PATH="$SYSTEM_PATH" run bash "$(script get-pods)" -h
  [ "$status" -eq 0 ]
  [ "$output" = "$expected" ]
  PATH="$SYSTEM_PATH" run bash "$(script get-pods)" "/?"
  [ "$status" -eq 0 ]
  [ "$output" = "$expected" ]
}

@test "--version prints the script name and version" {
  tk get-pods --version
  [ "$status" -eq 0 ]
  [[ "$output" == *"get-pods"* ]]
  [[ "$output" == *"1.0.0"* ]]
}

@test "--examples shows Linux and Windows commands" {
  tk get-pods --examples
  [ "$status" -eq 0 ]
  [[ "$output" == *"./get-pods.sh"* ]]
  [[ "$output" == *"get-pods.bat"* ]]
}

# ------------------------------------------------------------- arguments
@test "an unknown option stops with exit code 2 before any tool is called" {
  tk get-pods --bogus
  [ "$status" -eq 2 ]
  [[ "$output" == *"--bogus"* ]]
  [ -z "$(calls)" ]
}

@test "a missing required argument gives exit code 2" {
  tk delete-pod
  [ "$status" -eq 2 ]
  [ -z "$(calls)" ]
}

@test "an invalid namespace name is rejected and never sent to kubectl" {
  tk get-pods --namespace Bad_Name
  [ "$status" -eq 2 ]
  [ -z "$(calls)" ]
}

@test "an invalid timeout and an unknown output format give exit code 2" {
  tk get-pods --timeout abc
  [ "$status" -eq 2 ]
  tk get-pods --output xml
  [ "$status" -eq 2 ]
}

@test "an unknown profile gives exit code 14" {
  tk get-pods --profile no-such-profile
  [ "$status" -eq 14 ]
}

@test "a script that is not in the catalog gives exit code 6" {
  tk get-script-help --name no-such-script
  [ "$status" -eq 6 ]
}

# ---------------------------------------------------- tools and the cluster
@test "a missing tool gives exit code 3 and names the tool" {
  if [ -x /usr/bin/kubectl ] || [ -x /bin/kubectl ]; then skip "a real kubectl is installed in the system path"; fi
  PATH="$SYSTEM_PATH" run bash "$(script get-pods)" --namespace demo
  [ "$status" -eq 3 ]
  [[ "$output" == *"kubectl"* ]]
}

@test "a cluster that cannot be reached gives exit code 4" {
  TK_MOCK_MODE=refused tk get-pods --namespace demo
  [ "$status" -eq 4 ]
}

@test "missing permission gives exit code 5" {
  TK_MOCK_MODE=forbidden tk get-pods --namespace demo
  [ "$status" -eq 5 ]
}

@test "a missing object gives exit code 6" {
  TK_MOCK_MODE=notfound tk get-pods --namespace demo
  [ "$status" -eq 6 ]
}

@test "a timeout gives exit code 7" {
  TK_MOCK_MODE=timeout tk get-pods --namespace demo
  [ "$status" -eq 7 ]
}

@test "an invalid sign-in gives exit code 10" {
  TK_MOCK_MODE=unauthorized tk get-pods --namespace demo
  [ "$status" -eq 10 ]
}

@test "namespace and context reach kubectl exactly as given" {
  tk get-pods --namespace demo --context other-cluster
  [ "$status" -eq 0 ]
  [[ "$(calls)" == *"--context=other-cluster"* ]]
  [[ "$(calls)" == *"--namespace=demo"* ]]
}

@test "a value with a space reaches kubectl as one argument" {
  tk create-configmap --namespace demo --name greeting --data "greeting=hello world"
  [ "$status" -eq 0 ]
  grep -q "$(printf '\t--from-literal=greeting=hello world\t')" "$TK_MOCK_LOG"
}

@test "JSON output is valid JSON" {
  tk get-pods --namespace demo --output json
  [ "$status" -eq 0 ]
  if command -v jq > /dev/null 2>&1; then
    [ "$(printf '%s' "$output" | jq -r .script)" = "get-pods" ]
  elif command -v python3 > /dev/null 2>&1; then
    printf '%s' "$output" | python3 -c 'import json, sys; assert json.load(sys.stdin)["script"] == "get-pods"'
  else
    skip "neither jq nor python3 is installed"
  fi
}

# ------------------------------------------------------------- safety
@test "--dry-run sends every change to the API server as a dry run only" {
  tk create-namespace --namespace demo --dry-run
  [ "$status" -eq 0 ]
  [ -n "$(calls | grep "$(printf '\tapply\t')")" ]
  [ -z "$(calls | grep "$(printf '\tapply\t')" | grep -v -- '--dry-run=server')" ]
}

@test "--dry-run for scaling uses the server-side dry run" {
  tk scale-deployment --namespace demo --name web --replicas 3 --dry-run
  [ "$status" -eq 0 ]
  [[ "$(calls | grep "$(printf '\tscale\t')")" == *"--dry-run=server"* ]]
}

@test "an operation without a real dry run is only previewed" {
  tk restart-deployment --namespace demo --name web --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"PREVIEW ONLY"* ]]
  [ -z "$(calls | grep "$(printf '\trollout\t')")" ]
}

@test "a deletion without --yes is refused and nothing is deleted" {
  tk delete-namespace --namespace demo
  [ "$status" -eq 2 ]
  [[ "$output" == *"--yes"* ]]
  [ -z "$(calls | grep "$(printf '\tdelete\t')")" ]
}

@test "a protected system namespace is never deleted, even with --yes" {
  tk delete-namespace --namespace kube-system --yes
  [ "$status" -eq 16 ]
  [ -z "$(calls | grep "$(printf '\tdelete\t')")" ]
}

# ------------------------------------------------- helm, docker and az
@test "helm: releases are listed in the requested namespace" {
  tk list-helm-releases --namespace demo
  [ "$status" -eq 0 ]
  grep -q "$(printf 'helm\tlist\t--namespace=demo')" "$TK_MOCK_LOG"
}

@test "helm: uninstall needs --yes, and --dry-run removes nothing" {
  tk uninstall-helm-release --namespace demo --release web
  [ "$status" -eq 2 ]
  [ -z "$(grep "$(printf 'helm\tuninstall')" "$TK_MOCK_LOG")" ]
  tk uninstall-helm-release --namespace demo --release web --dry-run --yes
  [ "$status" -eq 0 ]
  [ -z "$(grep "$(printf 'helm\tuninstall')" "$TK_MOCK_LOG" | grep -v -- '--dry-run')" ]
}

@test "docker: images are listed without changing anything" {
  tk get-docker-images
  [ "$status" -eq 0 ]
  grep -q "$(printf 'docker\timages')" "$TK_MOCK_LOG"
  [ -z "$(grep -E "$(printf 'docker\t(rmi|push|pull|build)')" "$TK_MOCK_LOG")" ]
}

@test "az: clusters are listed with a read-only call" {
  tk list-aks-clusters
  [ "$status" -eq 0 ]
  grep -q "$(printf 'az\taks\tlist')" "$TK_MOCK_LOG"
  [ -z "$(grep -E "$(printf 'az\t(login|aks\tcreate|aks\tdelete|group\tcreate|role)')" "$TK_MOCK_LOG")" ]
}

# ------------------------------------------------------- paths and files
@test "scripts run from a path with spaces and write to a path with spaces" {
  mkdir -p "$WORK/dir with space"
  ln -s "$ROOT" "$WORK/dir with space/tool kit"
  cd /
  PATH="$MOCKS:$SYSTEM_PATH" run bash "$WORK/dir with space/tool kit/scripts/47-airgap/get-version-matrix.sh" --output csv --output-file "$WORK/dir with space/my report.csv"
  [ "$status" -eq 0 ]
  [ -s "$WORK/dir with space/my report.csv" ]
  grep -q "keycloak" "$WORK/dir with space/my report.csv"
}

@test "the catalog search finds scripts by words" {
  tk search-scripts --text "client secret" --output csv
  [ "$status" -eq 0 ]
  [[ "$output" == *"create-keycloak-client-secret"* ]]
}

# ------------------------------------------------------------- air gap
@test "image archives are only loaded when they match their checksums" {
  mkdir -p "$WORK/images"
  printf 'image data\n' > "$WORK/images/app_1.0.0.tar"
  if command -v sha256sum > /dev/null 2>&1; then sum="$(sha256sum "$WORK/images/app_1.0.0.tar" | awk '{ print $1 }')"; else sum="$(shasum -a 256 "$WORK/images/app_1.0.0.tar" | awk '{ print $1 }')"; fi
  printf '%s  %s\n' "$sum" "app_1.0.0.tar" > "$WORK/images/SHA256SUMS"
  tk import-image-archives --input-dir "$WORK/images" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"Checksums verified"* ]]
  printf 'changed on the way\n' >> "$WORK/images/app_1.0.0.tar"
  tk import-image-archives --input-dir "$WORK/images" --dry-run
  [ "$status" -eq 8 ]
  [[ "$output" == *"CHANGED  app_1.0.0.tar"* ]]
  [ -z "$(grep "$(printf 'docker\tload')" "$TK_MOCK_LOG")" ]
}
