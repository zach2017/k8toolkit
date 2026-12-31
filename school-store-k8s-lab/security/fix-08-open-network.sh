#!/usr/bin/env bash
# =============================================================================
# FIX 08 - Lock the doors, then open exactly one.
#
# ONE TASK: add two NetworkPolicies to the practice namespace.
#
#   fixes/08-network-default-deny.yaml         nobody may come in
#   fixes/08-network-allow-school-store.yaml   ...except School Store pods, on port 8080
#
# kind's built-in network plugin enforces NetworkPolicies. On other clusters,
# check that the network plugin does too - a policy that nothing enforces is
# a "KEEP OUT" sign with no door behind it.
#
# See it work:  ./33-knock-on-doors.sh   (both visitors are now BLOCKED)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "1/2 Locking every door in '${PRACTICE_NS}' (default deny)"
kubectl apply -f "${FIXES_DIR}/08-network-default-deny.yaml"

say "2/2 Opening one door for one visitor: the School Store, port 8080"
kubectl apply -f "${FIXES_DIR}/08-network-allow-school-store.yaml"

say "The walls in '${PRACTICE_NS}' now"
kubectl -n "$PRACTICE_NS" get networkpolicies

run_check check-08-open-network.sh
