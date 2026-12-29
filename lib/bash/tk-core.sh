#!/usr/bin/env bash
# =============================================================================
# tk-core.sh - logging, exit codes, temporary files, traps and small helpers.
# =============================================================================
# shellcheck disable=SC2034  # many variables are read by other library files

TK_VERSION="1.0.0"
# A pipeline fails when any of its parts fails. One rule follows from that:
# never end a pipeline with "grep -q", "head" or anything else that stops
# reading early when the result of the pipeline is tested. The writer would be
# cut off (SIGPIPE) now and then, and a successful search would count as a
# failure. Use "grep PATTERN > /dev/null" instead: it reads to the end.
set -o pipefail

# --- Standard exit codes (see docs/10-Script-Reference.md) --------------------
E_OK=0; E_GENERAL=1; E_ARGS=2; E_DEP=3; E_CLUSTER=4; E_PERM=5; E_NOTFOUND=6
E_TIMEOUT=7; E_VALIDATION=8; E_DEPLOY=9; E_AUTH=10; E_NETWORK=11; E_TLS=12
E_HELM=13; E_CONFIG=14; E_HEALTH=15; E_UNSUPPORTED=16; E_CONFLICT=17
E_CANCEL=18; E_PARTIAL=19; E_WARNING=20
E_INTERRUPTED=130   # additional code: stopped with Ctrl+C

TK_TMPDIR=""
TK_TMP_SEQ=0
TK_TAB="$(printf '\t')"
TK_NL='
'

# --- Colors (only when stderr is a terminal) ----------------------------------
tk_color_init() {
  TK_C_RED=""; TK_C_YEL=""; TK_C_GRN=""; TK_C_BLU=""; TK_C_DIM=""; TK_C_OFF=""
  if [ -t 2 ] && [ -z "${NO_COLOR:-}" ] && [ "${OPT_NO_COLOR:-}" != true ] && [ "${TERM:-dumb}" != dumb ]; then
    TK_C_RED="$(printf '\033[31m')"; TK_C_YEL="$(printf '\033[33m')"
    TK_C_GRN="$(printf '\033[32m')"; TK_C_BLU="$(printf '\033[34m')"
    TK_C_DIM="$(printf '\033[2m')"; TK_C_OFF="$(printf '\033[0m')"
  fi
}
tk_color_init

# --- Logging: progress and diagnostics always go to standard error ------------
tk_level_num() {
  case "$1" in
    DEBUG|debug) echo 10 ;; INFO|info) echo 20 ;; WARN|warn|WARNING|warning) echo 30 ;;
    ERROR|error) echo 40 ;; *) echo 20 ;;
  esac
}
tk_log() {
  local level="$1"; shift
  local want="${TK__LOGLEVEL:-INFO}"
  [ "$(tk_level_num "$level")" -lt "$(tk_level_num "$want")" ] && return 0
  local color=""
  case "$level" in
    ERROR) color="$TK_C_RED" ;; WARN) color="$TK_C_YEL" ;; DEBUG) color="$TK_C_DIM" ;;
  esac
  printf '%s%-5s%s %s\n' "$color" "$level" "$TK_C_OFF" "$*" >&2
}
tk_debug() { tk_log DEBUG "$@"; }
tk_info()  { tk_log INFO "$@"; }
tk_warn()  { tk_log WARN "$@"; TK_WARNINGS=$(( ${TK_WARNINGS:-0} + 1 )); }
tk_error() { tk_log ERROR "$@"; }
# tk_note/tk_say are the verbs used by task scripts.
tk_note() { printf '%s\n' "$*" >&2; }
tk_say()  { printf '%s\n' "$*"; }
tk_heading() { printf '\n%s\n' "$*"; printf '%s\n' "$*" | sed 's/./-/g'; }

# tk_die CODE MESSAGE... : print an error and stop with a meaningful exit code.
tk_die() {
  local code="$1"; shift
  tk_error "$*"
  exit "$code"
}
tk_fail() { tk_die "$@"; }

