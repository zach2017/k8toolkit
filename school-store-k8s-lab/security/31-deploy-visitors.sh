#!/usr/bin/env bash
# =============================================================================
# Security 31 - Bring in the two visitors.
#
# ONE TASK: deploy two harmless test pods into the "visitors" namespace.
#
#   visitor-no-badge    no Istio sidecar  = a stranger with no ID
#   visitor-with-badge  has a sidecar     = has an ID, but is not on any guest list
#
# They do nothing until 33-knock-on-doors.sh asks them to visit an app.
# That is how you SEE network rules working instead of just hoping.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

say "Bringing in the two visitors"
kubectl apply -f "${SECURITY_DIR}/visitors/visitors.yaml"
kubectl -n "$VISITORS_NS" rollout status deployment/visitor-no-badge --timeout="$ROLLOUT_TIMEOUT"
kubectl -n "$VISITORS_NS" rollout status deployment/visitor-with-badge --timeout="$ROLLOUT_TIMEOUT"

say "The visitors"
kubectl -n "$VISITORS_NS" get pods

echo
ok "Visitors are ready. Next: ./33-knock-on-doors.sh"
