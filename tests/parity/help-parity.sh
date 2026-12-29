#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# help-parity.sh - the Bash and the PowerShell version of every script must
# print exactly the same help text.
#
# Usage: help-parity.sh [CATEGORY]      e.g. help-parity.sh 07-pods
# Output: one line per difference, then a summary line. Exit code 0 = same.
# Needs: bash and pwsh (PowerShell 7). No cluster, no credentials.
# ---------------------------------------------------------------------------
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FILTER="${1:-}"
command -v pwsh > /dev/null 2>&1 || { echo "pwsh (PowerShell 7) is not installed"; exit 3; }
export NO_COLOR=1 TK_NON_INTERACTIVE=1 POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off DOTNET_CLI_TELEMETRY_OPTOUT=1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
n=0; diffs=0
while IFS="$(printf '\t')" read -r name dir _; do
  [ -n "$name" ] || continue
  cat="${dir#scripts/}"
  if [ -n "$FILTER" ]; then case "$cat" in "$FILTER"*) : ;; *) continue ;; esac; fi
  n=$((n + 1))
  bash "$ROOT/$dir/$name.sh" --help > "$tmp/b" 2>&1 < /dev/null; brc=$?
  pwsh -NoLogo -NoProfile -NonInteractive -File "$ROOT/$dir/$name.ps1" --help > "$tmp/p" 2>&1 < /dev/null; prc=$?
  if [ "$brc" -ne 0 ] || [ "$prc" -ne 0 ]; then diffs=$((diffs + 1)); echo "HELP FAILS  $name (bash exit $brc, PowerShell exit $prc)"
  elif ! cmp -s "$tmp/b" "$tmp/p"; then diffs=$((diffs + 1)); echo "DIFFERENT   $name"; fi
done < "$ROOT/lib/common/script-map.tsv"
echo "${n} scripts compared, ${diffs} with different help"
[ "$diffs" -eq 0 ]
