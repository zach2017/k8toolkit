#!/usr/bin/env bash
# =============================================================================
# CHECK TEMPLATE - copy this file to write your own check.
#
# HOW TO MAKE A NEW CHECK (about five minutes):
#   1. Copy this file:   cp check-template.sh check-12-my-idea.sh
#      Files named check-NN-*.sh are picked up by 50-check-all.sh automatically.
#      (This template is skipped because its name has no number.)
#   2. Change the number and the yes/no question in check_start.
#      Write the question so that "yes" is the SAFE answer.
#   3. Read ONE fact from the cluster with kubectl (jsonpath is your friend).
#   4. Call good "..." when the fact is safe, bad "..." when it is not.
#   5. End with check_end "why it matters" "the fix script".
#
# This example asks: "does the app have a readiness probe?"
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 12 "Does the app tell Kubernetes when it is ready (readiness probe)?"

probe="$(messy_field '{.spec.template.spec.containers[0].readinessProbe}')"

if [ -n "$probe" ]; then
  good "a readiness probe is set"
else
  bad "no readiness probe: shoppers may be sent to a pod that is still starting"
fi

check_end "Without a readiness probe, Kubernetes cannot tell a starting pod from a ready one." \
          "(write a fix-12 script that patches in a readinessProbe)"
