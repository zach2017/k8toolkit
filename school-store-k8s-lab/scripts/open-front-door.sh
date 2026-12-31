#!/usr/bin/env bash
# =============================================================================
# Helper - Hold the front door open so you can visit with a web browser.
#
# ONE TASK: forward a port on your laptop to Istio's ingress gateway.
#
# Usage:   ./open-front-door.sh        then open  http://localhost:8080
#          BROWSER_PORT=9090 ./open-front-door.sh
#
# The door stays open until you press Ctrl+C. Refresh the page a few times
# during a canary and watch the Java version change.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Front door is open: http://localhost:${BROWSER_PORT}   (press Ctrl+C to close it)"
kubectl -n "$ISTIO_NAMESPACE" port-forward svc/istio-ingressgateway "${BROWSER_PORT}:80"
