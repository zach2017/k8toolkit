#!/usr/bin/env bash
# =============================================================================
# Step 03 - Put signs on the classroom doors.
#
# ONE TASK: label the three worker nodes.
#
#   school-worker    pool=apps    speed=fast
#   school-worker2   pool=apps    speed=fast
#   school-worker3   pool=spare   speed=standard
#
# School:  a label is a sign on a door: "CLASSROOM", "HAS A SMART BOARD".
#          Labels do nothing by themselves. Later, node affinity rules READ
#          these signs to decide which rooms a class may use.
# Store:   aisle signs: "FREEZER", "BAKERY". Ice cream is only stocked where
#          the sign says FREEZER.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Putting signs on the classroom doors (labels on nodes)"
kubectl label node "${CLUSTER_NAME}-worker"  pool=apps  speed=fast     --overwrite
kubectl label node "${CLUSTER_NAME}-worker2" pool=apps  speed=fast     --overwrite
kubectl label node "${CLUSTER_NAME}-worker3" pool=spare speed=standard --overwrite

say "Every room and its signs"
show_nodes

echo
ok "Doors are labeled. Next: ./04-install-istio.sh"
