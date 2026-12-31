#!/usr/bin/env bash
# =============================================================================
# Step 17 - Promote Java 25: it now serves everyone.
#
# ONE TASK: send 100% of traffic to Java 25 and 0% to Java 21.
#
# Java 21 keeps running as the hot backup (0% of the shoppers).
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Promoting Java 25 to 100%. Java 21 stays as the hot backup."
set_traffic 25 100 21 0

echo
ok "Java 25 serves everyone. Test it: ./10-test-traffic.sh"
info "Something wrong? One script sends everyone back: ./18-rollback-to-java21.sh"
