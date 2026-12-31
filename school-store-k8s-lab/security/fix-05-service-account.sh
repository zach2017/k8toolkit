#!/usr/bin/env bash
# =============================================================================
# FIX 05 - Give the app its own badge with no extra powers.
#
# ONE TASK: create a dedicated service account, make the Messy Store use it,
#           and delete the binding that made the old badge cluster-admin.
#
# Files:   fixes/05-own-service-account.yaml
#          fixes/05-use-own-service-account.patch.yaml
#
# The rule is called LEAST PRIVILEGE: start with zero powers and add only
# what the app proves it needs.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

say "1/3 Printing a new badge: service account 'messy-store' (no API key attached)"
kubectl apply -f "${FIXES_DIR}/05-own-service-account.yaml"

say "2/3 Telling the Deployment to wear the new badge"
patch_messy "${FIXES_DIR}/05-use-own-service-account.patch.yaml"
wait_for_messy

say "3/3 Cancelling the master-key rule (deleting the cluster-admin binding)"
kubectl delete clusterrolebinding messy-store-is-cluster-admin --ignore-not-found

run_check check-05-service-account.sh
