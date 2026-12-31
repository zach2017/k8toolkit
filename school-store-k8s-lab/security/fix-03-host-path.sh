#!/usr/bin/env bash
# =============================================================================
# FIX 03 - Stop mounting the node's disk.
#
# ONE TASK: remove the hostPath volume (and its mount) from the Messy Store.
#
# The change is in fixes/03-remove-host-path.patch.yaml
# Need to keep data? Use a PersistentVolumeClaim (a locker of your own),
# never the node's disk.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "Handing back the key to every locker: removing the hostPath volume"
patch_messy "${FIXES_DIR}/03-remove-host-path.patch.yaml"
wait_for_messy

run_check check-03-host-path.sh
