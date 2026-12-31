#!/usr/bin/env bash
# =============================================================================
# Security 42 - Look inside the images for known holes.
#
# ONE TASK: run "trivy image" on the School Store images. It changes nothing.
#
# Usage:   ./42-scan-images-trivy.sh             (Java 17, 21 and 25 images)
#          ./42-scan-images-trivy.sh 25          (only the Java 25 image)
#
# What it is: every image is a box packed with other people's software (Java,
#          the operating system). When someone finds a hole in one of those
#          parts, it gets a public number called a CVE. Trivy opens the box
#          and compares every part against the list of known holes.
# Store:   checking every can on the shelf against the product recall list.
#
# This is the best reason to keep upgrading: newer base images have the
# recalled parts replaced. Rebuild and rescan often - new holes are found
# every week, even in an image that was clean yesterday.
#
# The first run downloads the list of known holes (needs internet).
# Only HIGH and CRITICAL holes that already have a fix are shown.
# Exit code 0 = clean, 1 = at least one image has such a hole.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
need docker

if [ "$#" -gt 0 ]; then
  versions="$*"
else
  versions="$JAVA_VERSIONS"
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

worst=0
for arg in $versions; do
  java="$(java_number "$arg")"
  image="$(image_for "$java")"
  docker image inspect "$image" >/dev/null 2>&1 \
    || die "The image ${image} does not exist. Build it with ../scripts/06-build-images.sh"

  say "Packing ${image} into a file so Trivy can open it"
  docker save "$image" -o "${work}/image.tar"

  say "Trivy is checking ${image} against the list of known holes"
  status=0
  docker run --rm \
    -v "${work}:/in:ro" \
    -v "${TRIVY_CACHE_VOLUME}:/root/.cache/" \
    "$TRIVY_IMAGE" image --input /in/image.tar \
      --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 || status=$?
  [ "$status" -eq 0 ] || worst="$status"
  rm -f "${work}/image.tar"
done

echo
explain_exit "Trivy" "$worst"
exit "$worst"
