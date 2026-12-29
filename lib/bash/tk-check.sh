#!/usr/bin/env bash
# =============================================================================
# tk-check.sh - the check / diagnose / report framework.
#
# A report is a list of checks. Each check runs a read-only probe and compares
# the result with a rule. Results are PASS, FAIL, WARN, SKIP, INFO or UNKNOWN
# (UNKNOWN = "could not look", for example no permission; never counted as a
# failure of the component itself). Diagnostics never change resources.
# =============================================================================
# shellcheck disable=SC2034

TK_R_TITLE=""; TK_R_BUF=""; TK_R_FIELDS=""; TK_R_METRICS=""
TK_R_PASS=0; TK_R_FAIL=0; TK_R_WARN=0; TK_R_SKIP=0; TK_R_INFO=0; TK_R_UNKNOWN=0
TK_R_CODE=0
TK_R_CHANGES="No resources were changed."

tk__r_text() { # true when results are printed as they happen
  case "${OPT_OUTPUT:-text}" in text|table|'') return 0 ;; esac
  return 1
}
tk__r_out() { if tk__r_text; then printf '%s\n' "$*"; fi; }
tk__r_flat() { printf '%s' "$1" | tr '\t\r\n' '   '; }
tk__r_add() { # STATUS TITLE EVIDENCE MESSAGE HINTS
  [ -n "$TK_R_BUF" ] || return 0          # used outside a report: nothing to record
  printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$(tk__r_flat "$2")" "$(tk__r_flat "$3")" "$(tk__r_flat "$4")" "$(tk__r_flat "$5")" >> "$TK_R_BUF"
}

# tk_report TITLE  : start a report that needs the cluster (stops with exit 4
#                    when the API server cannot be reached).
# tk_lreport TITLE : start a report about the local machine only.
tk_report() {
  tk__report_begin "$1"
  tk_field "Context" "$(tk_context_name)"
  tk__kube_exec 0 0 0 version -o json >/dev/null
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "$TK_CLASS"
    tk_die "$TK_CLASS" "Cannot reach the cluster, so nothing could be checked. This says nothing about the health of the workloads."
  fi
}
tk_lreport() { tk__report_begin "$1"; }
tk__report_begin() {
  TK_R_TITLE="$1"
  tk_tmpfile report; TK_R_BUF="$TK_TMPFILE"
  tk_tmpfile fields; TK_R_FIELDS="$TK_TMPFILE"
  tk_tmpfile metrics; TK_R_METRICS="$TK_TMPFILE"
  tk__r_out "============================================================"
  tk__r_out "$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  tk__r_out "============================================================"
  tk__r_out ""
}
# tk_field LABEL VALUE : a header line such as "Deployment    java-api-server".
tk_field() {
  printf '%s\t%s\n' "$1" "$(tk__r_flat "$2")" >> "$TK_R_FIELDS"
  if tk__r_text; then printf '%-13s %s\n' "$1" "$2"; fi
}
tk_section() { tk__r_out ""; tk__r_out "--- $* ---"; }

tk__r_block() { # LABEL TEXT : indented evidence block
  local label="$1" text="$2" line n=0
  [ -z "$text" ] && return 0
  tk__r_out ""
  tk__r_out "$label"
  while IFS= read -r line; do
    n=$((n + 1))
    if [ "$n" -gt "${TK_EVIDENCE_LINES:-8}" ]; then tk__r_out "  ..."; break; fi
    tk__r_out "  ${line}"
  done <<TK_BLOCK
${text}
TK_BLOCK
}
tk__r_hints() {
  local h
  [ -z "$1" ] && return 0
  tk__r_out ""
  tk__r_out "Suggested verification"
  for h in $1; do tk__r_out "  ${h}"; done
}

