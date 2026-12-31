#!/usr/bin/env bash
# =============================================================================
# Security 43 - Inspect the running cluster with kubescape.
#
# ONE TASK: run a kubescape scan of the live cluster. It changes nothing.
#
# Usage:   ./43-scan-cluster-kubescape.sh          (checklist: nsa)
#          ./43-scan-cluster-kubescape.sh mitre    (another checklist)
#
# What it is: the YAML scanners read your files. kubescape looks at what is
#          REALLY running - including things someone changed by hand - and
#          scores it against a published checklist ("framework").
# School:  the fire marshal does not read the building plans. They walk the
#          halls and try the doors.
#
# How it reaches the cluster: the scanner runs as a container on the same
#          Docker network as the kind nodes, with a copy of the cluster's
#          kubeconfig that is deleted when the scan ends.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
need docker
need kind

framework="${1:-nsa}"
case "$framework" in
  ''|*[!a-z0-9-]*) die "A framework name uses small letters, numbers and dashes - got '${framework}'." ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
kind get kubeconfig --name "$CLUSTER_NAME" --internal > "${work}/kubeconfig"
chmod 644 "${work}/kubeconfig"   # the scanner runs as a non-root user and must be able to read it

say "kubescape is walking the halls of '${PRACTICE_NS}' and '${NAMESPACE}' (checklist: ${framework})"
status=0
docker run --rm --network kind \
  -v "${work}/kubeconfig:/kubeconfig:ro" \
  -e KUBECONFIG=/kubeconfig \
  "$KUBESCAPE_IMAGE" scan framework "$framework" \
    --include-namespaces "${PRACTICE_NS},${NAMESPACE}" || status=$?

echo
if [ "$status" -eq 0 ]; then
  ok "kubescape finished. Read the table above: each row is one control and how many resources failed it."
else
  warn "kubescape stopped with exit code ${status}. If it could not reach the cluster, check that the kind cluster is running."
fi
exit "$status"
