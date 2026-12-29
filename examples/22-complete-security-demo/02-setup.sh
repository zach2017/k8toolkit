#!/usr/bin/env bash
# Example 22-complete-security-demo - step 2 of 5: set up.
# The steps are listed in 02-setup.steps; this file only starts them.
# Help: ./02-setup.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/02-setup.steps" "$@"
