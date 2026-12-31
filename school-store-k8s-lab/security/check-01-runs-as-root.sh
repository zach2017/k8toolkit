#!/usr/bin/env bash
# =============================================================================
# CHECK 01 - Does the app run as root?
#
# ONE TASK: look at the Messy Store and say PASS or FAIL. It changes nothing.
#
# Root is the all-powerful user. Inside a container, root is one mistake away
# from being root on the whole node.
# School:  a student carrying the principal's master key.
# Fix:     ./fix-01-runs-as-root.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 01 "Does the app run as a normal user (not root)?"

c='{.spec.template.spec.containers[0].securityContext'
p='{.spec.template.spec.securityContext'
user="$(messy_field "${c}.runAsUser}")"
[ -n "$user" ] || user="$(messy_field "${p}.runAsUser}")"
non_root="$(messy_field "${c}.runAsNonRoot}")"
[ -n "$non_root" ] || non_root="$(messy_field "${p}.runAsNonRoot}")"

if [ "$non_root" = "true" ]; then
  good "runAsNonRoot is true: Kubernetes refuses to start this container as root"
else
  bad "runAsNonRoot is not set: nothing stops the container from running as root"
fi

if [ "$user" = "0" ]; then
  bad "runAsUser is 0. User number 0 IS root"
elif [ -n "$user" ]; then
  good "runAsUser is ${user}, a normal user"
else
  good "runAsUser is not set, so the user comes from the image"
fi

check_end "Root in a container is like a student holding the principal's master key: one slip and they can open every door on the node." \
          "fix-01-runs-as-root.sh"
