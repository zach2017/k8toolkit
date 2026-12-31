#!/usr/bin/env bash
# =============================================================================
# CHECK 07 - Do we know exactly which image is running?
#
# ONE TASK: check the Messy Store's image name. PASS or FAIL.
#
#   school-store:latest          FAIL  "latest" can point to anything tomorrow
#   school-store                 FAIL  no tag means "latest"
#   school-store:1.0.0-java25    PASS  an exact version
#   school-store@sha256:...      PASS  a digest - the image's fingerprint (best)
#
# Store:   a can with the label torn off. It might be soup. It might be paint.
# Fix:     ./fix-07-image-tag.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 07 "Does the image have an exact version (not 'latest')?"

image="$(messy_field '{.spec.template.spec.containers[0].image}')"
last_part="${image##*/}"     # drop any registry and folder in front

case "$last_part" in
  *@sha256:*) good "pinned by digest: ${image}" ;;
  *:latest)   bad "uses the tag 'latest': ${image}" ;;
  *:*)        good "uses an exact tag: ${image}" ;;
  *)          bad "has no tag at all, which means 'latest': ${image}" ;;
esac

check_end "With 'latest' you cannot say what is running, cannot roll back to 'the one before', and can be handed a swapped image without noticing." \
          "fix-07-image-tag.sh"
