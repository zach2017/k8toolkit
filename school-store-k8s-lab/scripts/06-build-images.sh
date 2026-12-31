#!/usr/bin/env bash
# =============================================================================
# Step 06 - Bake the three images.
#
# ONE TASK: build the School Store image three times: on Java 17, 21 and 25.
#
#   school-store:1.0.0-java17
#   school-store:1.0.0-java21
#   school-store:1.0.0-java25
#
# School:  an image is a sealed box with one edition of a textbook inside.
#          Same lessons (our code), three editions of the paper it is printed
#          on (the Java version). Each box gets an exact label, never "latest".
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need docker

for java in $JAVA_VERSIONS; do
  say "Baking the School Store image on Java ${java}"
  docker build --build-arg "JAVA_VERSION=${java}" -t "$(image_for "$java")" "$APP_DIR"
done

say "The images on your laptop"
docker images "$APP"

echo
ok "Three images baked. Next: ./07-load-images.sh"