tk_pass()  { TK_R_PASS=$((TK_R_PASS + 1)); tk__r_out "[PASS] $1"; tk__r_add PASS "$1" "${2:-}" "" ""; }
tk_infoline() { TK_R_INFO=$((TK_R_INFO + 1)); tk__r_out "[INFO] $1${2:+: $2}"; tk__r_add INFO "$1" "${2:-}" "" ""; }
tk_skip()  { TK_R_SKIP=$((TK_R_SKIP + 1)); tk__r_out "[SKIP] $1${2:+ - $2}"; tk__r_add SKIP "$1" "" "${2:-}" ""; }
tk_unknown() { TK_R_UNKNOWN=$((TK_R_UNKNOWN + 1)); tk__r_out "[UNKNOWN] $1${2:+ - $2}"; tk__r_add UNKNOWN "$1" "" "${2:-}" ""; }
# tk_failed TITLE CODE MESSAGE HINTS [EVIDENCE]
tk_failed() {
  TK_R_FAIL=$((TK_R_FAIL + 1))
  [ "$TK_R_CODE" -eq 0 ] && TK_R_CODE="${2:-$E_HEALTH}"
  tk__r_out ""
  tk__r_out "[FAIL] $1"
  tk__r_block "Observed evidence" "${5:-}"
  tk__r_block "What this means" "${3:-}"
  tk__r_hints "${4:-}"
  tk__r_out ""
  tk__r_add FAIL "$1" "${5:-}" "${3:-}" "${4:-}"
}
tk_warned() {
  TK_R_WARN=$((TK_R_WARN + 1))
  tk__r_out ""
  tk__r_out "[WARN] $1"
  tk__r_block "Observed evidence" "${5:-}"
  tk__r_block "What this means" "${3:-}"
  tk__r_hints "${4:-}"
  tk__r_out ""
  tk__r_add WARN "$1" "${5:-}" "${3:-}" "${4:-}"
}

