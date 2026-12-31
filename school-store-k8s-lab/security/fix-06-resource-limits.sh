#!/usr/bin/env bash
# =============================================================================
# FIX 06 - Set requests and limits.
#
# ONE TASK: give the Messy Store requests and a memory limit, and add a
#           LimitRange so future apps in this namespace get defaults too.
#
# Files:   fixes/06-resource-limits.patch.yaml   (this app)
#          fixes/06-limit-range.yaml             (house rule for the namespace)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "1/2 One cart per shopper: setting requests and a memory limit"
patch_messy "${FIXES_DIR}/06-resource-limits.patch.yaml"
wait_for_messy

say "2/2 Posting the house rule for everyone who forgets (LimitRange)"
kubectl apply -f "${FIXES_DIR}/06-limit-range.yaml"

run_check check-06-resource-limits.sh
