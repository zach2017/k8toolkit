#!/usr/bin/env bash
# =============================================================================
# Step 23 - Reopen the classroom.
#
# ONE TASK: uncordon one node so new pods may be placed on it again.
#
# Usage:   ./23-uncordon-node.sh                   (school-worker2)
#          ./23-uncordon-node.sh school-worker
#
# What to learn: reopening a room does not pull anyone back in. Pods that
#          moved away stay where they are until something re-creates them.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

node="${1:-${CLUSTER_NAME}-worker2}"
kubectl get node "$node" >/dev/null 2>&1 \
  || die "There is no node called '${node}'. See the names with: kubectl get nodes"

say "Taking down the ROOM CLOSED sign on ${node} (uncordon)"
kubectl uncordon "$node"

say "The rooms"
show_nodes

echo
ok "${node} is open again."
info "Want the pods spread out again? Restart a version: kubectl -n ${NAMESPACE} rollout restart deployment/<name>"
