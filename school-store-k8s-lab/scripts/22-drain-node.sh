#!/usr/bin/env bash
# =============================================================================
# Step 22 - Empty one classroom for repairs.
#
# ONE TASK: cordon and drain one node (close it and move its pods elsewhere).
#
# Usage:   ./22-drain-node.sh                   (school-worker2)
#          ./22-drain-node.sh school-worker
#
# Two words to learn:
#   cordon = hang a "ROOM CLOSED" sign. Nobody new may enter. People inside stay.
#   drain  = cordon + politely walk everyone inside to another room.
#
# The PodDisruptionBudget ("at least 1 register open") is respected: pods are
# moved one at a time, and the last one waits until its replacement is ready.
#
# If it gets stuck: a pod has nowhere else to go (its node affinity allows
#          no other open node). Reopen the room with ./23-uncordon-node.sh.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

node="${1:-${CLUSTER_NAME}-worker2}"
kubectl get node "$node" >/dev/null 2>&1 \
  || die "There is no node called '${node}'. See the names with: kubectl get nodes"
case "$node" in
  *control-plane*) die "That is the school office (control plane). This lab only empties classrooms." ;;
esac

say "Who is in ${node} right now?"
kubectl get pods --all-namespaces --field-selector "spec.nodeName=${node}" \
  -o custom-columns='NAMESPACE:.metadata.namespace,POD:.metadata.name'

say "1/2 Hanging the ROOM CLOSED sign (cordon)"
kubectl cordon "$node"

say "2/2 Walking everyone to other rooms (drain)"
if kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=180s; then
  ok "${node} is empty and closed."
else
  warn "The drain did not finish. Most likely a pod has no other room it is allowed to use,
     or moving it would break the 'at least 1 available' rule.
     Look:    kubectl get pods -A -o wide | grep Pending
     Reopen:  ./23-uncordon-node.sh ${node}"
  exit 1
fi

say "Who sits where now"
show_nodes
show_pods

echo
ok "Do your repairs, then reopen the room: ./23-uncordon-node.sh ${node}"
