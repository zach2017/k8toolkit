#!/usr/bin/env bash
# =============================================================================
# Step 02 - Build the school.
#
# ONE TASK: create a kind cluster named "school" with 1 control-plane node
#           and 3 worker nodes (see k8s/kind-cluster.yaml).
#
# School:  the control plane is the school office. The three workers are
#          classrooms. Right now the rooms are empty and have no door signs.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need docker
need kind
need kubectl

if cluster_exists; then
  ok "The '${CLUSTER_NAME}' cluster is already built. Nothing to do."
else
  say "Building the school: 1 office + 3 classrooms (this takes a minute or two)"
  if [ -n "$KIND_NODE_IMAGE" ]; then
    info "Using the Kubernetes image you asked for: ${KIND_NODE_IMAGE}"
    kind create cluster --name "$CLUSTER_NAME" --config "${K8S_DIR}/kind-cluster.yaml" \
      --image "$KIND_NODE_IMAGE" --wait 180s
  else
    kind create cluster --name "$CLUSTER_NAME" --config "${K8S_DIR}/kind-cluster.yaml" \
      --wait 180s
  fi
fi

# Point kubectl at the school, so every later script talks to the right place.
kubectl config use-context "$KUBE_CONTEXT" >/dev/null

say "The rooms in our school"
kubectl get nodes

echo
ok "School is built. Next: ./03-label-nodes.sh"
