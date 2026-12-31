#!/usr/bin/env bash
# =============================================================================
# CHECK 11 - Is there a guest list for the School Store?
#
# ONE TASK: check whether an Istio AuthorizationPolicy protects the School
#           Store. PASS or FAIL.
#
# Strict mTLS (check 10) proves WHO is calling. It does not decide whether
# they are ALLOWED. Without a guest list, every pod with a badge - any app
# in the mesh - may call the School Store.
#
# School:  everyone in the building has a student ID. That does not mean
#          everyone may walk into the teachers' lounge.
# Fix:     ./fix-11-mesh-access.sh
# See it:  ./33-knock-on-doors.sh   (visitor with a badge)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

check_start 11 "Is there a guest list for the School Store (AuthorizationPolicy)?"

guest_lists="$(kubectl -n "$NAMESPACE" get authorizationpolicies \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null || true)"

if [ -n "$guest_lists" ]; then
  good "AuthorizationPolicy found: $(printf '%s' "$guest_lists" | tr '\n' ' ')"
else
  bad "no AuthorizationPolicy in '${NAMESPACE}': every pod in the mesh may call the School Store"
fi

check_end "Knowing who is calling is only half the job. A guest list makes sure a broken-into app elsewhere in the mesh cannot call this one." \
          "fix-11-mesh-access.sh"
