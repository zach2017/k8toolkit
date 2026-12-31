#!/usr/bin/env bash
# =============================================================================
# lib.sh - shared settings and helper functions.
#
# You never run this file yourself. Every script loads it with one line:
#     source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
#
# Think of it as the school office: every classroom calls the same office for
# the same answers, so nobody keeps their own (slightly different) copy.
# =============================================================================
# shellcheck disable=SC2034   # the settings below are used by the other scripts

set -euo pipefail

# ----- Settings: change them here, in ONE place ------------------------------
CLUSTER_NAME="school"                    # the kind cluster ("the school building")
KUBE_CONTEXT="kind-${CLUSTER_NAME}"      # the kubectl context kind creates for it
NAMESPACE="school"                       # the wing where the School Store lives
APP="school-store"                       # the app's name
APP_RELEASE="1.0.0"                      # our own app version (part of the image tag)
APP_PORT=8080                            # the port the Java app listens on
JAVA_VERSIONS="17 21 25"                 # the three Java versions we build
ISTIO_NAMESPACE="istio-system"           # the wing where Istio lives
BROWSER_PORT="${BROWSER_PORT:-8080}"     # laptop port used by open-front-door.sh
TEST_PORT="${TEST_PORT:-18080}"          # laptop port used by 10-test-traffic.sh
ROLLOUT_TIMEOUT="${ROLLOUT_TIMEOUT:-240s}"
KIND_NODE_IMAGE="${KIND_NODE_IMAGE:-}"   # empty = let kind pick its default Kubernetes

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPTS_DIR}/.." && pwd)"
APP_DIR="${ROOT_DIR}/app"
K8S_DIR="${ROOT_DIR}/k8s"
OUT_DIR="${ROOT_DIR}/generated"          # YAML files the scripts write for you
BACKUP_DIR="${ROOT_DIR}/backups"         # copies saved BEFORE each change

# ----- Pretty printing -------------------------------------------------------
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_BLUE=$'\033[1;34m'; C_GREEN=$'\033[1;32m'; C_YELLOW=$'\033[1;33m'
  C_RED=$'\033[1;31m'; C_OFF=$'\033[0m'
else
  C_BLUE=""; C_GREEN=""; C_YELLOW=""; C_RED=""; C_OFF=""
fi

say()  { printf '\n%s==> %s%s\n' "$C_BLUE" "$*" "$C_OFF"; }           # a new step
info() { printf '    %s\n' "$*"; }                                    # a detail
ok()   { printf '%s OK %s %s\n' "$C_GREEN" "$C_OFF" "$*"; }           # it worked
warn() { printf '%sWARN%s %s\n' "$C_YELLOW" "$C_OFF" "$*" >&2; }      # look at this
die()  { printf '%sSTOP%s %s\n' "$C_RED" "$C_OFF" "$*" >&2; exit 1; } # cannot go on

# ----- Safety checks ---------------------------------------------------------

# need <tool> - stop with a friendly message if a tool is not installed.
need() {
  command -v "$1" >/dev/null 2>&1 \
    || die "The tool '$1' is not installed. Run scripts/01-check-tools.sh for help."
}

# require_cluster - make sure kubectl points at OUR practice cluster.
# This is the most important safety check in the whole lab: it stops you from
# changing a real cluster by accident.
require_cluster() {
  need kubectl
  local current
  current="$(kubectl config current-context 2>/dev/null || true)"
  if [ "$current" != "$KUBE_CONTEXT" ]; then
    die "kubectl is pointed at '${current:-nothing}', not at '${KUBE_CONTEXT}'.
     Build the cluster with scripts/02-create-cluster.sh, or switch to it with:
       kubectl config use-context ${KUBE_CONTEXT}"
  fi
}

# cluster_exists - true if the kind cluster is already built.
cluster_exists() {
  local name
  for name in $(kind get clusters 2>/dev/null); do
    if [ "$name" = "$CLUSTER_NAME" ]; then
      return 0
    fi
  done
  return 1
}

# ----- Names -----------------------------------------------------------------

# java_number 21  -> 21      java_number v21 -> 21      java_number cat -> stop
java_number() {
  local v="${1#v}"
  case "$v" in
    ''|*[!0-9]*) die "Expected a Java version like 17, 21 or 25 - got '${1}'." ;;
  esac
  printf '%s' "$v"
}

