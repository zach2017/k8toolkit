#!/usr/bin/env bash
# =============================================================================
# Step 25 - Undo the last change to one version.
#
# ONE TASK: roll one Deployment back to how it was before its last change
#           (kubectl rollout undo).
#
# Usage:   ./25-undo-last-change.sh         (live version)
#          ./25-undo-last-change.sh 21      (Java 21)
#
# Two kinds of "go back" - know the difference:
#   Step 18 (Istio)   switches shoppers BETWEEN two versions. Takes seconds.
#   Step 25 (this)    rewinds ONE version to its previous settings: the last
#                     change to its config, node affinity or image. The pods
#                     restart one at a time, so it takes a little longer.
#
# School:  the teacher flips the lesson plan back one page.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

java_arg="${1:-$(live_version)}"
[ -n "$java_arg" ] || die "Tell me which version, like: ./25-undo-last-change.sh 21"
java="$(java_number "$java_arg")"
name="$(deploy_name "$java")"

kubectl -n "$NAMESPACE" get deployment "$name" >/dev/null 2>&1 \
  || die "There is no Deployment called '${name}'. See what runs with ./19-show-placement.sh"

say "The change history of ${name}"
kubectl -n "$NAMESPACE" rollout history "deployment/${name}"

say "Going back one step"
kubectl -n "$NAMESPACE" rollout undo "deployment/${name}"
wait_for_rollout "$name"

say "Who sits where"
show_pods

echo
ok "${name} is back to its previous settings. Check it: ./10-test-traffic.sh"
