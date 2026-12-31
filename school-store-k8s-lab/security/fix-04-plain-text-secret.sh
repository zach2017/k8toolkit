#!/usr/bin/env bash
# =============================================================================
# FIX 04 - Move the password into a Secret.
#
# ONE TASK: replace the plain-text password with a Kubernetes Secret that the
#           app reads from a read-only file.
#
# What it does:
#   1. Makes a brand-new random password. (The old one was on the notice
#      board, so it counts as leaked. Never just move a leaked password.)
#   2. Stores it in a Secret called messy-store-db.
#   3. Wipes the old password off the ConfigMap.
#   4. Mounts the Secret as the file /etc/store-secrets/DB_PASSWORD.
#
# Good to know: a Secret is only lightly wrapped (base64), not locked in a
# safe. It is safer than a ConfigMap because Kubernetes can limit who may
# read Secrets, and can encrypt them on disk. See the tutorial for more.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

secret_name="${MESSY}-db"

if kubectl -n "$PRACTICE_NS" get secret "$secret_name" >/dev/null 2>&1; then
  say "The Secret ${secret_name} already exists - keeping it"
else
  say "1/4 Making a brand-new random password (it is never shown on screen)"
  new_password="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')"

  say "2/4 Storing it in the Secret ${secret_name}"
  # The password travels through a pipe, not the command line, so it does
  # not show up in your shell history or in the list of running programs.
  printf '%s' "$new_password" \
    | kubectl -n "$PRACTICE_NS" create secret generic "$secret_name" --from-file=DB_PASSWORD=/dev/stdin
  unset new_password
fi

say "3/4 Wiping the old password off the notice board (ConfigMap)"
old="$(kubectl -n "$PRACTICE_NS" get configmap "${MESSY}-config" -o jsonpath='{.data.DB_PASSWORD}' 2>/dev/null || true)"
if [ -n "$old" ]; then
  kubectl -n "$PRACTICE_NS" patch configmap "${MESSY}-config" --type=json \
    -p '[{"op": "remove", "path": "/data/DB_PASSWORD"}]'
else
  info "Already gone."
fi

say "4/4 Giving the app the Secret as a read-only file"
patch_messy "${FIXES_DIR}/04-mount-secret-as-file.patch.yaml"
# Restart, so no running pod still carries the old password as a variable.
kubectl -n "$PRACTICE_NS" rollout restart "deployment/${MESSY}"
wait_for_messy

run_check check-04-plain-text-secret.sh
