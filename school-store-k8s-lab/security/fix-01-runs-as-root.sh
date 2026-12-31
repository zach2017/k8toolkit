#!/usr/bin/env bash
# =============================================================================
# FIX 01 - Run as a normal user.
#
# ONE TASK: patch the Messy Store so it runs as user 10001 and Kubernetes
#           refuses to ever start it as root.
#
# The change is in fixes/01-run-as-normal-user.patch.yaml - read it, it is
# only a few lines.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "Taking the master key away: run as user 10001, never as root"
patch_messy "${FIXES_DIR}/01-run-as-normal-user.patch.yaml"
wait_for_messy

run_check check-01-runs-as-root.sh