# tk__rule RULE EXPECT OUTPUT RC : return 0 when the rule holds.
tk__rule() {
  local rule="$1" expect="$2" out="$3" rc="$4" n
  out="$(tk_trim "$out")"
  case "$rule" in
    ok) [ "$rc" -eq 0 ] ;;
    fail) [ "$rc" -ne 0 ] ;;
    nonempty) [ "$rc" -eq 0 ] && [ -n "$out" ] ;;
    empty) [ "$rc" -eq 0 ] && [ -z "$out" ] ;;
    eq) [ "$rc" -eq 0 ] && [ "$out" = "$expect" ] ;;
    ne) [ "$rc" -eq 0 ] && [ "$out" != "$expect" ] ;;
    match) [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -E -q -- "$expect" ;;
    nomatch) [ "$rc" -eq 0 ] && ! printf '%s\n' "$out" | grep -E -q -- "$expect" ;;
    ge|le|gt|lt)
      [ "$rc" -eq 0 ] || return 1
      case "$out" in ''|*[!0-9]*) return 1 ;; esac
      case "$rule" in
        ge) [ "$out" -ge "$expect" ] ;; le) [ "$out" -le "$expect" ] ;;
        gt) [ "$out" -gt "$expect" ] ;; lt) [ "$out" -lt "$expect" ] ;;
      esac ;;
    lines-ge|lines-le|lines-eq)
      [ "$rc" -eq 0 ] || return 1
      n=0; [ -n "$out" ] && n="$(printf '%s\n' "$out" | grep -c .)"
      case "$rule" in
        lines-ge) [ "$n" -ge "$expect" ] ;; lines-le) [ "$n" -le "$expect" ] ;; lines-eq) [ "$n" -eq "$expect" ] ;;
      esac ;;
    *) tk_die "$E_GENERAL" "Library error: unknown check rule '${rule}'." ;;
  esac
}
# tk__check SEVERITY TITLE RULE EXPECT CODE MESSAGE HINTS PROBE...
tk__check() {
  local sev="$1" title="$2" rule="$3" expect="$4" code="$5" msg="$6" hints="$7" out f evidence
  shift 7
  tk_tmpfile probe; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  out="$(cat "$f")"
  # "Could not look" is different from "looked and it is broken".
  if [ "$TK_RC" -ne 0 ] && [ "$rule" != fail ]; then
    case "$TK_CLASS" in
      "$E_PERM") tk_unknown "$title" "not permitted to read this (run check-user-permission)"; return 0 ;;
      "$E_AUTH") tk_unknown "$title" "sign-in required"; return 0 ;;
      "$E_CLUSTER") tk_unknown "$title" "the cluster did not answer"; return 0 ;;
      "$E_DEP") tk_skip "$title" "required tool is not installed: $1 ${2:-}"; return 0 ;;
    esac
  fi
  if tk__rule "$rule" "$expect" "$out" "$TK_RC"; then
    tk_pass "$title" "$out"
    return 0
  fi
  evidence="$out"
  [ -z "$evidence" ] && evidence="$TK_ERR"
  [ -z "$evidence" ] && evidence="(no output; exit code ${TK_RC})"
  if [ "$sev" = warn ]; then tk_warned "$title" "$code" "$msg" "$hints" "$evidence"
  else tk_failed "$title" "$code" "$msg" "$hints" "$evidence"; fi
  return 0
}
tk_check()  { tk__check fail "$@"; }
tk_wcheck() { tk__check warn "$@"; }
# tk_show LABEL PROBE... : report a value without judging it.
tk_show() {
  local label="$1" f out
  shift
  tk_tmpfile probe; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  out="$(tk_trim "$(cat "$f")")"
  if [ "$TK_RC" -ne 0 ]; then
    case "$TK_CLASS" in
      "$E_PERM") tk_unknown "$label" "not permitted to read this" ;;
      "$E_DEP") tk_skip "$label" "required tool is not installed" ;;
      *) tk_unknown "$label" "unavailable" ;;
    esac
    return 0
  fi
  [ -z "$out" ] && out="(none)"
  case "$out" in
    *"$TK_NL"*) TK_R_INFO=$((TK_R_INFO + 1)); tk__r_out "[INFO] ${label}"; tk__r_block "" "$out"; tk__r_add INFO "$label" "$out" "" "" ;;
    *) tk_infoline "$label" "$out" ;;
  esac
}
# tk_stat LABEL KEY PROBE... : report a number (or short value) and record it
# under "metrics" in the JSON output.
tk_stat() {
  local label="$1" key="$2" f out
  shift 2
  tk_tmpfile probe; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  out="$(tk_trim "$(cat "$f")")"
  if [ "$TK_RC" -ne 0 ]; then
    case "$TK_CLASS" in
      "$E_PERM") tk_unknown "$label" "not permitted to read this" ;;
      "$E_NOTFOUND") tk_unknown "$label" "not available in this cluster" ;;
      *) tk_unknown "$label" "unavailable" ;;
    esac
    printf '%s\t\n' "$key" >> "$TK_R_METRICS"
    return 0
  fi
  printf '%s\t%s\n' "$key" "$out" >> "$TK_R_METRICS"
  tk_infoline "$label" "$out"
}
# tk_evidence LABEL PROBE... : print the probe output as an evidence block.
tk_evidence() {
  local label="$1" f out
  shift
  tk_tmpfile probe; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  out="$(cat "$f")"
  [ "$TK_RC" -ne 0 ] && [ -z "$out" ] && out="(unavailable: ${TK_ERR:-exit ${TK_RC}})"
  [ -z "$out" ] && out="(nothing found)"
  TK_EVIDENCE_LINES="${TK_EVIDENCE_MAX:-25}" tk__r_block "$label" "$out"
  tk__r_add INFO "$label" "$out" "" ""
}

