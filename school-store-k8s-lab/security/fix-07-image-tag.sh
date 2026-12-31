#!/usr/bin/env bash
# =============================================================================
# FIX 07 - Use an exact image version.
#
# ONE TASK: switch the Messy Store from school-store:latest to
#           school-store:1.0.0-java25.
#
# The change is in fixes/07-exact-image-tag.patch.yaml
# (That image was loaded into the cluster by ../scripts/07-load-images.sh.)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "Putting a real label on the can: image $(image_for 25)"
patch_messy "${FIXES_DIR}/07-exact-image-tag.patch.yaml"
wait_for_messy

run_check check-07-image-tag.sh
