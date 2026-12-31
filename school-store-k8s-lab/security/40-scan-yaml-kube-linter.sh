#!/usr/bin/env bash
# =============================================================================
# Security 40 - Scan YAML files with kube-linter.
#
# ONE TASK: run kube-linter over a folder of YAML files. It changes nothing.
#
# Usage:   ./40-scan-yaml-kube-linter.sh                  (the insecure practice files)
#          ./40-scan-yaml-kube-linter.sh ../generated     (the real School Store files)
#
# What it is: a spell checker for Kubernetes files. It reads the YAML BEFORE
#          anything reaches the cluster and points at risky lines: runs as
#          root, no limits, "latest" tag, and so on.
# School:  the teacher proofreads your essay before you hand it in.
#
# Exit code 0 = clean, not 0 = problems found.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
need docker

target="$(scan_target "${1:-}")"

say "kube-linter is reading the YAML files in ${target}"
status=0
docker run --rm -v "${target}:/scan:ro" "$KUBE_LINTER_IMAGE" lint /scan || status=$?

echo
explain_exit "kube-linter" "$status"
exit "$status"