# --- Error catalog -------------------------------------------------------------
# lib/common/error-catalog.tsv columns:
#   id, pattern (extended regex, case-insensitive), title, explanation,
#   causes (; separated), verify (; separated), actions (; separated),
#   related scripts (space separated), documentation links (space separated)
tk_catalog_file() { printf '%s/error-catalog.tsv' "$TK_COMMON_DIR"; }
tk__catalog_print() { # ID TITLE EXPLANATION CAUSES VERIFY ACTIONS RELATED LINKS EVIDENCE
  local IFS=';' item
  tk__r_out ""
  tk__r_out "[FOUND] $2  ($1)"
  [ -n "$9" ] && tk__r_block "Observed evidence (confirmed)" "$9"
  tk__r_out ""; tk__r_out "Plain-language explanation"; tk__r_out "  $3"
  tk__r_out ""; tk__r_out "Likely causes (possibilities, not confirmed)"
  for item in $4; do tk__r_out "  - $(tk_trim "$item")"; done
  tk__r_out ""; tk__r_out "Verification commands"
  for item in $5; do tk__r_out "  $(tk_trim "$item")"; done
  tk__r_out ""; tk__r_out "Recommended corrective actions (not applied automatically)"
  for item in $6; do tk__r_out "  - $(tk_trim "$item")"; done
  unset IFS
  tk__r_out ""; tk__r_out "Related scripts"; tk__r_out "  $7"
  tk__r_out ""; tk__r_out "Documentation"
  for item in $8; do tk__r_out "  ${item}"; done
}
# tk_catalog_scan_text TEXT : explain every known problem found in TEXT.
# Sets TK_CATALOG_HITS to the number of distinct problems found.
tk_catalog_scan_text() {
  local text="$1" id pat title expl causes verify actions related links ev
  TK_CATALOG_HITS=0
  [ -z "$text" ] && return 0
  while IFS="$TK_TAB" read -r id pat title expl causes verify actions related links; do
    case "$id" in ''|'#'*|id) continue ;; esac
    links="${links%$'\r'}"
    ev="$(printf '%s\n' "$text" | grep -E -i -m 3 -- "$pat" 2>/dev/null)"
    [ -z "$ev" ] && continue
    TK_CATALOG_HITS=$((TK_CATALOG_HITS + 1))
    TK_R_WARN=$((TK_R_WARN + 1))
    tk__catalog_print "$id" "$title" "$expl" "$causes" "$verify" "$actions" "$related" "$links" "$ev"
    [ -n "$TK_R_BUF" ] && tk__r_add WARN "$title" "$ev" "$expl" "$related"
  done < "$(tk_catalog_file)"
  return 0
}
# tk_catalog PROBE... : run a probe and explain known problems in its output.
tk_catalog() {
  local f
  tk_tmpfile probe; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  tk_catalog_scan_text "$(cat "$f")${TK_NL}${TK_ERR}"
}
# tk_catalog_list : every catalog entry as "id<TAB>title<TAB>related scripts".
tk_catalog_list() {
  awk -F '\t' '$1 != "" && $1 !~ /^#/ { print $1 "\t" $3 "\t" $8 }' "$(tk_catalog_file)"
}
# tk_explain_error ID : print one catalog entry.
tk_explain_error() {
  local id pat title expl causes verify actions related links
  while IFS="$TK_TAB" read -r id pat title expl causes verify actions related links; do
    if [ "$id" = "$1" ]; then
      tk__catalog_print "$id" "$title" "$expl" "$causes" "$verify" "$actions" "$related" "${links%$'\r'}" ""
      return 0
    fi
  done < "$(tk_catalog_file)"
  tk_die "$E_NOTFOUND" "No catalog entry named '$1'. Run summarize-errors --list to see all entries."
}

