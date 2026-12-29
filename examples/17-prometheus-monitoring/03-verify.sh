#!/usr/bin/env bash
# Example 17-prometheus-monitoring - step 3 of 5: verify.
# The steps are listed in 03-verify.steps; this file only starts them.
# Help: ./03-verify.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/03-verify.steps" "$@"
