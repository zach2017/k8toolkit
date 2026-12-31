#!/usr/bin/env bash
# =============================================================================
# Security 32 - Get the scanners.
#
# ONE TASK: download the three scanner images that run on your laptop.
#           Nothing is installed - they are just Docker images you can delete.
#
#   kube-linter   reads YAML files and points out risky settings
#   Trivy         reads YAML files AND looks inside images for known holes
#   kubescape     inspects the running cluster against published checklists
#
# (The fourth scanner, kube-bench, runs INSIDE the cluster. Script 44 starts it.)
#
# Store:   the health inspector's toolkit: thermometer, flashlight, checklist.
#
# Each image uses an exact version. At the end the script prints each image's
# digest - its fingerprint. Write those down: a tag can be moved to a
# different image, a digest cannot.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
need docker

for image in "$KUBE_LINTER_IMAGE" "$TRIVY_IMAGE" "$KUBESCAPE_IMAGE"; do
  say "Fetching ${image}"
  docker pull "$image"
done

say "Fingerprints (digests) of the scanners you now have"
for image in "$KUBE_LINTER_IMAGE" "$TRIVY_IMAGE" "$KUBESCAPE_IMAGE"; do
  info "$(docker image inspect --format '{{index .RepoDigests 0}}' "$image" 2>/dev/null || echo "${image} (no digest recorded)")"
done

echo
ok "Scanners are ready. Try: ./40-scan-yaml-kube-linter.sh"
