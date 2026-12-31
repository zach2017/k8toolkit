#!/usr/bin/env bash
# =============================================================================
# FIX 02 - Take away the powers the app does not need.
#
# ONE TASK: patch the Messy Store: not privileged, no privilege escalation,
#           drop all capabilities, default seccomp profile, read-only files.
#
# The change is in fixes/02-take-away-extra-powers.patch.yaml
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "Collecting the extra keys: no privileged mode, no extra powers, read-only files"
patch_messy "${FIXES_DIR}/02-take-away-extra-powers.patch.yaml"
wait_for_messy

run_check check-02-too-much-power.sh