# --- Temporary files: private directory, removed on exit ----------------------
tk_tmpdir() {
  if [ -z "$TK_TMPDIR" ] || [ ! -d "$TK_TMPDIR" ]; then
    TK_TMPDIR="$(mktemp -d "${TMPDIR:-/tmp}/tk.XXXXXXXX")" || tk_die "$E_GENERAL" "Cannot create a temporary directory."
    chmod 700 "$TK_TMPDIR"
  fi
}
# tk_tmpfile NAME : sets TK_TMPFILE to a new private file path (no subshell, so
# the cleanup trap in the main shell still knows about the directory).
tk_tmpfile() {
  tk_tmpdir
  TK_TMP_SEQ=$((TK_TMP_SEQ + 1))
  TK_TMPFILE="${TK_TMPDIR}/${1:-tmp}.${TK_TMP_SEQ}"
  : > "$TK_TMPFILE"
  chmod 600 "$TK_TMPFILE"
}
tk_cleanup() {
  if [ -n "${TK_BG_PIDS:-}" ]; then
    # shellcheck disable=SC2086
    kill $TK_BG_PIDS 2>/dev/null
  fi
  if [ -n "$TK_TMPDIR" ] && [ -d "$TK_TMPDIR" ]; then
    rm -rf "$TK_TMPDIR"
  fi
}
tk_on_interrupt() {
  printf '\n' >&2
  tk_error "Interrupted. Temporary files were removed. No further changes were made."
  exit "$E_INTERRUPTED"
}
# TK_SUBSHELL is set inside $(...) captures so nested shells do not delete the
# parent's temporary directory.
if [ -z "${TK_NO_TRAPS:-}" ]; then
  trap tk_cleanup EXIT
  trap tk_on_interrupt INT TERM
fi

