#!/usr/bin/env bash
# =============================================================================
# Step 07 - Carry the images into the school.
#
# ONE TASK: copy the three images from your laptop's Docker into the kind
#           cluster nodes.
#
# Why:     the kind nodes cannot see the images on your laptop. A real
#          cluster would download images from a registry (a warehouse on the
#          internet). In this lab we simply carry the boxes in by hand.
# Store:   the delivery truck brings the boxes from the warehouse to the
#          store's back room, so the shelves can be stocked.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need kind
cluster_exists || die "The '${CLUSTER_NAME}' cluster is not built yet. Run ./02-create-cluster.sh first."

for java in $JAVA_VERSIONS; do
  image="$(image_for "$java")"
  say "Carrying ${image} into the school"
  if ! kind load docker-image "$image" --name "$CLUSTER_NAME"; then
    die "Could not load ${image}.
     - Did you run ./06-build-images.sh?
     - If the image exists and kind still refuses it, save it to a file first:
         docker save ${image} -o /tmp/${APP}-java${java}.tar
         kind load image-archive /tmp/${APP}-java${java}.tar --name ${CLUSTER_NAME}"
  fi
done

echo
ok "All three images are inside the cluster. Next: ./08-deploy-java17.sh"
