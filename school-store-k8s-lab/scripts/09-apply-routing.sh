#!/usr/bin/env bash
# =============================================================================
# Step 09 - Open the front door and give the greeter the first card.
#
# ONE TASK: create the Istio routing objects and send 100% of traffic to
#           Java 17.
#
#   Gateway          = the front door            (k8s/gateway.yaml)
#   DestinationRule  = name tags for the lanes   (k8s/destination-rule.yaml)
#   VirtualService   = the greeter's card        (generated/virtualservice.yaml)
#
# Store:   the greeter stands at the door with a card: "send every shopper to
#          the Java 17 lane". Changing that card is how we upgrade and roll
#          back later - without closing the store.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Opening the front door (Gateway)"
kubectl apply -f "${K8S_DIR}/gateway.yaml"

say "Hanging name tags on the checkout lanes (DestinationRule)"
kubectl apply -f "${K8S_DIR}/destination-rule.yaml"

say "Handing the greeter the first card: everyone to Java 17 (VirtualService)"
set_traffic 17 100

if command -v istioctl >/dev/null 2>&1; then
  say "Asking Istio to double-check our homework"
  istioctl analyze -n "$NAMESPACE" || warn "Istio found something to look at (see above)."
fi

echo
ok "Routing is set. Next: ./10-test-traffic.sh"
