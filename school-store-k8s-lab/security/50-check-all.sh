#!/usr/bin/env bash
# =============================================================================
# Security 50 - The report card.
#
# ONE TASK: run every check-*.sh script and print one PASS/FAIL line each,
#           plus a score. It changes nothing.
#
# Run it first (lots of FAIL), fix one problem, run it again, and watch the
# score climb. To see the details of one check, run that check by itself.
#
# Exit code 0 = every check passed. Not 0 = at least one failed.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "Security report card"
passed=0
failed=0
for check in "${SECURITY_DIR}"/check-[0-9]*.sh; do
  if CHECK_QUIET=1 "$check"; then
    passed=$(( passed + 1 ))
  else
    failed=$(( failed + 1 ))
  fi
done

echo
total=$(( passed + failed ))
if [ "$failed" -eq 0 ]; then
  ok "Score: ${passed} of ${total}. Every check passed."
else
  warn "Score: ${passed} of ${total}. ${failed} problem(s) left.
     Run a failing check by itself to see why it matters and which script fixes it."
  exit 1
fi
