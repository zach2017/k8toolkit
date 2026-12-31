#!/usr/bin/env bash
# =============================================================================
# Step 08 - Open the store on Java 17.
#
# ONE TASK: deploy the School Store version that runs on Java 17 (2 pods).
#
# Watch for: the pods land ONLY on school-worker and school-worker2. Those are
#          the rooms whose door sign says pool=apps. That is node affinity
#          doing its job. school-worker3 (pool=spare) stays empty.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

deploy_version 17

say "Where did the pods land?"
show_pods

echo
ok "Java 17 is running. Next: ./09-apply-routing.sh"
