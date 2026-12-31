#!/usr/bin/env bash
# =============================================================================
# Step 12 - Taste test: send a small share of shoppers to Java 21.
#
# ONE TASK: change the traffic split between Java 17 and Java 21.
#
# Usage:   ./12-canary-java21.sh        (10% to Java 21)
#          ./12-canary-java21.sh 50     (50% to Java 21)
#
# Store:   the free-sample table. A few shoppers try the new recipe. If they
#          make a face, you pull the samples and almost nobody noticed.
#          This is called a "canary" release.
#
# After each run:  ./10-test-traffic.sh   (and look for errors)
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

percent="${1:-10}"
case "$percent" in
  ''|*[!0-9]*) die "Give a whole number from 1 to 99, like: ./12-canary-java21.sh 10" ;;
esac
if [ "$percent" -lt 1 ] || [ "$percent" -gt 99 ]; then
  die "Give a number from 1 to 99. For 100% use ./13-promote-java21.sh"
fi

say "Sending ${percent}% of the shoppers to Java 21, the rest stay on Java 17"
set_traffic 17 $(( 100 - percent )) 21 "$percent"

echo
ok "Canary is live. Test it: ./10-test-traffic.sh   Happy? Raise it (./12-canary-java21.sh 50) or promote (./13-promote-java21.sh)"
