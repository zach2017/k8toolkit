#!/usr/bin/env bash
# Example 17-prometheus-monitoring - step 4 of 5: test.
# The steps are listed in 04-test.steps; this file only starts them.
# Help: ./04-test.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/04-test.steps" "$@"
