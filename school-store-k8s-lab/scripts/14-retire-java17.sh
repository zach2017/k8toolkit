#!/usr/bin/env bash
# =============================================================================
# Step 14 - Retire Java 17.
#
# ONE TASK: remove the Java 17 Deployment, AFTER Java 21 has proven itself.
#
# Safety:  the script refuses if Java 17 still gets any shoppers.
#
# School:  the old textbooks go to the storage room only after the new
#          edition has been used for a while with no surprises.
# Rule:    keep at most TWO versions running: the live one + one hot backup.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

retire_version 17

say "What is running now"
show_pods

echo
ok "Java 17 is retired. Next upgrade: ./15-deploy-java25.sh"
