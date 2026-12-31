#!/usr/bin/env bash
# =============================================================================
# Step 16 - Taste test: send a small share of shoppers to Java 25.
#
# ONE TASK: change the traffic split between Java 21 and Java 25.
#
# Usage:   ./16-canary-java25.sh        (10% to Java 25)
#          ./16-canary-java25.sh 50     (50% to Java 25)
#
# After each run:  ./10-test-traffic.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster

percent="${1:-10}"
case "$percent" in
  ''|*[!0-9]*) die "Give a whole number from 1 to 99, like: ./16-canary-java25.sh 10" ;;
esac
if [ "$percent" -lt 1 ] || [ "$percent" -gt 99 ]; then
  die "Give a number from 1 to 99. For 100% use ./17-promote-java25.sh"
fi

say "Sending ${percent}% of the shoppers to Java 25, the rest stay on Java 21"
set_traffic 21 $(( 100 - percent )) 25 "$percent"

echo
ok "Canary is live. Test it: ./10-test-traffic.sh   Happy? Raise it or promote (./17-promote-java25.sh)"
