#!/usr/bin/env bash
# =============================================================================
# Security 99 - Clean up the security lab.
#
# ONE TASK: remove everything the security lab created. The main lab (the
#           School Store and its routing) keeps running.
#
# Removed: the practice, visitors and scanners namespaces, the cluster-admin
#          binding, and the two Istio security rules in the school namespace.
# Kept:    the scanner images and Trivy's download cache on your laptop.
#          Remove those with:  docker volume rm school-trivy-cache
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

say "Removing the Istio security rules from '${NAMESPACE}'"
kubectl delete -f "${FIXES_DIR}/11-mesh-allow-front-door-only.yaml" --ignore-not-found
kubectl delete -f "${FIXES_DIR}/10-mesh-strict-mtls.yaml" --ignore-not-found

say "Removing the cluster-admin binding"
kubectl delete clusterrolebinding messy-store-is-cluster-admin --ignore-not-found

say "Removing the practice, visitors and scanners namespaces"
kubectl delete namespace "$PRACTICE_NS" "$VISITORS_NS" "$SCANNERS_NS" --ignore-not-found --wait=true

echo
ok "Security lab removed. Start again any time with ./30-deploy-insecure-app.sh"
