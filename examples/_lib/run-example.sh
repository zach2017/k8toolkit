#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run-example.sh - runs the steps of one example, one toolkit script after
# the other. The NN-name.sh files in the example folders start this script
# with their own NN-name.steps file; nothing else is in them, so an example
# never duplicates what a toolkit script does.
#
# Usage: run-example.sh STEPS-FILE [OPTIONS]      (see --help of any step)
# ---------------------------------------------------------------------------
set -u
STEPS="${1:-}"
[ -n "$STEPS" ] && [ -f "$STEPS" ] || { echo "ERROR: steps file not found: ${STEPS}" >&2; exit 2; }
shift
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MAP="$ROOT/lib/common/script-map.tsv"
NAME="$(basename "$STEPS" .steps)"
EXAMPLE="$(basename "$(cd "$(dirname "$STEPS")" && pwd)")"

meta() { sed -n "s/^# $1: //p" "$STEPS" | head -n 1; }
steps() { grep -v -e '^#' -e '^[[:space:]]*$' "$STEPS"; }

usage() {
  cat <<TK_HELP
EXAMPLE
  ${EXAMPLE} - ${NAME}: $(meta title)

WHAT IT DOES
  $(meta about)
  Each step below is one toolkit script. This file only runs them in order
  and stops at the first one that fails.

USAGE
  Linux/macOS   ./${NAME}.sh [OPTIONS]
  Windows       ${NAME}.bat [OPTIONS]

OPTIONS
  --profile VALUE     Configuration profile (kind, docker-desktop, aks, generic, onprem, airgap)
  --namespace VALUE   Namespace of the example (default: the profile's DEMO_NAMESPACE)
  --context VALUE     Kubernetes context (default: the profile's, else the current one)
  --kubeconfig VALUE  Path to a kubeconfig file
  --dry-run           Preview changes; scripts that only read run normally
  --yes               Confirm deletions (needed by cleanup steps)
  --from NUMBER       Start at this step (after fixing the cause of a failure)
  --list              Show the steps and stop
  --help, -h, /?      Show this help and stop

STEPS
TK_HELP
  n=0
  steps | while IFS= read -r line; do
    n=$((n + 1))
    case "$line" in "? "*) printf '  %2d. %s   (optional: a failure does not stop the example)\n' "$n" "${line#"? "}" ;; *) printf '  %2d. %s\n' "$n" "$line" ;; esac
  done
  cat <<TK_HELP

EXIT CODES
  0   every step succeeded
  2   wrong option, or a deletion was not confirmed with --yes
  N   the exit code of the step that failed (see the help of that script)

MORE
  ${EXAMPLE}/README.md explains the example. Every step has its own help:
  scripts/42-testing/get-script-help.sh --name SCRIPT
TK_HELP
}

PROFILE=""; NAMESPACE=""; CONTEXT=""; KCFG=""; DRY=0; YES=0; FROM=1; LIST=0
while [ $# -gt 0 ]; do
  case "$1" in
    --help | -h | "/?") usage; exit 0 ;;
    --list) LIST=1 ;;
    --dry-run) DRY=1 ;;
    --yes) YES=1 ;;
    --profile | --namespace | --context | --kubeconfig | --from)
      [ $# -ge 2 ] || { echo "ERROR: $1 needs a value. Try: ${NAME}.sh --help" >&2; exit 2; }
      case "$1" in
        --profile) PROFILE="$2" ;;
        --namespace) NAMESPACE="$2" ;;
        --context) CONTEXT="$2" ;;
        --kubeconfig) KCFG="$2" ;;
        --from) FROM="$2" ;;
      esac
      shift ;;
    *) echo "ERROR: unknown option: $1. Try: ${NAME}.sh --help" >&2; exit 2 ;;
  esac
  shift
done
# Values are checked before anything runs.
if [ -n "$PROFILE" ]; then case "$PROFILE" in *[!a-z0-9-]*) echo "ERROR: --profile may only contain a-z, 0-9 and '-'." >&2; exit 2 ;; esac; fi
if [ -n "$NAMESPACE" ]; then
  case "$NAMESPACE" in *[!a-z0-9-]* | -* | *-) echo "ERROR: --namespace must be a Kubernetes name (a-z, 0-9, '-')." >&2; exit 2 ;; esac
  [ "${#NAMESPACE}" -le 63 ] || { echo "ERROR: --namespace is longer than 63 characters." >&2; exit 2; }
