#!/usr/bin/env bash
# =============================================================================
# Security 45 - Ask Kubernetes itself: who would break the pod safety rules?
#
# ONE TASK: do a DRY RUN of the built-in Pod Security Standards on one
#           namespace. Nothing is changed - "dry run" means "only pretend".
#
# Usage:   ./45-scan-pod-security.sh             (namespace: practice)
#          ./45-scan-pod-security.sh school      (namespace: school)
#
# What it is: Kubernetes ships with three ready-made rule books for pods:
#
#   privileged   anything goes               (the default)
#   baseline     blocks the known-dangerous settings
#   restricted   today's best practice: no root, no extra powers
#
# This scanner needs nothing installed. It asks the cluster: "if I switched
# this namespace to baseline / restricted, which running pods would break it?"
#
# School:  a fire DRILL. Nobody is sent home - you just learn who would not
#          have made it out.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

ns="${1:-$PRACTICE_NS}"
kubectl get namespace "$ns" >/dev/null 2>&1 || die "There is no namespace called '${ns}'."

for level in baseline restricted; do
  say "Pretend the '${level}' rule book is switched on in '${ns}'. Who breaks it?"
  kubectl label --dry-run=server --overwrite namespace "$ns" \
    "pod-security.kubernetes.io/enforce=${level}"
done

echo
info "No 'Warning:' lines above = every pod already follows that rule book."
info "In an Istio namespace you will see warnings about 'istio-init'. That helper needs"
info "network powers; the Istio CNI plugin removes that need (see the tutorial)."
