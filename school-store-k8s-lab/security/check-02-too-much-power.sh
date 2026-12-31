#!/usr/bin/env bash
# =============================================================================
# CHECK 02 - Does the app hold powers it does not need?
#
# ONE TASK: look at five settings of the Messy Store and say PASS or FAIL.
#
#   privileged                 a master key to the node itself
#   allowPrivilegeEscalation   may gain more power after it starts
#   capabilities               special permissions (should all be dropped)
#   seccomp profile            limits which system calls it may make
#   readOnlyRootFilesystem     may the app change its own files?
#
# Store:   a new cashier does not get the keys to the safe, the delivery
#          truck and the manager's office on day one.
# Fix:     ./fix-02-too-much-power.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 02 "Has the app given up the powers it does not need?"

c='{.spec.template.spec.containers[0].securityContext'
p='{.spec.template.spec.securityContext'
privileged="$(messy_field "${c}.privileged}")"
escalation="$(messy_field "${c}.allowPrivilegeEscalation}")"
dropped="$(messy_field "${c}.capabilities.drop}")"
seccomp="$(messy_field "${c}.seccompProfile.type}")"
[ -n "$seccomp" ] || seccomp="$(messy_field "${p}.seccompProfile.type}")"
read_only="$(messy_field "${c}.readOnlyRootFilesystem}")"

if [ "$privileged" = "true" ]; then
  bad "privileged is true: the container can do almost anything to the node"
else
  good "not privileged"
fi

if [ "$escalation" = "false" ]; then
  good "allowPrivilegeEscalation is false"
else
  bad "allowPrivilegeEscalation is not false: the app may gain more power later"
fi

case "$dropped" in
  *ALL*) good "all capabilities are dropped" ;;
  *)     bad "capabilities are not dropped (want: drop ALL)" ;;
esac

case "$seccomp" in
  RuntimeDefault|Localhost) good "seccomp profile is ${seccomp}" ;;
  *)                        bad "no seccomp profile (want: RuntimeDefault)" ;;
esac

if [ "$read_only" = "true" ]; then
  good "the root filesystem is read-only"
else
  bad "the root filesystem is writable: an attacker could change the app's files"
fi

check_end "Give every app the smallest set of powers that still lets it work. Then a break-in to the app stays small." \
          "fix-02-too-much-power.sh"