fi
case "$FROM" in '' | *[!0-9]*) echo "ERROR: --from needs a step number." >&2; exit 2 ;; esac
if [ -n "$KCFG" ] && [ ! -f "$KCFG" ]; then echo "ERROR: kubeconfig file not found: $KCFG" >&2; exit 2; fi

TOTAL="$(steps | grep -c .)"
if [ "$LIST" = 1 ]; then
  n=0
  steps | while IFS= read -r line; do n=$((n + 1)); printf '%2d. %s\n' "$n" "${line#"? "}"; done
  exit 0
fi
if [ "$(meta confirm)" = yes ] && [ "$YES" = 0 ] && [ "$DRY" = 0 ]; then
  echo "ERROR: this step deletes what the example created. Preview it with --dry-run, or confirm with --yes." >&2
  exit 2
fi

# The settings travel to every script through the environment, the same way
# the toolkit's own orchestration scripts pass them on.
[ -n "$PROFILE" ] && export TK_PROFILE="$PROFILE"
[ -n "$CONTEXT" ] && export KUBE_CONTEXT="$CONTEXT"
[ -n "$KCFG" ] && export KUBECONFIG="$KCFG"
[ "$DRY" = 1 ] && export TK_DRY_RUN=1
[ "$YES" = 1 ] && export TK_ASSUME_YES=1
export TK_DEMO="${TK_DEMO:-example-${EXAMPLE}}"

echo "EXAMPLE ${EXAMPLE} - ${NAME}: $(meta title)"
[ "$DRY" = 1 ] && echo "DRY RUN: changes are only previewed."
n=0
while IFS= read -r line <&3; do
  n=$((n + 1))
  optional=0
  case "$line" in "? "*) optional=1; line="${line#"? "}" ;; esac
  [ "$n" -ge "$FROM" ] || continue
  # Words are separated by single spaces. Placeholders:
  #   {NS}            "--namespace VALUE" when the step got --namespace
  #   {NS:option}     "--option VALUE" when the step got --namespace
  #   {LATEST:FOLDER} the newest sub-folder of FOLDER (backups carry a time stamp)
  set --
  for word in $line; do
    case "$word" in
      "{NS}") [ -n "$NAMESPACE" ] && set -- "$@" --namespace "$NAMESPACE" ;;
      "{NS:"*"}")
        opt="${word#"{NS:"}"; opt="${opt%"}"}"
        [ -n "$NAMESPACE" ] && set -- "$@" "--${opt}" "$NAMESPACE" ;;
      "{LATEST:"*"}")
        folder="${word#"{LATEST:"}"; folder="${folder%"}"}"
        latest="$(find "$folder" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | LC_ALL=C sort | tail -n 1)"
        [ -n "$latest" ] || { echo "ERROR: nothing found in ${folder}. Run the setup step first, from the same folder." >&2; exit 6; }
        set -- "$@" "$latest" ;;
      *) set -- "$@" "$word" ;;
    esac
  done
  script="$1"; shift
  dir="$(awk -F '\t' -v s="$script" '$1 == s { print $2; exit }' "$MAP")"
  [ -n "$dir" ] || { echo "ERROR: unknown script in ${STEPS}: ${script}" >&2; exit 1; }
  echo ""
  echo "--- [${n}/${TOTAL}] ${script} $*"
  bash "$ROOT/$dir/$script.sh" "$@"
  rc=$?
  if [ "$rc" -ne 0 ]; then
    if [ "$optional" = 1 ]; then
      echo "(optional step ended with exit code ${rc}; the example continues)"
    else
      echo "" >&2
      echo "STOPPED at step ${n} of ${TOTAL}: ${script} ended with exit code ${rc}." >&2
      echo "Fix the cause (help: scripts/42-testing/get-script-help.sh --name ${script}), then continue with: ./${NAME}.sh --from ${n}" >&2
      exit "$rc"
    fi
  fi
done 3<<TK_STEPS
$(steps)
TK_STEPS
echo ""
echo "DONE: ${EXAMPLE} - ${NAME} (${TOTAL} steps)."