image_for()   { printf '%s:%s-java%s' "$APP" "$APP_RELEASE" "$1"; }   # school-store:1.0.0-java21
deploy_name() { printf '%s-v%s' "$APP" "$1"; }                        # school-store-v21

# ----- Looking at the cluster ------------------------------------------------

# ready_replicas 21 - how many Java 21 pods are ready to serve right now?
ready_replicas() {
  local n
  n="$(kubectl -n "$NAMESPACE" get deployment "$(deploy_name "$1")" \
        -o jsonpath='{.status.readyReplicas}' 2>/dev/null || true)"
  printf '%s' "${n:-0}"
}

# current_routes - print the greeter's card, one line per version: "<java> <percent>"
current_routes() {
  kubectl -n "$NAMESPACE" get virtualservice "$APP" \
    -o jsonpath='{range .spec.http[0].route[*]}{.destination.subset}{" "}{.weight}{"\n"}{end}' \
    2>/dev/null | sed 's/^v//' || true
}

# live_version - the Java version that gets the most shoppers right now.
live_version() {
  current_routes | awk '$2 + 0 > max { max = $2 + 0; v = $1 } END { print v }'
}

# bar 40 - a little bar for the terminal, one # for every 5 percent.
bar() {
  local n=$(( $1 / 5 )) out=""
  while [ "$n" -gt 0 ]; do
    out="${out}#"
    n=$(( n - 1 ))
  done
  printf '%s' "$out"
}

show_traffic() {
  say "Who gets the shoppers right now? (the VirtualService)"
  local found=0 java percent
  while read -r java percent; do
    [ -n "$java" ] || continue
    found=1
    printf '    Java %-3s %3s%%  %s\n' "$java" "${percent:-0}" "$(bar "${percent:-0}")"
  done <<EOF
$(current_routes)
EOF
  if [ "$found" -eq 0 ]; then
    info "No traffic rules yet. Run scripts/09-apply-routing.sh."
  fi
}

show_nodes() {
  kubectl get nodes -L pool,speed
}

show_pods() {
  kubectl -n "$NAMESPACE" get pods -l "app=${APP}" --sort-by=.metadata.name \
    -o custom-columns='POD:.metadata.name,VERSION:.metadata.labels.version,NODE:.spec.nodeName,STATUS:.status.phase,LEAVING-SINCE:.metadata.deletionTimestamp'
}

# ----- Changing the cluster --------------------------------------------------

# save_backup <kind> <name> - keep a copy of something BEFORE we change it.
# Like photocopying the seating chart before you erase it.
save_backup() {
  local file
  mkdir -p "$BACKUP_DIR"
  file="${BACKUP_DIR}/$(date +%Y%m%d-%H%M%S)-$1-$2.yaml"
  if kubectl -n "$NAMESPACE" get "$1" "$2" -o yaml > "$file" 2>/dev/null; then
    info "Saved a copy of the old $1 in backups/$(basename "$file")"
  else
    rm -f "$file"   # nothing to save yet (first time)
  fi
}

# wait_for_rollout <deployment> - wait until the new pods are ready.
wait_for_rollout() {
  if ! kubectl -n "$NAMESPACE" rollout status "deployment/$1" --timeout="$ROLLOUT_TIMEOUT"; then
    kubectl -n "$NAMESPACE" get pods -l "app=${APP}" -o wide || true
    die "The pods of $1 did not become ready in time.
     Look closer with:  kubectl -n ${NAMESPACE} describe pods -l app=${APP}
     'ImagePullBackOff' -> run scripts/07-load-images.sh
     'Pending'          -> no node matches the node affinity rule (scripts/19-show-placement.sh)"
  fi
}

