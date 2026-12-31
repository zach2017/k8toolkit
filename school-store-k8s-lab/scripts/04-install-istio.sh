#!/usr/bin/env bash
# =============================================================================
# Step 04 - Hire the greeters (install Istio).
#
# ONE TASK: install Istio (control plane + ingress gateway) into the cluster.
#
# Store:   Istio is the team of greeters. "istiod" is the head greeter who
#          hands out instructions. The "ingress gateway" is the doorman at the
#          front door. Later we give them a card that says which shoppers go
#          to which checkout lane.
#
# Why the extra setting?  Istio normally adds a rule "never take away my last
#          copy". In this tiny lab Istio has only ONE copy of each part, so
#          that rule would block step 22 (emptying a node) forever. We turn it
#          off here. In real life you run 2+ copies and keep the rule.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster
need istioctl

say "Hiring the greeters (installing Istio - this takes a minute or two)"
istioctl install -y \
  --set profile=default \
  --set values.global.defaultPodDisruptionBudget.enabled=false

say "Waiting until the head greeter and the doorman are ready"
kubectl -n "$ISTIO_NAMESPACE" rollout status deployment/istiod --timeout="$ROLLOUT_TIMEOUT"
kubectl -n "$ISTIO_NAMESPACE" rollout status deployment/istio-ingressgateway --timeout="$ROLLOUT_TIMEOUT"

say "The Istio team"
kubectl -n "$ISTIO_NAMESPACE" get pods

echo
ok "Istio is installed. Next: ./05-create-namespace.sh"