# --- Finishing a report --------------------------------------------------------
tk__r_status() {
  if [ "$TK_R_FAIL" -gt 0 ]; then echo FAIL
  elif [ "$TK_R_WARN" -gt 0 ]; then echo WARNING
  else echo PASS; fi
}
tk__r_json_list() { # STATUS -> JSON array of "title: message"
  awk -F '\t' -v want="$1" '$1 == want { print $2 ($4 != "" ? ": " $4 : "") }' "$TK_R_BUF" | tk__json_array
}
tk__json_array() {
  local line first=1
  printf '['
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    [ "$first" = 1 ] || printf ', '
    first=0
    tk_json_string "$line"
  done
  printf ']'
}
tk__r_json() {
  local status title evidence message hints first=1 k v
  printf '{\n  "script": %s,\n  "version": %s,\n  "timestamp": %s,\n  "context": %s,\n  "namespace": %s,\n' \
    "$(tk_json_string "${TK_NAME:-}")" "$(tk_json_string "$TK_VERSION")" "$(tk_json_string "$(tk_now_iso)")" \
    "$(tk_json_string "$(tk_context_name)")" "$(tk_json_string "$(tk_ns_label)")"
  printf '  "title": %s,\n  "status": "%s",\n' "$(tk_json_string "$TK_R_TITLE")" "$(tk__r_status)"
  printf '  "summary": {"pass": %s, "fail": %s, "warn": %s, "skip": %s, "unknown": %s, "info": %s},\n' \
    "$TK_R_PASS" "$TK_R_FAIL" "$TK_R_WARN" "$TK_R_SKIP" "$TK_R_UNKNOWN" "$TK_R_INFO"
  printf '  "fields": {'
  while IFS="$TK_TAB" read -r k v; do
    [ -z "$k" ] && continue
    [ "$first" = 1 ] || printf ', '
    first=0
    printf '%s: %s' "$(tk_json_string "$k")" "$(tk_json_string "$v")"
  done < "$TK_R_FIELDS"
  printf '},\n  "metrics": {'
  first=1
  while IFS="$TK_TAB" read -r k v; do
    [ -z "$k" ] && continue
    [ "$first" = 1 ] || printf ', '
    first=0
    case "$v" in
      '') printf '%s: null' "$(tk_json_string "$k")" ;;
      *[!0-9]*) printf '%s: %s' "$(tk_json_string "$k")" "$(tk_json_string "$v")" ;;
      *) printf '%s: %s' "$(tk_json_string "$k")" "$((10#$v))" ;;
    esac
  done < "$TK_R_METRICS"
  printf '},\n  "checks": ['
  first=1
  # Tab is "white space" for read, which would swallow empty fields; the unit
  # separator character is not, so empty evidence or message stay in place.
  while IFS="$(printf '\037')" read -r status title evidence message hints; do
    [ -z "$status" ] && continue
    [ "$first" = 1 ] || printf ','
    first=0
    printf '\n    {"name": %s, "status": "%s", "evidence": %s, "message": %s, "suggestions": %s}' \
      "$(tk_json_string "$title")" "$status" "$(tk_json_string "$evidence")" "$(tk_json_string "$message")" \
      "$(printf '%s\n' "$hints" | tr ' ' '\n' | tk__json_array)"
  done < <(tr '\t' '\037' < "$TK_R_BUF")
  [ "$first" = 1 ] || printf '\n  '
  printf '],\n  "warnings": %s,\n  "errors": %s,\n  "recommendations": %s,\n  "resourcesChanged": false\n}\n' \
    "$(tk__r_json_list WARN)" "$(tk__r_json_list FAIL)" \
    "$(awk -F '\t' '$5 != "" { n = split($5, a, " "); for (i = 1; i <= n; i++) if (!(a[i] in seen)) { seen[a[i]] = 1; print a[i] } }' "$TK_R_BUF" | tk__json_array)"
}
# tk_endreport : print the summary (or the machine-readable document) and
# return the exit code: first failing check's code, 20 for promoted warnings.
tk_endreport() {
  local rc=0
  if tk__r_text; then
    printf '\n%s\n' "------------------------------------------------------------"
    printf 'Result: %s   (pass %s, fail %s, warn %s, skip %s, unknown %s)\n' \
      "$(tk__r_status)" "$TK_R_PASS" "$TK_R_FAIL" "$TK_R_WARN" "$TK_R_SKIP" "$TK_R_UNKNOWN"
    [ "$TK_R_UNKNOWN" -gt 0 ] && printf 'UNKNOWN means the check could not look (permissions or managed component); it is not a failure.\n'
    printf '%s\n' "$TK_R_CHANGES"
    printf '%s\n' "============================================================"
  else
    case "${OPT_OUTPUT}" in
      json) tk__r_json ;;
      yaml) tk__r_json | tk__json_to_yaml ;;
      *) awk -F '\t' 'BEGIN { OFS = "\t" } { print $1, $2, $3, $4, $5 }' "$TK_R_BUF" | tk_format "STATUS,CHECK,EVIDENCE,MESSAGE,SUGGESTIONS" ;;
    esac
  fi
  if [ "$TK_R_FAIL" -gt 0 ]; then rc="$TK_R_CODE"
  elif [ "$TK_R_WARN" -gt 0 ] && [ "${OPT_FAIL_ON_WARNING:-}" = true ]; then rc="$E_WARNING"; fi
  return "$rc"
}
# JSON is valid YAML, so the yaml format simply relabels the JSON document.
tk__json_to_yaml() { printf '%s\n' "# YAML 1.2 (JSON-compatible flow style)"; cat; }
