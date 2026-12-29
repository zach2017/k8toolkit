#!/usr/bin/env bash
# Example 22-complete-security-demo - step 1 of 5: check what the example needs.
# The steps are listed in 01-check-prerequisites.steps; this file only starts them.
# Help: ./01-check-prerequisites.sh --help
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec bash "$HERE/../_lib/run-example.sh" "$HERE/01-check-prerequisites.steps" "$@"
