#!/usr/bin/env bash
# =============================================================================
# Step 99 - Lock up and go home.
#
# ONE TASK: delete the whole kind cluster. Everything inside it is gone.
#
# Your laptop keeps: the Docker images, and the generated/ and backups/
# folders. Remove the images with:  docker rmi $(docker images -q school-store)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need kind

if cluster_exists; then
  say "Deleting the '${CLUSTER_NAME}' cluster"
  kind delete cluster --name "$CLUSTER_NAME"
  ok "The cluster is gone."
else
  ok "There is no '${CLUSTER_NAME}' cluster. Nothing to delete."
fi
