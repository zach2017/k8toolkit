#!/usr/bin/env bash
# =============================================================================
# Security 41 - Scan YAML files with Trivy.
#
# ONE TASK: run "trivy config" over a folder of YAML files. It changes nothing.
#
# Usage:   ./41-scan-yaml-trivy.sh                  (the insecure practice files)
#          ./41-scan-yaml-trivy.sh ../generated     (the real School Store files)
#
# Why two YAML scanners? They carry different checklists. Like asking two
# teachers to proofread: each one catches things the other missed.
#
# Each finding has a severity: LOW, MEDIUM, HIGH or CRITICAL. Fix the
# CRITICAL and HIGH ones first.
#
# Exit code 0 = clean, 1 = problems found.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
need docker

target="$(scan_target "${1:-}")"

say "Trivy is reading the YAML files in ${target}"
status=0
docker run --rm \
  -v "${target}:/scan:ro" \
  -v "${TRIVY_CACHE_VOLUME}:/root/.cache/" \
  "$TRIVY_IMAGE" config --exit-code 1 /scan || status=$?

echo
explain_exit "Trivy" "$status"
exit "$status"
