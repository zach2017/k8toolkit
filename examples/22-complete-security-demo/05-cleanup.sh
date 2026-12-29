#!/usr/bin/env bash
# Example 22-complete-security-demo - step 5 of 5: clean up.
# The steps are listed in 05-cleanup.steps; this file only starts them.
# Help: ./05-cleanup.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/05-cleanup.steps" "$@"
