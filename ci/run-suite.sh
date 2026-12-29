#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run-suite.sh - start one test suite in a CI pipeline and translate its exit
# code for the pipeline:
#
#   0    all tests passed                         -> the step succeeds
#   19   nothing failed, but some tests could not -> the step succeeds WITH A
#        run on this agent (NOT RUN)                 WARNING that is shown in
#                                                    the pipeline
#   else at least one test failed                 -> the step fails
#
# A test that could not run is never reported as passed: the warning and the
# test report (generate-test-report) name it.
#
# Usage: ci/run-suite.sh scripts/42-testing/run-unit-tests.sh [ARGUMENTS]
# ---------------------------------------------------------------------------
set -u
[ $# -ge 1 ] || { echo "Usage: ci/run-suite.sh SUITE-SCRIPT [ARGUMENTS]" >&2; exit 2; }
suite="$1"
shift
rc=0
bash "$suite" "$@" || rc=$?
if [ "$rc" -eq 19 ]; then
  message="$(basename "$suite" .sh): some tests could not run on this agent (NOT RUN). They are listed in the test report."
  if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::warning::${message}"; fi
  if [ -n "${TF_BUILD:-}" ]; then echo "##vso[task.logissue type=warning]${message}"; echo "##vso[task.complete result=SucceededWithIssues;]"; fi
  echo "WARNING: ${message}" >&2
  exit 0
fi
exit "$rc"
