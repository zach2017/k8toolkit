#!/usr/bin/env bash
# =============================================================================
# tk-help.sh - the help system.
#
# Each script carries its complete help screen in TK_HELP (generated from the
# script registry, identical on every operating system). Showing help needs no
# cluster, no credentials and no external tools.
# =============================================================================

tk_help() {
  local text="${TK_HELP:-No help text is available for this script.}"
  printf '%s\n' "${text%$'\n'}"
}

# tk_help_section HEADING... : print only the named sections of the help text.
tk_help_section() {
  local wanted="" h
  for h in "$@"; do wanted="${wanted}|${h}"; done
  printf '%s\n' "${TK_HELP:-}" | awk -v wanted="${wanted}|" '
    /^[A-Z][A-Z \/-]*$/ { show = (index(wanted, "|" $0 "|") > 0) }
    /^=+$/ { next }
    show { print }
  '
}
tk_help_examples() {
  printf '%s - examples\n\n' "${TK_NAME:-script}"
  tk_help_section "EXAMPLES"
}
tk_help_explain() {
  printf '%s - what this script does\n\n' "${TK_NAME:-script}"
  tk_help_section "PURPOSE" "SIMPLE EXPLANATION" "WHAT IT RUNS" "SAFETY"
}
