#!/usr/bin/env bash
# =============================================================================
# Step 11 - Bring in the Java 21 cashiers (but send them nobody yet).
#
# ONE TASK: deploy the Java 21 version NEXT TO Java 17. It gets 0% of traffic.
#
# Store:   new cashiers arrive, log in to their registers and stand ready.
#          The greeter's card still says "everyone to Java 17", so no shopper
#          meets them yet. The old lane never closes.
#
# This is the heart of a safe upgrade: start the new thing BESIDE the old
# thing instead of replacing it.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

deploy_version 21

say "Both versions are now running side by side"
show_pods
show_traffic

echo
ok "Java 21 is standing by with 0% of the shoppers. Next: ./12-canary-java21.sh"
