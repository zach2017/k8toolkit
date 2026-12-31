#!/usr/bin/env bash
# =============================================================================
# Security 30 - Set up the Messy Store (INSECURE ON PURPOSE).
#
# ONE TASK: deploy a deliberately unsafe app into the "practice" namespace so
#           you have something to scan and fix.
#
# It always starts from a FRESH mess: if the practice namespace already
# exists, it is deleted first. Run this again any time you want to practice
# the whole lab from the beginning.
#
# School:  the fire marshal walks through a practice building with blocked
#          exits and frayed wires, so the students can learn to spot them.
#
# !! Practice clusters only. The script refuses to run anywhere else. !!
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
need docker
need kind

docker image inspect "$(image_for 17)" >/dev/null 2>&1 \
  || die "The app images are not built yet. Run ../scripts/06-build-images.sh and 07-load-images.sh first."

say "Sweeping out any earlier practice mess"
kubectl delete clusterrolebinding messy-store-is-cluster-admin --ignore-not-found
kubectl delete namespace "$PRACTICE_NS" --ignore-not-found --wait=true

say "Making a sloppy image tag: ${APP}:latest (this is problem 07)"
docker tag "$(image_for 17)" "${APP}:latest"
kind load docker-image "${APP}:latest" --name "$CLUSTER_NAME"

say "Deploying the Messy Store with its nine built-in problems"
kubectl apply -f "${SECURITY_DIR}/insecure/messy-store.yaml"
wait_for_messy

say "The Messy Store is running"
kubectl -n "$PRACTICE_NS" get pods

echo
ok "Mess created. Next: ./31-deploy-visitors.sh, then ./50-check-all.sh to see the report card."
