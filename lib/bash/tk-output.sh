#!/usr/bin/env bash
# =============================================================================
# tk-output.sh - output formats (table, text, csv, json, yaml, markdown, html).
#
# Data goes to standard output; progress and warnings go to standard error, so
# machine-readable output can be piped safely.
# =============================================================================
# shellcheck disable=SC2034

TK_CTX_CACHE=""
TK_NS_CACHE=""

# tk_format HEADERS : read tab-separated rows on stdin and print them in the
# format selected with --output. HEADERS is a comma list, e.g. "NAME,AGE:age".
tk_format() {
  local fmt="${OPT_OUTPUT:-table}"
  TK_F_HEADERS="$1" TK_F_FORMAT="$fmt" TK_F_SCRIPT="${TK_NAME:-}" TK_F_VERSION="$TK_VERSION" \
    TK_F_TIME="$(tk_now_iso)" TK_F_CONTEXT="$(tk_context_name)" TK_F_NAMESPACE="$(tk_ns_label)" \
    TK_F_NOW="$(tk_now_epoch)" TK_F_TITLE="${TK_PURPOSE:-}" \
    awk -f "${TK_COMMON_DIR}/tk-format.awk"
}

# tk_table HEADERS PROBE... : run a probe that prints TSV and format it.
# PROBE is one of: x CMD ARGS | k KUBECTL-ARGS | kn KUBECTL-ARGS | fn FUNCTION ARGS
tk_table() {
  local headers="$1"; shift
  tk_tmpfile rows; local data="$TK_TMPFILE"
  tk_probe "$@" > "$data"
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "${TK_ERR:-}" ] && printf '%s\n' "$TK_ERR" >&2
    tk_die "${TK_CLASS:-$E_GENERAL}" "Could not collect the data (exit ${TK_RC})."
  fi
  tk_format "$headers" < "$data"
}

# tk_export_table FILE HEADERS PROBE... : like tk_table, but the result is
# written to FILE (the folder is created). Existing files are not overwritten
# unless --force is given.
tk_export_table() {
  local file="$1"; shift
  if [ -e "$file" ] && [ "${OPT_FORCE:-}" != true ]; then
    tk_die "$E_CONFLICT" "The file already exists: ${file} (use --force to overwrite it)."
  fi
  mkdir -p "$(dirname "$file")" 2>/dev/null || tk_die "$E_ARGS" "Cannot create the folder: $(dirname "$file")"
  tk_table "$@" > "$file"
  tk_say "Saved: ${file}"
}

# tk_save_to FILE PROBE... : write the output of a probe to FILE (the folder is
# created; the file is private). Existing files are kept unless --force is given.
tk_save_to() {
  local file="$1" f
  shift
  if [ -e "$file" ] && [ "${OPT_FORCE:-}" != true ]; then
    tk_die "$E_CONFLICT" "The file already exists: ${file} (use --force to overwrite it)."
  fi
  mkdir -p "$(dirname "$file")" 2>/dev/null || tk_die "$E_ARGS" "Cannot create the folder: $(dirname "$file")"
  tk_tmpfile save; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "${TK_ERR:-}" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "${TK_CLASS:-$E_GENERAL}"
    exit "${TK_CLASS:-$E_GENERAL}"
  fi
  ( umask 077; cat "$f" > "$file" ) || tk_die "$E_GENERAL" "Cannot write: ${file}"
  tk_say "Saved: ${file}"
}

# tk_print PROBE... : print the output of a probe; stop the script when it fails.
tk_print() {
  local f
  tk_tmpfile print; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  tk__probe_or_die
  cat "$f"
}
# tk_print_masked PROBE... : like tk_print, but values that look like passwords
# or tokens are replaced with *** unless --show-secrets was given.
tk_print_masked() {
  local f
  tk_tmpfile print; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  tk__probe_or_die
  if [ "${OPT_SHOW_SECRETS:-}" = true ]; then
    tk_warn "--show-secrets: values are printed unmasked. Do not paste this output anywhere."
    cat "$f"
  else
    TK_L_SEARCH="" TK_L_EXCLUDE="" TK_L_LEVEL="" TK_L_MASK=1 TK_L_JSON=0 awk -f "${TK_COMMON_DIR}/tk-logfilter.awk" < "$f"
  fi
}
# tk_print_redacted PROBE... : like tk_print for YAML manifests; the values of
# Secret objects are replaced with *** unless --show-secrets was given.
tk_print_redacted() {
  local f
  tk_tmpfile print; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  tk__probe_or_die
  if [ "${OPT_SHOW_SECRETS:-}" = true ]; then
    tk_warn "--show-secrets: Secret values are printed. Do not paste this output anywhere."
    cat "$f"
  else
    awk -f "${TK_COMMON_DIR}/tk-redact.awk" < "$f"
  fi
}
# tk_write_to FILE PROBE... : write probe output to a (temporary) file, quietly.
tk_write_to() {
  local file="$1"
  shift
  ( umask 077; : > "$file" ) || tk_die "$E_GENERAL" "Cannot write: ${file}"
  tk_probe "$@" > "$file"
  tk__probe_or_die
}
tk__probe_or_die() {
  if [ "${TK_RC:-0}" -ne 0 ]; then
    [ -n "${TK_ERR:-}" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "${TK_CLASS:-$E_GENERAL}"
    exit "${TK_CLASS:-$E_GENERAL}"
  fi
}

# tk_kv_table TITLE : read "key<TAB>value" lines on stdin, print as a 2-column list.
tk_kv_table() { tk_format "ITEM,VALUE"; }

# tk_emit_text : pass stdin through for text output, or wrap it for json/yaml.
tk_emit_text() {
  local fmt="${OPT_OUTPUT:-text}" text
  case "$fmt" in
    json)
      text="$(cat)"
      printf '{\n  "script": %s,\n  "version": %s,\n  "timestamp": %s,\n  "context": %s,\n  "namespace": %s,\n  "status": "OK",\n  "text": %s\n}\n' \
        "$(tk_json_string "${TK_NAME:-}")" "$(tk_json_string "$TK_VERSION")" "$(tk_json_string "$(tk_now_iso)")" \
        "$(tk_json_string "$(tk_context_name)")" "$(tk_json_string "$(tk_ns_label)")" "$(tk_json_string "$text")" ;;
    *) cat ;;
  esac
}

# tk_run MAIN : check dependencies, run the script body, honour --output-file.
tk_run() {
  local main="$1" rc
  # shellcheck disable=SC2086
  tk_need ${TK_DEPS:-}
  tk_tmpdir
  if [ -n "${OPT_OUTPUT_FILE:-}" ]; then
    case "$OPT_OUTPUT_FILE" in
      */*) [ -d "$(dirname "$OPT_OUTPUT_FILE")" ] || tk_die "$E_ARGS" "Folder for --output-file does not exist: $(dirname "$OPT_OUTPUT_FILE")" ;;
    esac
    "$main" > "$OPT_OUTPUT_FILE"; rc=$?
    # A report with findings ends with a non-zero code and is saved all the same.
    tk_note "Saved to ${OPT_OUTPUT_FILE}"
  else
    "$main"; rc=$?
  fi
  if [ "$rc" -eq 0 ] && [ "${OPT_FAIL_ON_WARNING:-}" = true ] && [ "${TK_WARNINGS:-0}" -gt 0 ]; then
    tk_error "Warnings were reported and --fail-on-warning is set."
    rc="$E_WARNING"
  fi
  exit "$rc"
}