# --- Small helpers -------------------------------------------------------------
tk_has() { command -v "$1" >/dev/null 2>&1; }
tk_upper() { printf '%s' "$1" | tr '[:lower:]-' '[:upper:]_'; }
tk_lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
tk_trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}
tk_now_iso() {
  if [ -n "${TK_NOW_ISO:-}" ]; then printf '%s' "$TK_NOW_ISO"; else date -u '+%Y-%m-%dT%H:%M:%SZ'; fi
}
tk_now_epoch() {
  if [ -n "${TK_NOW_EPOCH:-}" ]; then printf '%s' "$TK_NOW_EPOCH"; else date -u '+%s'; fi
}
tk_stamp() { date -u '+%Y%m%dT%H%M%SZ'; }
# tk_epoch_to_iso EPOCH : 2026-01-31T12:00:00Z (GNU date first, then BSD/macOS).
tk_epoch_to_iso() {
  date -u -d "@$1" '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null || date -u -r "$1" '+%Y-%m-%dT%H:%M:%SZ'
}
# tk_cutoff_iso DURATION : the time DURATION ago, as an ISO string.
tk_cutoff_iso() {
  local secs
  secs="$(tk_seconds "$1")" || secs=0
  tk_epoch_to_iso "$(( $(tk_now_epoch) - secs ))"
}
tk_os() {
  case "$(uname -s 2>/dev/null)" in
    Linux) echo linux ;; Darwin) echo macos ;; MINGW*|MSYS*|CYGWIN*) echo windows ;; *) echo unknown ;;
  esac
}
tk_arch() {
  case "$(uname -m 2>/dev/null)" in
    x86_64|amd64) echo amd64 ;; aarch64|arm64) echo arm64 ;; *) uname -m 2>/dev/null || echo unknown ;;
  esac
}
# tk_json_string VALUE : print VALUE as a JSON string (with quotes).
tk_json_string() {
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
  s="${s//$TK_TAB/\\t}"; s="${s//$TK_NL/\\n}"; s="${s//$'\r'/\\r}"
  # Remove any other control characters; they are never valid in our output.
  s="$(printf '%s' "$s" | tr -d '\000-\010\013\014\016-\037')"
  printf '"%s"' "$s"
}
tk_html_escape() {
  local s="$1"
  s="${s//&/&amp;}"; s="${s//</&lt;}"; s="${s//>/&gt;}"; s="${s//\"/&quot;}"; s="${s//\'/&#39;}"
  printf '%s' "$s"
}
# tk_is_secret_key NAME : true for names that usually hold credentials.
tk_is_secret_key() {
  case "$(tk_upper "$1")" in
    *PASSWORD*|*SECRET*|*TOKEN*|*CREDENTIAL*|*PRIVATE*|*APIKEY*|*API_KEY*|*CLIENT_KEY*|*_KEY) return 0 ;;
  esac
  return 1
}
tk_mask() { if [ -n "$1" ]; then printf '********'; fi; }
# tk_seconds VALUE : convert 90, 90s, 5m, 1h or 1h30m to seconds.
tk_seconds() {
  local v="$1" total=0 num unit
  case "$v" in
    ''|*[!0-9smhd]*) printf '%s' "$v"; return 1 ;;
  esac
  case "$v" in *[smhd]*) ;; *) printf '%s' "$v"; return 0 ;; esac
  while [ -n "$v" ]; do
    num="${v%%[smhd]*}"; unit="${v#"$num"}"; unit="${unit%"${unit#?}"}"
    [ -z "$num" ] && { printf '%s' "$1"; return 1; }
    case "$unit" in
      s) total=$((total + num)) ;; m) total=$((total + num * 60)) ;;
      h) total=$((total + num * 3600)) ;; d) total=$((total + num * 86400)) ;;
      *) total=$((total + num)) ;;
    esac
    v="${v#"$num"}"; v="${v#"$unit"}"
  done
  printf '%s' "$total"
}
tk_sha256() {
  if tk_has sha256sum; then sha256sum "$1" | awk '{print $1}'
  elif tk_has shasum; then shasum -a 256 "$1" | awk '{print $1}'
  else openssl dgst -sha256 "$1" | awk '{print $NF}'; fi
}
# tk_with_timeout SECONDS COMMAND... : run a command, stop it after SECONDS.
# Returns the command's exit code, or 124 when the time limit was reached.
tk_with_timeout() {
  local secs="$1"; shift
  if tk_has timeout; then timeout "$secs" "$@"; return $?; fi
  if tk_has gtimeout; then gtimeout "$secs" "$@"; return $?; fi
  "$@" &
  local pid=$! waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$secs" ]; then
      kill "$pid" 2>/dev/null; sleep 1; kill -9 "$pid" 2>/dev/null
      wait "$pid" 2>/dev/null
      return 124
    fi
    sleep 1; waited=$((waited + 1))
  done
  wait "$pid"
}

# --- Dependencies --------------------------------------------------------------
tk_install_hint() {
  case "$1" in
    kubectl) echo "https://kubernetes.io/docs/tasks/tools/" ;;
    helm) echo "https://helm.sh/docs/intro/install/" ;;
    docker) echo "https://docs.docker.com/get-started/get-docker/" ;;
    kind) echo "https://kind.sigs.k8s.io/docs/user/quick-start/#installation" ;;
    az) echo "https://learn.microsoft.com/cli/azure/install-azure-cli" ;;
    kubelogin) echo "https://azure.github.io/kubelogin/install.html" ;;
    istioctl) echo "https://istio.io/latest/docs/setup/additional-setup/download-istio-release/" ;;
    jq) echo "https://jqlang.org/download/" ;;
    yq) echo "https://github.com/mikefarah/yq#install" ;;
    openssl) echo "https://www.openssl.org/source/" ;;
    curl) echo "https://curl.se/download.html" ;;
    java|keytool) echo "https://adoptium.net/temurin/releases/?version=25" ;;
    mvn) echo "https://maven.apache.org/install.html (or use the bundled ./mvnw wrapper)" ;;
    git) echo "https://git-scm.com/downloads" ;;
    python3) echo "https://www.python.org/downloads/" ;;
    *) echo "see docs/03-Tool-Installation.md" ;;
  esac
}
# tk_need TOOL... : stop with exit code 3 when a required tool is missing.
tk_need() {
  local t missing=""
  for t in "$@"; do
    [ -z "$t" ] && continue
    if ! tk_has "$t"; then missing="${missing} ${t}"; fi
  done
  if [ -n "$missing" ]; then
    for t in $missing; do
      tk_error "Required tool not found on PATH: ${t}  (install: $(tk_install_hint "$t"))"
    done
    tk_note "Run check-prerequisites to see everything this toolkit needs."
    exit "$E_DEP"
  fi
}

