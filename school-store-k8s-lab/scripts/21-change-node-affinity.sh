#!/usr/bin/env bash
# =============================================================================
# Step 21 - Change which rooms a class may use (the node affinity rule).
#
# ONE TASK: change the REQUIRED node affinity of one Deployment to another
#           pool, and move its pods there safely.
#
# Usage:   ./21-change-node-affinity.sh             (live version -> pool=spare)
#          ./21-change-node-affinity.sh 21 spare    (Java 21 -> pool=spare)
#          ./21-change-node-affinity.sh 21 apps     (and back)
#
# How it stays safe:
#   1. It first checks that a node with that sign exists and is open.
#      No matching room = pods stuck "Pending", so the script refuses.
#   2. The move is a rolling update: one NEW pod must be ready in the new
#      room before one OLD pod leaves. Shoppers never notice.
#
# School:  the class moves to the new wing one group at a time. Nobody stands
#          in the hallway without a room.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

java_arg="${1:-$(live_version)}"
[ -n "$java_arg" ] || die "Tell me which version to move, like: ./21-change-node-affinity.sh 21 spare"
java="$(java_number "$java_arg")"
pool="${2:-spare}"
case "$pool" in
  ''|*[!a-z0-9-]*) die "A pool name uses small letters, numbers and dashes only - got '${pool}'." ;;
esac
name="$(deploy_name "$java")"
rule_path='{.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0]}'

kubectl -n "$NAMESPACE" get deployment "$name" >/dev/null 2>&1 \
  || die "There is no Deployment called '${name}'. See what runs with ./19-show-placement.sh"

say "Check first: is there an open room with the sign pool=${pool}?"
open_rooms="$(kubectl get nodes -l "pool=${pool}" --no-headers 2>/dev/null | grep -vc 'SchedulingDisabled' || true)"
if [ "${open_rooms:-0}" -lt 1 ]; then
  die "No open node has the label pool=${pool}. The pods would be stuck 'Pending'.
     Label a node first:  ./20-change-node-labels.sh <node> ${pool}"
fi
ok "${open_rooms} open node(s) have pool=${pool}"

say "The rule today"
info "$(kubectl -n "$NAMESPACE" get deployment "$name" -o jsonpath="$rule_path")"

save_backup deployment "$name"

say "Changing the rule for ${name}: pods MUST run on pool=${pool}"
kubectl -n "$NAMESPACE" patch deployment "$name" --type=json -p "[
  {
    \"op\": \"replace\",
    \"path\": \"/spec/template/spec/affinity/nodeAffinity/requiredDuringSchedulingIgnoredDuringExecution/nodeSelectorTerms/0/matchExpressions/0/values\",
    \"value\": [\"${pool}\"]
  }
]"
kubectl -n "$NAMESPACE" annotate deployment "$name" --overwrite \
  "kubernetes.io/change-cause=node affinity: pool=${pool}" >/dev/null

say "Moving the pods one at a time (rolling update)"
wait_for_rollout "$name"

say "The rule now"
info "$(kubectl -n "$NAMESPACE" get deployment "$name" -o jsonpath="$rule_path")"

say "Who sits where"
show_pods

echo
ok "Java ${java} now runs on pool=${pool}. Changed your mind? ./25-undo-last-change.sh ${java}"
