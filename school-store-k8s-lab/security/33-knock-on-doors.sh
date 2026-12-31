#!/usr/bin/env bash
# =============================================================================
# Security 33 - Knock on the doors.
#
# ONE TASK: ask both visitors to visit both apps and report OPEN or BLOCKED.
#           It changes nothing.
#
# Run it before and after fixes 08, 10 and 11 and watch doors close:
#
#   fix 08 (NetworkPolicy)        blocks BOTH visitors from the Messy Store
#   fix 10 (strict mTLS)          blocks the visitor WITHOUT a badge from the School Store
#   fix 11 (AuthorizationPolicy)  blocks the visitor WITH a badge too (answer 403)
#
# The real shoppers still get in through the front door: ../scripts/10-test-traffic.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

kubectl -n "$VISITORS_NS" get deployment visitor-no-badge >/dev/null 2>&1 \
  || die "The visitors are not here yet. Run ./31-deploy-visitors.sh first."

# knock <visitor deployment> <web address> - prints one line: OPEN (...) or BLOCKED (...)
knock() {
  local answer
  answer="$(kubectl -n "$VISITORS_NS" exec "deployment/$1" -c visitor -- \
              java -cp /app Knock "$2" 2>/dev/null | sed -n '$p' || true)"
  printf '%s' "${answer:-BLOCKED (the visitor could not even try)}"
}

visit() {   # visit <label> <web address>
  say "Door: $1  ($2)"
  info "Visitor without a badge : $(knock visitor-no-badge "$2")"
  info "Visitor with a badge    : $(knock visitor-with-badge "$2")"
}

visit "Messy Store"  "http://${MESSY}.${PRACTICE_NS}:${APP_PORT}/"
visit "School Store" "http://${APP}.${NAMESPACE}:${APP_PORT}/"

echo
info "OPEN = the visitor got an answer.   BLOCKED = a security rule (or a missing app) stopped the visit."
