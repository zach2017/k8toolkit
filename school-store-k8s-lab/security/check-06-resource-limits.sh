#!/usr/bin/env bash
# =============================================================================
# CHECK 06 - Can the app eat all the memory on its node?
#
# ONE TASK: check that the Messy Store sets requests and a memory limit.
#
#   requests = what the pod is promised
#   limits   = the most it may ever use
#
# Store:   one shopper filling ten carts and blocking every aisle. Limits are
#          the "one cart per shopper" rule.
# Fix:     ./fix-06-resource-limits.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 06 "Does the app have a fair share and a ceiling (requests and limits)?"

r='{.spec.template.spec.containers[0].resources'
cpu_request="$(messy_field "${r}.requests.cpu}")"
memory_request="$(messy_field "${r}.requests.memory}")"
memory_limit="$(messy_field "${r}.limits.memory}")"

if [ -n "$cpu_request" ] && [ -n "$memory_request" ]; then
  good "requests are set (cpu ${cpu_request}, memory ${memory_request})"
else
  bad "requests are missing: the scheduler has to guess how much room the pod needs"
fi

if [ -n "$memory_limit" ]; then
  good "memory limit is set (${memory_limit})"
else
  bad "no memory limit: a bug or an attack could use up the whole node"
fi

check_end "Without limits, one misbehaving app can starve every neighbor on its node. That is an outage, and it can be caused on purpose." \
          "fix-06-resource-limits.sh"
