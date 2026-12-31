#!/usr/bin/env bash
# =============================================================================
# Step 18 - ROLLBACK: send everyone back to Java 21.
#
# ONE TASK: send 100% of traffic to Java 21 and 0% to Java 25.
#
# Why it is fast: we never closed the Java 21 lane. Its pods are running and
#          ready (the hot backup). A rollback is only a new card for the
#          greeter - no downloads, no restarts, no waiting.
# School:  a fire drill. You practice it on a calm day so that on a bad day
#          everybody already knows the way out.
#
# Safety:  the script refuses if Java 21 has no ready pods.
# To go forward again later:  ./17-promote-java25.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

started="$(date +%s)"

say "ROLLBACK: everyone back to Java 21. Java 25 keeps running with 0% so we can study it."
set_traffic 21 100 25 0

finished="$(date +%s)"
echo
ok "Rolled back in about $(( finished - started )) second(s). Check it: ./10-test-traffic.sh"
