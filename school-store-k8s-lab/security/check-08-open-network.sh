#!/usr/bin/env bash
# =============================================================================
# CHECK 08 - Can any pod in the cluster walk into the practice namespace?
#
# ONE TASK: look for a "lock every door" NetworkPolicy in the practice
#           namespace. PASS or FAIL.
#
# By default Kubernetes has NO walls inside: every pod can talk to every
# other pod. A NetworkPolicy is a wall with a list of who may pass.
#
# School:  classrooms with no doors. Anyone can wander into any lesson.
# Fix:     ./fix-08-open-network.sh
# See it:  ./33-knock-on-doors.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 08 "Are the doors locked by default (a default-deny NetworkPolicy)?"

# A policy whose podSelector is empty covers EVERY pod in the namespace.
lock_all="$(kubectl -n "$PRACTICE_NS" get networkpolicies \
  -o go-template='{{range .items}}{{if not .spec.podSelector.matchLabels}}{{if not .spec.podSelector.matchExpressions}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}' \
  2>/dev/null || true)"
how_many="$(kubectl -n "$PRACTICE_NS" get networkpolicies -o name 2>/dev/null | wc -l | tr -d ' ')"

if [ -n "$lock_all" ]; then
  good "a policy covers every pod in the namespace: $(printf '%s' "$lock_all" | tr '\n' ' ')"
  good "${how_many} NetworkPolicy object(s) in total"
else
  bad "no NetworkPolicy covers all pods: any pod in the cluster can connect to this namespace"
fi

check_end "With no walls, one broken-into app can reach every other app. Lock everything first, then open only the doors you need." \
          "fix-08-open-network.sh"
