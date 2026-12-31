#!/usr/bin/env bash
# =============================================================================
# Step 20 - Change the sign on a classroom door.
#
# ONE TASK: change the "pool" label on one node.
#
# Usage:   ./20-change-node-labels.sh                        (school-worker3 -> pool=apps)
#          ./20-change-node-labels.sh school-worker3 spare   (put it back)
#
# What to learn: changing a door sign does NOT move anyone who is already
#          sitting in a room. That is what the long word
#          "IgnoredDuringExecution" means. Only NEW pods read the new sign.
# School:  you turn the spare room into a classroom. The classes already in
#          session stay where they are. The next class to start may use it.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

node="${1:-${CLUSTER_NAME}-worker3}"
pool="${2:-apps}"
case "$pool" in
  ''|*[!a-z0-9-]*) die "A pool name uses small letters, numbers and dashes only - got '${pool}'." ;;
esac
kubectl get node "$node" >/dev/null 2>&1 \
  || die "There is no node called '${node}'. See the names with: kubectl get nodes"

say "Before: the door signs and who sits where"
show_nodes
show_pods

say "Changing the sign on ${node} to pool=${pool}"
kubectl label node "$node" "pool=${pool}" --overwrite

say "After: the sign changed, but look - nobody moved"
show_nodes
show_pods

echo
ok "Label changed. Pods only move when they are re-created (a rollout). See ./21-change-node-affinity.sh"
