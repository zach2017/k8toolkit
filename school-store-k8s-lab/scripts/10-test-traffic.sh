#!/usr/bin/env bash
# =============================================================================
# Step 10 - Send pretend shoppers and count who served them.
#
# ONE TASK: send N requests through the front door and count how many were
#           answered by each Java version. It changes nothing.
#
# Usage:   ./10-test-traffic.sh         (50 shoppers)
#          ./10-test-traffic.sh 200     (200 shoppers)
#
# Run this after EVERY traffic change. The split is like flipping a weighted
# coin, so 10% will not be exactly 5 out of 50 - close is correct.
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_cluster
need curl

count="${1:-50}"
case "$count" in
  ''|*[!0-9]*) die "Tell me how many shoppers as a number, like: ./10-test-traffic.sh 50" ;;
esac
[ "$count" -gt 0 ] || die "Send at least 1 shopper."

url="http://127.0.0.1:${TEST_PORT}/"
answers="$(mktemp)"
pf_pid=""
cleanup() {
  [ -z "$pf_pid" ] || kill "$pf_pid" 2>/dev/null || true
  rm -f "$answers"
}
trap cleanup EXIT

say "Opening a temporary front door on 127.0.0.1:${TEST_PORT}"
kubectl -n "$ISTIO_NAMESPACE" port-forward svc/istio-ingressgateway "${TEST_PORT}:80" >/dev/null 2>&1 &
pf_pid=$!

tries=0
until curl -s -o /dev/null --max-time 2 "$url"; do
  tries=$(( tries + 1 ))
  kill -0 "$pf_pid" 2>/dev/null \
    || die "The temporary door closed by itself. Is port ${TEST_PORT} already in use?
     Try another port:  TEST_PORT=18081 ./10-test-traffic.sh"
  [ "$tries" -lt 30 ] || die "The front door did not open in 30 seconds. Is Istio running? (./04-install-istio.sh)"
  sleep 1
done

say "Sending ${count} shoppers through the front door"
last_reply=""
i=0
while [ "$i" -lt "$count" ]; do
  reply="$(curl -s --max-time 5 "$url" || true)"
  version="$(printf '%s\n' "$reply" | sed -n 's/.*version=v\([0-9][0-9]*\).*/\1/p')"
  if [ -n "$version" ]; then
    echo "$version" >> "$answers"
    last_reply="$reply"
  else
    echo "none" >> "$answers"
  fi
  i=$(( i + 1 ))
done

say "Who served them?"
sort "$answers" | uniq -c | while read -r n version; do
  share=$(( n * 100 / count ))
  if [ "$version" = "none" ]; then
    printf '    No answer : %4s  (%3s%%)\n' "$n" "$share"
  else
    printf '    Java %-4s : %4s  (%3s%%)  %s\n' "$version" "$n" "$share" "$(bar "$share")"
  fi
done

if [ -n "$last_reply" ]; then
  say "One full answer, so you can see what the app says"
  info "$last_reply"
else
  warn "Nobody answered. Check the pods (./19-show-placement.sh) and the routing (./09-apply-routing.sh)."
fi

show_traffic
