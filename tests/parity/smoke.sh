#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# smoke.sh - run every task script (or one category) in Bash and PowerShell
# with its first help example and compare the exit codes and the output.
#
#   read-only / local scripts : run with the first example
#   change / destructive      : run only when the example can add --dry-run
#   every script              : --help must be byte-identical on both sides
#
# Usage: smoke.sh [CATEGORY-PREFIX] [--bash-only]     e.g. smoke.sh 07-pods
# Output: one line per script, then totals. Results: tests/results/parity-*.tsv
# Needs: jq, bash, pwsh (unless --bash-only), a test cluster in KUBECONFIG.
# ---------------------------------------------------------------------------
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FILTER="${1:-}"; BASH_ONLY=0
[ "${2:-}" = "--bash-only" ] && BASH_ONLY=1
[ "$FILTER" = "--bash-only" ] && { BASH_ONLY=1; FILTER=""; }
export TK_NOW_EPOCH="${TK_NOW_EPOCH:-1798500000}" TK_NOW_ISO="${TK_NOW_ISO:-2026-12-28T18:00:00Z}" NO_COLOR=1 TK_NON_INTERACTIVE=1
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
# Results go to tests/results; TK_SMOKE_RESULTS_DIR sends them elsewhere (for a
# quick --bash-only look that must not replace recorded two-shell results).
RESULTS_DIR="${TK_SMOKE_RESULTS_DIR:-$ROOT/tests/results}"
mkdir -p "$RESULTS_DIR"
out="$RESULTS_DIR/parity-${FILTER:-all}.tsv"
: > "$out"
norm() { sed -E -e 's#/tmp/tk\.[A-Za-z0-9]+/[A-Za-z0-9.]+#TMPFILE#g' -e 's#[0-9]{8}[Tt][0-9]{6}[Zz]#STAMP#g' -e 's#[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z#TIME#g' -e 's#(bash|PowerShell) [0-9][^ ,"]*#SHELL#g' -e 's#(^|[ (\t])[0-9]+(s|m|h|d)( ago)?\b#\1AGE#g' -e 's#^LAST DEPLOYED: .*#LAST DEPLOYED: TIME#' "$1"; }
# Examples run in a scratch folder, so files they write (backups, exports,
# certificates) never land in the project, and each shell starts clean.
workdir() {
  local d="$tmp/work-$1" link
  mkdir -p "$d"
  find "$d" -mindepth 1 -maxdepth 1 ! -type l -exec rm -r {} +
  for link in helm config manifests examples applications docker registry; do [ -e "$d/$link" ] || ln -s "$ROOT/$link" "$d/$link"; done
  mkdir -p "$d/reports" "$d/output" "$d/backups" "$d/certificates"
  cd "$d" || exit 1
}
# A closed door for everything else: a script that still tries to reach an
# outside host is sent to a local port where nobody listens, so it fails at
# once and no request leaves this computer. Local addresses are not affected.
export HTTPS_PROXY=http://127.0.0.1:9 HTTP_PROXY=http://127.0.0.1:9 https_proxy=http://127.0.0.1:9 http_proxy=http://127.0.0.1:9
export NO_PROXY="${NO_PROXY:-127.0.0.1,localhost}" no_proxy="${no_proxy:-127.0.0.1,localhost}"
# PowerShell must not call home during tests.
export POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off DOTNET_CLI_TELEMETRY_OPTOUT=1
# remote_scripts : names of the scripts that need a chart repository, a
# registry or a download site. The toolkit's own charts (postgresql, keycloak)
# are folders in helm/ and need none.
remote_scripts() {
  local f list="" more name prev=""
  for f in "$ROOT"/scripts/*/*.sh; do
    if grep -q -E 'tk_helm_repo_add|helm search repo|helm repo update|tk_maven ' "$f" ||
       grep -E -o 'tk_helm_component [a-z0-9_]+|^ +a=\([a-z0-9_]+\)$' "$f" | sed -E 's/.*[ (]([a-z0-9_]+)\)?$/\1/' | grep -q -v -x -E 'postgresql|keycloak'; then
      name="$(basename "$f" .sh)"; list="$list $name"
    fi
  done
  # Scripts that call one of them (repeat until the list stops growing).
  while [ "$list" != "$prev" ]; do
    prev="$list"
    for f in "$ROOT"/scripts/*/*.sh; do
      name="$(basename "$f" .sh)"
      case " $list " in *" $name "*) continue ;; esac
      more="$(grep -E -o '(tk_call|tk_trycall) [a-z0-9-]+|tk_step [a-z0-9-]+ "[^"]*" [a-z0-9-]+|tk_suite_test "[^"]*" [a-z0-9-]+' "$f" | awk '{print $NF}' | sort -u)"
      for c in $more; do case " $list " in *" $c "*) list="$list $name"; break ;; esac; done
    done
  done
  printf '%s' "$list"
}
REMOTE_SCRIPTS="$(remote_scripts)"
ok=0; rcdiff=0; outdiff=0; skipped=0; helpdiff=0; tplerr=0; toolerr=0; n=0
# Messages that point at a defect in a script, not at the state of the cluster.
TOOLERR="unknown flag|unknown shorthand flag|unknown command \"|flag needs an argument|there is no need to specify a resource type|arguments in resource/name form|error: you must specify|error: required flag|requires (exactly|at least|at most) [0-9]+ arg|accepts (at most |between )?[0-9]+ arg|jq: error|syntax error|unbound variable|line [0-9]+: [^ ]+: command not found|bad substitution|is not recognized as (a |the )|Cannot bind argument|null-valued expression|Cannot index into a null|ParserError|ParentContainsErrorRecordException|MethodInvocationException|PropertyNotFoundException|CommandNotFoundException|Exception calling|Unexpected token|awk: (cmd|line|syntax)|sed: -e expression|invalid option -- "
while IFS="$(printf '\t')" read -r name cat op ex; do
  [ -n "$FILTER" ] && case "$cat" in "$FILTER"*) ;; *) continue ;; esac
  n=$((n + 1))
  sh="$ROOT/scripts/$cat/$name.sh"; ps="$ROOT/scripts/$cat/$name.ps1"
  # --- help parity
  bash "$sh" --help > "$tmp/bh" 2>&1 < /dev/null; hrc=$?
  hstat=ok
  if [ "$BASH_ONLY" = 0 ]; then
    pwsh -NoLogo -NoProfile -File "$ps" --help > "$tmp/ph" 2>&1 < /dev/null
    cmp -s "$tmp/bh" "$tmp/ph" || { hstat=HELPDIFF; helpdiff=$((helpdiff + 1)); }
  fi
  [ "$hrc" -ne 0 ] && hstat=HELPFAIL
  # --- run
  args="${ex#./"$name".sh}"
  run=1
  case "$op" in
    change|destructive) case " $args " in *" --dry-run "*) ;; *) run=0 ;; esac ;;
  esac
  case "$name" in watch-*|follow-*|port-forward-*|exec-*|azure-login|*-load-test|run-*-demo|cleanup-*|install-local-tool|switch-*|select-*|initialize-*) run=0 ;; esac
  # Test suites and the generator start hundreds of other scripts; they are
  # exercised on their own (see TEST-RESULTS.md), not once more from here.
  case "$name" in run-*-tests|validate-script-help|validate-script-parity|generate-script-index) run=0 ;; esac
  # Examples that would contact a real registry, chart repository or web site
  # are not executed: tests must not depend on (or touch) the outside world.
  case "$args" in *"http://"*|*"https://"*|*azurecr.io*|*" --remote"*|*" --hub"*|*"oci://"*) run=0 ;; esac
  case "$name" in pull-docker-image|push-docker-image|search-helm-chart|get-helm-chart-versions|download-helm-chart|update-helm-repositories|check-internet-connectivity|check-registry-access) run=0 ;; esac
  # Scripts that fetch a chart from a public repository are only run when the
  # charts are available offline (AIRGAP_CHART_DIR), or on request. The same
  # holds for scripts that start such a script.
  if [ "${TK_SMOKE_REMOTE:-0}" != 1 ] && [ -z "${AIRGAP_CHART_DIR:-}" ]; then
    case " $REMOTE_SCRIPTS " in *" $name "*) run=0 ;; esac
  fi
  # Scripts that wait for a state get a short wait, so a test run stays quick.
  case "$name" in verify-scale-*) args="$args --wait 5" ;; esac
  if [ "$run" = 0 ]; then
    skipped=$((skipped + 1))
    printf '%s\t%s\t%s\t-\t-\tSKIPPED-RUN\t%s\n' "$name" "$cat" "$op" "$hstat" >> "$out"
    continue
  fi
  # shellcheck disable=SC2086
  ( workdir b && eval "timeout 90 bash \"$sh\" $args" ) > "$tmp/bo" 2> "$tmp/be" < /dev/null; brc=$?
  if [ "$BASH_ONLY" = 1 ]; then
    status=BASH-ONLY
    if grep -E -q 'Error executing template|error calling |template: [A-Za-z0-9_.-]+:[0-9]+:|error parsing template' "$tmp/bo" "$tmp/be" 2>/dev/null; then status=TPLERR; tplerr=$((tplerr + 1)); fi
    if grep -E -q "$TOOLERR" "$tmp/bo" "$tmp/be" 2>/dev/null; then
      status=TOOLERR; toolerr=$((toolerr + 1))
      grep -E -h "$TOOLERR" "$tmp/bo" "$tmp/be" | cut -c1-300 | head -2 | sed "s/^/      tool: [$name] /"
    fi
    printf '%s\t%s\t%s\t%s\t-\t%s\t%s\n' "$name" "$cat" "$op" "$brc" "$status" "$hstat" >> "$out"
    continue
  fi
  # Scripts that write a file named after the current second into the shared
  # output folder would collide when both shells run within the same second.
  if grep -q "tk_value 'OUT'" "$sh" && grep -q "tk_value 'STAMP'" "$sh"; then sleep 1; fi
  ( workdir p && eval "timeout 120 pwsh -NoLogo -NoProfile -File \"$ps\" $args" ) > "$tmp/po" 2> "$tmp/pe" < /dev/null; prc=$?
  if [ "$brc" != "$prc" ]; then
    status=RCDIFF; rcdiff=$((rcdiff + 1))
  elif [ "$(norm "$tmp/bo")" = "$(norm "$tmp/po")" ] && [ "$(norm "$tmp/be")" = "$(norm "$tmp/pe")" ]; then
    status=OK; ok=$((ok + 1))
  else
    status=OUTDIFF; outdiff=$((outdiff + 1))
  fi
  # A template error is a defect even when both sides print the same text.
  if grep -E -q 'Error executing template|error calling |template: [A-Za-z0-9_.-]+:[0-9]+:|error parsing template' "$tmp/bo" "$tmp/be" 2>/dev/null; then
    [ "$status" = OK ] && ok=$((ok - 1))
    tplerr=$((tplerr + 1)); status="TPLERR"
    grep -E -h 'Error executing template|error calling |template: [A-Za-z0-9_.-]+:[0-9]+:|error parsing template' "$tmp/bo" "$tmp/be" | cut -c1-300 | head -2 | sed "s/^/      tpl: [$name] /"
  fi
  # So is a message that shows a tool was called the wrong way, or that the
  # shell itself tripped: both shells can agree on a mistake.
  if grep -E -q "$TOOLERR" "$tmp/bo" "$tmp/be" "$tmp/po" "$tmp/pe" 2>/dev/null; then
    [ "$status" = OK ] && ok=$((ok - 1))
    toolerr=$((toolerr + 1)); status="TOOLERR"
    grep -E -h "$TOOLERR" "$tmp/bo" "$tmp/be" "$tmp/po" "$tmp/pe" | cut -c1-300 | head -2 | sed "s/^/      tool: [$name] /"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$cat" "$op" "$brc" "$prc" "$status" "$hstat" >> "$out"
  if [ "$status" != OK ] || [ "$hstat" != ok ]; then
    printf '%-8s %-8s bash=%s pwsh=%s  %s %s\n' "$status" "$hstat" "$brc" "$prc" "$name" "$args"
    if [ "${TK_SMOKE_DIFF:-1}" = 1 ]; then
      diff <(norm "$tmp/bo") <(norm "$tmp/po") | head -4 | sed 's/^/      out: /'
      diff <(norm "$tmp/be") <(norm "$tmp/pe") | head -4 | sed 's/^/      err: /'
    fi
  fi
done < <(jq -r '.scripts[] | [.name, .category, .operation, (if (.operation == "change" or .operation == "destructive") then ((.examples.unix | map(select(test(" --dry-run( |$)"))) | .[0]) // .examples.unix[0] // ("./" + .name + ".sh")) else (.examples.unix[0] // ("./" + .name + ".sh")) end)] | @tsv' "$ROOT/SCRIPT-INDEX.json")
echo "scripts=$n ok=$ok rcdiff=$rcdiff outdiff=$outdiff helpdiff=$helpdiff tplerr=$tplerr toolerr=$toolerr skipped-run=$skipped  -> $out"
[ "$rcdiff" -eq 0 ] && [ "$helpdiff" -eq 0 ] && [ "$tplerr" -eq 0 ] && [ "$toolerr" -eq 0 ]
