#!/usr/bin/env bash
# =============================================================================
# FIX 10 - Sealed envelopes only (strict mTLS) for the School Store.
#
# ONE TASK: apply a PeerAuthentication with mode STRICT to the "school"
#           namespace (fixes/10-mesh-strict-mtls.yaml).
#
# Who still gets in: shoppers through the front door. The ingress gateway is
#          part of the mesh and carries a badge.
# Who is stopped: pods with no sidecar, like visitor-no-badge.
#
# In a real cluster, check first that every legitimate caller has a sidecar,
# or you will lock out your own apps. Istio's default (PERMISSIVE) mode exists
# for exactly that moving-in period.
#
# See it work:  ./33-knock-on-doors.sh   and   ../scripts/10-test-traffic.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

kubectl get crd peerauthentications.security.istio.io >/dev/null 2>&1 \
  || die "Istio is not installed. Run ../scripts/04-install-istio.sh first."
kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 \
  || die "The '${NAMESPACE}' namespace does not exist. Run ../scripts/05-create-namespace.sh first."

say "Sealed envelopes only: strict mTLS for the '${NAMESPACE}' namespace"
kubectl apply -f "${FIXES_DIR}/10-mesh-strict-mtls.yaml"
sleep 2   # give Istio a moment to tell every sidecar

run_check check-10-mesh-encryption.sh