# deploy_version 21 - start (or update) the School Store on Java 21.
# It only STARTS the pods. It does not send them any shoppers.
deploy_version() {
  local java name file
  java="$(java_number "$1")"
  name="$(deploy_name "$java")"
  file="${OUT_DIR}/deployment-v${java}.yaml"
  mkdir -p "$OUT_DIR"

  say "Shared parts: ID badge, today's-special board and the CHECKOUT sign"
  kubectl apply -f "${K8S_DIR}/service-account.yaml" \
                -f "${K8S_DIR}/configmap.yaml" \
                -f "${K8S_DIR}/service.yaml"

  say "Writing the Java ${java} shift schedule to generated/$(basename "$file")"
  sed "s/__JAVA__/${java}/g" "${K8S_DIR}/deployment.template.yaml" > "$file"
  save_backup deployment "$name"

  say "Starting the Java ${java} cashiers (image $(image_for "$java"))"
  kubectl apply -f "$file"
  wait_for_rollout "$name"
  ok "Java ${java} is running with $(ready_replicas "$java") ready pod(s)."
}

# set_traffic <java> <percent> [<java> <percent> ...]
#   set_traffic 17 100          everyone to Java 17
#   set_traffic 17 90 21 10     9 of 10 shoppers to Java 17, 1 of 10 to Java 21
#   set_traffic 21 100 17 0     everyone to Java 21, Java 17 stays as hot backup
#
# This writes a new VirtualService (the greeter's instruction card).
set_traffic() {
  if [ "$#" -lt 2 ] || [ $(( $# % 2 )) -ne 0 ]; then
    die "set_traffic needs pairs like: 17 90 21 10"
  fi

  local total=0 routes="" java percent file
  while [ "$#" -gt 0 ]; do
    java="$(java_number "$1")"
    percent="$2"
    shift 2
    case "$percent" in
      ''|*[!0-9]*) die "A percent must be a whole number from 0 to 100 - got '${percent}'." ;;
    esac
    percent=$(( 10#$percent ))
    total=$(( total + percent ))

    # Never send shoppers to a lane with no cashier.
    if [ "$percent" -gt 0 ] && [ "$(ready_replicas "$java")" -lt 1 ]; then
      die "Java ${java} has no ready pods, so it cannot take ${percent}% of the shoppers.
     Start it first (deploy step), then try again."
    fi

    routes="${routes}
        - destination:
            host: ${APP}
            subset: v${java}
            port:
              number: ${APP_PORT}
          weight: ${percent}"
  done
  [ "$total" -eq 100 ] || die "The percents must add up to 100 - they add up to ${total}."

  mkdir -p "$OUT_DIR"
  file="${OUT_DIR}/virtualservice.yaml"
  save_backup virtualservice "$APP"

  cat > "$file" <<EOF
# Written by set_traffic in scripts/lib.sh on $(date '+%Y-%m-%d %H:%M:%S').
# The greeter's instruction card: which share of shoppers goes to which lane.
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: ${APP}
  namespace: ${NAMESPACE}
spec:
  hosts:
    - "*"
  gateways:
    - ${APP}-gateway
  http:
    - name: split-by-java-version
      route:${routes}
EOF

  kubectl apply -f "$file"
  sleep 2   # give the greeter a moment to read the new card
  show_traffic
}

# retire_version 17 - close a lane for good (delete its Deployment).
# It refuses if that version still gets shoppers.
retire_version() {
  local java name keep="" ver weight
  java="$(java_number "$1")"
  name="$(deploy_name "$java")"

  while read -r ver weight; do
    [ -n "$ver" ] || continue
    if [ "$ver" = "$java" ]; then
      if [ "${weight:-0}" -gt 0 ]; then
        die "Java ${java} still gets ${weight}% of the shoppers.
     Move them away first (promote the new version or roll back), then retire it."
      fi
    else
      keep="${keep} ${ver} ${weight:-0}"
    fi
  done <<EOF
$(current_routes)
EOF
  [ -n "$keep" ] || die "No other version is on the greeter's card. Refusing to close the only lane."

  say "Taking Java ${java} off the greeter's card"
  # shellcheck disable=SC2086   # we WANT the words in \$keep to be split apart
  set_traffic $keep

  say "Closing the Java ${java} lane (deleting its Deployment)"
  save_backup deployment "$name"
  kubectl -n "$NAMESPACE" delete deployment,poddisruptionbudget \
    -l "app=${APP},version=v${java}" --ignore-not-found
  info "Waiting for the Java ${java} pods to finish their last shoppers and leave..."
  kubectl -n "$NAMESPACE" wait --for=delete pod \
    -l "app=${APP},version=v${java}" --timeout=90s >/dev/null 2>&1 || true
  ok "Java ${java} is retired. Its image is still on the shelf if you ever need it again."
}
