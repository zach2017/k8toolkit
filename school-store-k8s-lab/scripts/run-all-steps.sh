#!/usr/bin/env bash
# =============================================================================
# Helper - Run the whole main lab, steps 01 to 18, in order.
#
# ONE TASK: call the step scripts one after another, pausing between them.
#
# Usage:   ./run-all-steps.sh          (press Enter between steps)
#          AUTO=1 ./run-all-steps.sh   (no pauses)
#
# This is the school bus that stops at every station. The first time through,
# running each step by hand teaches you more.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

run_step() {
  say "RUNNING: $*"
  "${SCRIPTS_DIR}/$1" "${@:2}"
  if [ "${AUTO:-0}" != "1" ]; then
    printf '\n--- Press Enter for the next step (Ctrl+C to stop) ---'
    read -r _
  fi
}

run_step 01-check-tools.sh
run_step 02-create-cluster.sh
run_step 03-label-nodes.sh
run_step 04-install-istio.sh
run_step 05-create-namespace.sh
run_step 06-build-images.sh
run_step 07-load-images.sh
run_step 08-deploy-java17.sh
run_step 09-apply-routing.sh
run_step 10-test-traffic.sh

run_step 11-deploy-java21.sh
run_step 12-canary-java21.sh 10
run_step 10-test-traffic.sh
run_step 12-canary-java21.sh 50
run_step 10-test-traffic.sh
run_step 13-promote-java21.sh
run_step 10-test-traffic.sh
run_step 14-retire-java17.sh

run_step 15-deploy-java25.sh
run_step 16-canary-java25.sh 10
run_step 10-test-traffic.sh
run_step 17-promote-java25.sh
run_step 10-test-traffic.sh

run_step 18-rollback-to-java21.sh
run_step 10-test-traffic.sh

echo
ok "Main lab finished. Explore steps 19 to 25, then the security lab in ../security/."
