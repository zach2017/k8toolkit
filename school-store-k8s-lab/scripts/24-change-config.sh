#!/usr/bin/env bash
# =============================================================================
# Step 24 - Change a setting the safe way.
#
# ONE TASK: change "today's special" for one version by creating a NEW
#           ConfigMap and pointing the Deployment at it.
#
# Usage:   ./24-change-config.sh                    (special = Bananas, live version)
#          ./24-change-config.sh "Grape Juice"      (live version)
#          ./24-change-config.sh "Grape Juice" 21   (Java 21)
#
# The safe way to change settings:
#   - Do NOT erase the old board. Write a NEW board with a new name.
#   - Point the app at the new board. That restarts the pods one at a time.
#   - The old board is still on the wall, so undo really brings it back.
#
# Store:   you write a new "Today's special" chalkboard and swap the boards.
#          The old one goes behind the counter, not in the trash.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

special="${1:-Bananas}"
case "$special" in
  ''|*[!A-Za-z0-9\ ._-]*) die "Use only letters, numbers, spaces, dots and dashes for the special - got '${special}'." ;;
esac
java_arg="${2:-$(live_version)}"
[ -n "$java_arg" ] || die "Tell me which version, like: ./24-change-config.sh \"Grape Juice\" 21"
java="$(java_number "$java_arg")"
name="$(deploy_name "$java")"
board_path='{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}'

kubectl -n "$NAMESPACE" get deployment "$name" >/dev/null 2>&1 \
  || die "There is no Deployment called '${name}'. See what runs with ./19-show-placement.sh"

new_board="${APP}-config-$(date +%Y%m%d-%H%M%S)"
old_board="$(kubectl -n "$NAMESPACE" get deployment "$name" -o jsonpath="$board_path")"

say "Writing a NEW board called ${new_board}"
mkdir -p "$OUT_DIR"
cat > "${OUT_DIR}/${new_board}.yaml" <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: ${new_board}
  namespace: ${NAMESPACE}
  labels:
    app: ${APP}
immutable: true
data:
  TODAYS_SPECIAL: "${special}"
EOF
kubectl apply -f "${OUT_DIR}/${new_board}.yaml"

save_backup deployment "$name"

say "Swapping the boards for ${name}: ${old_board} -> ${new_board}"
kubectl -n "$NAMESPACE" patch deployment "$name" --type=json -p "[
  {
    \"op\": \"replace\",
    \"path\": \"/spec/template/spec/containers/0/envFrom/0/configMapRef/name\",
    \"value\": \"${new_board}\"
  }
]"
kubectl -n "$NAMESPACE" annotate deployment "$name" --overwrite \
  "kubernetes.io/change-cause=config: TODAYS_SPECIAL=${special}" >/dev/null

say "Restarting the pods one at a time so they read the new board"
wait_for_rollout "$name"

echo
ok "Java ${java} now uses ${new_board}. See it: ./10-test-traffic.sh   Undo it: ./25-undo-last-change.sh ${java}"
