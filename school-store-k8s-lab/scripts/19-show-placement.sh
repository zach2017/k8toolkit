#!/usr/bin/env bash
# =============================================================================
# Step 19 - Show the seating chart.
#
# ONE TASK: show which pod sits on which node, the node labels, and the
#           current traffic split. It changes nothing.
#
# Run it any time you wonder "where is everything right now?"
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "The rooms and their door signs (nodes and labels)"
show_nodes

say "Who sits where (pods and their nodes)"
show_pods

show_traffic