# --- Confirmation for destructive work ----------------------------------------
# tk_confirm PROMPT : continue only when the user agreed (or passed --yes).
tk_confirm() {
  local prompt="$1" answer=""
  if [ "${OPT_DRY_RUN:-}" = true ]; then return 0; fi
  if [ "${OPT_YES:-}" = true ]; then
    tk_debug "Confirmation skipped because --yes was given."
    return 0
  fi
  if [ "${OPT_NON_INTERACTIVE:-}" = true ] || [ ! -t 0 ]; then
    tk_die "$E_ARGS" "${prompt} This needs confirmation. Re-run with --yes to authorize it (or --dry-run to preview)."
  fi
  printf '%s [y/N]: ' "$prompt" >&2
  IFS= read -r answer || answer=""
  case "$answer" in
    y|Y|yes|YES|Yes) return 0 ;;
  esac
  tk_die "$E_CANCEL" "Cancelled. Nothing was changed."
}
# tk_confirm_name NAME PROMPT : stronger check - the user must type NAME.
tk_confirm_name() {
  local name="$1" prompt="$2" answer=""
  if [ "${OPT_DRY_RUN:-}" = true ] || [ "${OPT_YES:-}" = true ]; then return 0; fi
  if [ "${OPT_NON_INTERACTIVE:-}" = true ] || [ ! -t 0 ]; then
    tk_die "$E_ARGS" "${prompt} This needs confirmation. Re-run with --yes to authorize it (or --dry-run to preview)."
  fi
  printf '%s\nType the name "%s" to continue: ' "$prompt" "$name" >&2
  IFS= read -r answer || answer=""
  [ "$answer" = "$name" ] && return 0
  tk_die "$E_CANCEL" "Cancelled. Nothing was changed."
}

# --- Running external commands -------------------------------------------------
# tk_run_cmd COMMAND ARGS... : run a tool, stop on failure (verb: run).
tk_run_cmd() {
  tk_debug "run: $*"
  "$@"
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    tk_die "$(tk_classify_rc "$1" "$rc")" "Command failed (exit ${rc}): $1"
  fi
}
# tk_try COMMAND ARGS... : run a tool, never stop; exit code kept in TK_RC.
tk_try() {
  tk_debug "try: $*"
  "$@"
  TK_RC=$?
  return 0
}
tk_quiet() { "$@" >/dev/null 2>&1; }
tk_classify_rc() {
  case "$1" in
    helm) echo "$E_HELM" ;;
    openssl|keytool) echo "$E_TLS" ;;
    *) echo "$E_GENERAL" ;;
  esac
}
# tk_preview COMMAND... : in --dry-run mode print what would run and return 0
# (true); otherwise return 1 so the caller runs the command for real.
tk_preview() {
  local IFS=' '
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (this tool has no real dry run; nothing was executed):"
    tk_note "  $*"
    return 0
  fi
  return 1
}
# tk_exec COMMAND... : run a changing command that cannot do a server dry run.
tk_exec() {
  if tk_preview "$@"; then return 0; fi
  tk_run_cmd "$@"
}
# tk_stream COMMAND... : run an interactive or long-running tool on the console.
tk_stream() { tk_run_cmd "$@"; }
