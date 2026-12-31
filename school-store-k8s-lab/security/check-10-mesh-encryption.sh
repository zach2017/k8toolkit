#!/usr/bin/env bash
# =============================================================================
# CHECK 10 - Does the School Store accept plain, unsealed traffic?
#
# ONE TASK: check whether strict mutual TLS is switched on for the "school"
#           namespace (or for the whole mesh). PASS or FAIL.
#
# With Istio, pods in the mesh talk in sealed envelopes: the traffic is
# encrypted and both sides show an ID badge. That is "mutual TLS" (mTLS).
# But the default mode still ACCEPTS plain postcards from pods with no badge.
# STRICT mode refuses them.
#
# School:  passing notes on open postcards vs. in sealed envelopes that only
#          open for someone with the right ID.
# Fix:     ./fix-10-mesh-encryption.sh
# See it:  ./33-knock-on-doors.sh   (visitor without a badge)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

check_start 10 "Does the School Store accept sealed envelopes only (strict mTLS)?"

mode_here="$(kubectl -n "$NAMESPACE" get peerauthentications \
  -o jsonpath='{range .items[*]}{.spec.mtls.mode}{"\n"}{end}' 2>/dev/null || true)"
mode_mesh="$(kubectl -n "$ISTIO_NAMESPACE" get peerauthentications \
  -o jsonpath='{range .items[*]}{.spec.mtls.mode}{"\n"}{end}' 2>/dev/null || true)"

if printf '%s\n' "$mode_here" | grep -qx 'STRICT'; then
  good "strict mTLS is on for the '${NAMESPACE}' namespace"
elif printf '%s\n' "$mode_mesh" | grep -qx 'STRICT'; then
  good "strict mTLS is on for the whole mesh"
else
  bad "no STRICT PeerAuthentication found: pods without an ID badge can still send plain traffic"
fi

check_end "Without strict mTLS, anything that gets onto the cluster network can talk to the app, and nobody can be sure who is calling." \
          "fix-10-mesh-encryption.sh"
