#!/usr/bin/env bash
# =============================================================================
# CHECK 03 - Does the app reach into the node's own disk?
#
# ONE TASK: look for hostPath volumes in the Messy Store. PASS or FAIL.
#
# A hostPath volume mounts a folder of the NODE into the pod. The Messy Store
# mounts "/", which is the node's entire disk - other apps' data, passwords,
# the lot.
# School:  one student with a key to every locker in the hallway.
# Fix:     ./fix-03-host-path.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 03 "Does the app keep out of the node's own disk (no hostPath)?"

found=0
while IFS='=' read -r volume path; do
  [ -n "$path" ] || continue
  found=1
  bad "volume '${volume}' mounts the node folder '${path}' into the pod"
done <<EOF
$(messy_field '{range .spec.template.spec.volumes[*]}{.name}{"="}{.hostPath.path}{"\n"}{end}')
EOF
[ "$found" -eq 1 ] || good "no hostPath volumes"

check_end "A pod that can read the node's disk can read every other app's files and secrets on that node." \
          "fix-03-host-path.sh"
