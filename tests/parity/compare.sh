#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# compare.sh - run the Bash and the PowerShell version of a task script with
# the same arguments and compare exit code, stdout and stderr.
#
# Usage: compare.sh SCRIPT-NAME [ARGS...]
# Prints "PARITY OK ..." or "PARITY DIFF ..." (exit 1) with a short diff.
# Needs: bash, pwsh. Uses TK_NOW_* so both runs see the same clock.
# ---------------------------------------------------------------------------
export POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off DOTNET_CLI_TELEMETRY_OPTOUT=1
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
name="$1"; shift
dir="$(awk -F '\t' -v n="$name" '$1 == n { print $2; exit }' "$ROOT/lib/common/script-map.tsv")"
[ -n "$dir" ] || { echo "Unknown script: $name" >&2; exit 2; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export TK_NOW_EPOCH="${TK_NOW_EPOCH:-1798500000}" TK_NOW_ISO="${TK_NOW_ISO:-2026-12-28T18:00:00Z}" NO_COLOR=1
bash "$ROOT/$dir/$name.sh" "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null; brc=$?
pwsh -NoLogo -NoProfile -File "$ROOT/$dir/$name.ps1" "$@" > "$tmp/p.out" 2> "$tmp/p.err" < /dev/null; prc=$?
# Names of temp files, time stamps and the time Helm prints may differ between two runs.
norm() { sed -E -e 's#/tmp/tk\.[A-Za-z0-9]+/#TMP/#g' -e 's#[A-Za-z]:\\[^ ]*tk\.[a-f0-9]+\\#TMP/#g' -e 's#[0-9]{8}T[0-9]{6}Z#STAMP#g' -e 's#^LAST DEPLOYED: .*#LAST DEPLOYED: TIME#' "$1"; }
if [ "$brc" = "$prc" ] && [ "$(norm "$tmp/b.out")" = "$(norm "$tmp/p.out")" ] && [ "$(norm "$tmp/b.err")" = "$(norm "$tmp/p.err")" ]; then
  echo "PARITY OK   rc=$brc  $name $*"
  exit 0
fi
echo "PARITY DIFF bash=$brc pwsh=$prc  $name $*"
diff <(norm "$tmp/b.out") <(norm "$tmp/p.out") | head -${TK_DIFF_LINES:-8} | sed 's/^/  out: /'
diff <(norm "$tmp/b.err") <(norm "$tmp/p.err") | head -${TK_DIFF_LINES:-8} | sed 's/^/  err: /'
exit 1
