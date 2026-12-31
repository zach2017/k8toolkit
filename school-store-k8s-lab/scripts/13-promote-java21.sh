#!/usr/bin/env bash
# =============================================================================
# Step 13 - Promote Java 21: it now serves everyone.
#
# ONE TASK: send 100% of traffic to Java 21 and 0% to Java 17.
#
# Important: Java 17 is NOT deleted. Its pods keep running with 0% of the
#          shoppers. That is the HOT BACKUP: if Java 21 misbehaves, one script
#          sends everyone back in seconds, because the old lane is still open
#          and staffed.
# School:  the substitute teacher is already in the building, not at home.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

say "Promoting Java 21 to 100%. Java 17 stays as the hot backup."
set_traffic 21 100 17 0

echo
ok "Java 21 serves everyone. Test it: ./10-test-traffic.sh"
info "Leave Java 17 running for a while (the 'bake time'). When you trust Java 21: ./14-retire-java17.sh"
