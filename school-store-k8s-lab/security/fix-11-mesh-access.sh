#!/usr/bin/env bash
# =============================================================================
# FIX 11 - Add a guest list for the School Store.
#
# ONE TASK: apply an AuthorizationPolicy that lets ONLY Istio's ingress
#           gateway (the front door) call the School Store, with GET requests
#           (fixes/11-mesh-allow-front-door-only.yaml).
#
# Do fix 10 first. The guest list names callers by their ID badge, and only
# strict mTLS makes sure every caller shows one.
#
# The rule protects every pod with the label app=school-store. It does not
# name a Java version, so it keeps working through every upgrade.
#
# See it work:
#   ./33-knock-on-doors.sh           the visitor WITH a badge now gets "answer 403"
#   ../scripts/10-test-traffic.sh    real shoppers still get in through the front door
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

kubectl get crd authorizationpolicies.security.istio.io >/dev/null 2>&1 \
  || die "Istio is not installed. Run ../scripts/04-install-istio.sh first."
kubectl get namespace "$NAMESPACE" >/dev/null 2>&1 \
  || die "The '${NAMESPACE}' namespace does not exist. Run ../scripts/05-create-namespace.sh first."

if ! CHECK_QUIET=1 "${SECURITY_DIR}/check-10-mesh-encryption.sh" >/dev/null 2>&1; then
  warn "Strict mTLS (fix 10) is not on yet. The guest list works best with it: ./fix-10-mesh-encryption.sh"
fi

say "Posting the guest list: only the front door may call the School Store"
kubectl apply -f "${FIXES_DIR}/11-mesh-allow-front-door-only.yaml"
sleep 2   # give Istio a moment to tell every sidecar

run_check check-11-mesh-access.sh
