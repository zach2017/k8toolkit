#!/usr/bin/env bash
# =============================================================================
# Step 15 - Bring in the Java 25 cashiers (0% of traffic).
#
# ONE TASK: deploy the Java 25 version next to Java 21.
#
# Same safe pattern as step 11. Upgrades should feel boring: the same small
# steps every time, so nobody has to be a hero.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

deploy_version 25

say "Both versions are now running side by side"
show_pods
show_traffic

echo
ok "Java 25 is standing by with 0% of the shoppers. Next: ./16-canary-java25.sh"
