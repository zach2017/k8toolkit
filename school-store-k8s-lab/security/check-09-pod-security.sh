#!/usr/bin/env bash
# =============================================================================
# CHECK 09 - Is there a rule that stops the NEXT mess?
#
# ONE TASK: check whether the practice namespace enforces the "restricted"
#           Pod Security Standard. PASS or FAIL.
#
# Fixes 01-03 cleaned up ONE app. Nothing stops someone from deploying a new
# root, privileged pod tomorrow. A label on the namespace makes Kubernetes
# itself refuse such pods at the door.
#
# School:  cleaning one messy locker vs. having a school rule about lockers.
# Fix:     ./fix-09-pod-security.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 09 "Does the namespace refuse unsafe pods (Pod Security: restricted)?"

level="$(kubectl get namespace "$PRACTICE_NS" \
  -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}' 2>/dev/null || true)"

case "$level" in
  restricted) good "the namespace enforces the 'restricted' rule book" ;;
  baseline)   bad "the namespace enforces 'baseline' - a good start, but 'restricted' is the goal here" ;;
  *)          bad "no pod-security rule is enforced: any pod, however unsafe, is let in" ;;
esac

check_end "Fixing one app is cleaning up. A namespace rule is prevention: the next unsafe pod is refused before it ever runs." \
          "fix-09-pod-security.sh"
