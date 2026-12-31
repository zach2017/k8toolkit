#!/usr/bin/env bash
# =============================================================================
# Step 05 - Open a wing of the school for our app.
#
# ONE TASK: create the "school" namespace with Istio sidecar injection on.
#
# School:  a namespace is one wing of the building. The label
#          istio-injection=enabled means every pod that moves into this wing
#          gets a helper (the Istio sidecar) standing next to it. The helper
#          is how Istio steers and protects the pod's traffic.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Opening the 'school' wing"
kubectl apply -f "${K8S_DIR}/namespace.yaml"

say "The wing and its labels"
kubectl get namespace "$NAMESPACE" --show-labels

echo
ok "Namespace is ready. Next: ./06-build-images.sh"
