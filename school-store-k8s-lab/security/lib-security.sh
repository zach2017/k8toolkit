#!/usr/bin/env bash
# =============================================================================
# lib-security.sh - shared settings and helpers for the security lab.
#
# You never run this file yourself. Every security script loads it with:
#     source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
# It loads ../scripts/lib.sh too, so say/ok/warn/die and friends work here.
# =============================================================================
# shellcheck disable=SC2034   # the settings below are used by the other scripts

# shellcheck source=../scripts/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/lib.sh"

SECURITY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXES_DIR="${SECURITY_DIR}/fixes"

PRACTICE_NS="practice"        # where the Messy Store lives
MESSY="messy-store"           # the insecure practice app
VISITORS_NS="visitors"        # the two door-knocking test pods
SCANNERS_NS="scanners"        # where the kube-bench job runs

# ----- Scanner images: exact versions, never "latest" ------------------------
# In March 2026 attackers moved the "latest" tag of a well-known scanner to a
# bad image. An exact version is safer, and a digest (image@sha256:...) is
# safest. 32-pull-scanners.sh prints the digests so you can write them down.
TRIVY_IMAGE="${TRIVY_IMAGE:-aquasec/trivy:0.77.0}"
KUBE_LINTER_IMAGE="${KUBE_LINTER_IMAGE:-stackrox/kube-linter:v0.8.3}"
KUBESCAPE_IMAGE="${KUBESCAPE_IMAGE:-quay.io/kubescape/kubescape-cli:v4.0.23}"
KUBE_BENCH_IMAGE="${KUBE_BENCH_IMAGE:-aquasec/kube-bench:v0.17.0}"
TRIVY_CACHE_VOLUME="school-trivy-cache"   # so Trivy downloads its database only once

# ----- The practice app ------------------------------------------------------

require_messy() {
  kubectl -n "$PRACTICE_NS" get deployment "$MESSY" >/dev/null 2>&1 \
    || die "The Messy Store is not deployed. Run security/30-deploy-insecure-app.sh first."
}

# messy_field '<jsonpath>' - read one setting of the Messy Store Deployment.
messy_field() {
  kubectl -n "$PRACTICE_NS" get deployment "$MESSY" -o jsonpath="$1" 2>/dev/null || true
}

wait_for_messy() {
  if ! kubectl -n "$PRACTICE_NS" rollout status "deployment/${MESSY}" --timeout="$ROLLOUT_TIMEOUT"; then
    kubectl -n "$PRACTICE_NS" get pods -o wide || true
    die "The Messy Store pods did not become ready.
     Look closer with:  kubectl -n ${PRACTICE_NS} describe pods -l app=${MESSY}
     Tip: 'forbidden: violates PodSecurity' means the namespace rules (fix 09) refuse this pod."
  fi
}

# patch_messy <patch file> - apply one fix file to the Messy Store.
patch_messy() {
  kubectl -n "$PRACTICE_NS" patch deployment "$MESSY" --patch-file "$1"
}

# ----- Check helpers ---------------------------------------------------------
# Every check-*.sh script follows the same shape:
#     check_start 01 "A yes/no question"
#     good "something that is fine"     (as many as you like)
#     bad  "something that is wrong"    (any 'bad' makes the check FAIL)
#     check_end "why it matters" "the fix script"
#
# Exit code 0 = PASS, 1 = FAIL. That makes the checks easy to use in other
# scripts and in automatic pipelines.
#
# CHECK_QUIET=1 prints only the final PASS/FAIL line (50-check-all.sh uses it).

CHECK_ID=""
CHECK_TITLE=""
CHECK_RESULT="PASS"

check_start() {
  CHECK_ID="$1"
  CHECK_TITLE="$2"
  CHECK_RESULT="PASS"
  if [ "${CHECK_QUIET:-0}" != "1" ]; then
    printf '\n%sCHECK %s - %s%s\n' "$C_BLUE" "$CHECK_ID" "$CHECK_TITLE" "$C_OFF"
  fi
}

good() {
  if [ "${CHECK_QUIET:-0}" != "1" ]; then
    printf '    %sgood%s  %s\n' "$C_GREEN" "$C_OFF" "$*"
  fi
}

bad() {
  CHECK_RESULT="FAIL"
  if [ "${CHECK_QUIET:-0}" != "1" ]; then
    printf '    %sbad %s  %s\n' "$C_RED" "$C_OFF" "$*"
  fi
}

check_end() {   # check_end "<why it matters>" "<fix script>"
  if [ "$CHECK_RESULT" = "PASS" ]; then
    printf '%sPASS%s  %s  %s\n' "$C_GREEN" "$C_OFF" "$CHECK_ID" "$CHECK_TITLE"
    exit 0
  fi
  printf '%sFAIL%s  %s  %s\n' "$C_RED" "$C_OFF" "$CHECK_ID" "$CHECK_TITLE"
  if [ "${CHECK_QUIET:-0}" != "1" ]; then
    printf '    Why it matters: %s\n' "$1"
    printf '    How to fix it : ./%s\n' "$2"
  fi
  exit 1
}

# run_check <check script> - run a check after a fix and show the result,
# without stopping the fix script if the check still fails.
run_check() {
  say "Checking again"
  "${SECURITY_DIR}/$1" || true
}

# ----- Scanner helpers -------------------------------------------------------

# scan_target [folder] - the folder a YAML scanner should read.
# Default: the insecure practice files.
scan_target() {
  local dir="${1:-${SECURITY_DIR}/insecure}"
  [ -d "$dir" ] || die "There is no folder called '${dir}'."
  (cd "$dir" && pwd)
}

# explain_exit <tool> <exit code> - say what a scanner's exit code means.
explain_exit() {
  if [ "$2" -eq 0 ]; then
    ok "$1 found nothing to complain about."
  else
    warn "$1 found problems (exit code $2). That is its job - read the list above.
     In an automatic pipeline, this exit code is what stops a bad change."
  fi
}
