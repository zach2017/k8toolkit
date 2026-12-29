#!/usr/bin/env bash
# =============================================================================
# tk-logs.sh - container logs: one pod, a label selector or a whole namespace.
#
# All log scripts share the same options (--since, --since-time, --tail,
# --previous, --follow, --timestamps, --container, --all-containers,
# --search, --exclude, --severity, --max-pods, --no-mask). Values that look
# like credentials (Bearer tokens, JWTs, password=... pairs) are replaced
# with *** unless --no-mask is given.
# =============================================================================
# shellcheck disable=SC2034

# Regular expressions for --severity (matched case-insensitively).
tk__log_level_re() {
  local err warn info
  err="(^|[^a-z])(error|fatal|severe|critical|panic)([^a-z]|\$)|exception|caused by:|^[ ${TK_TAB}]+at [a-z0-9_.\$]+\\("
  warn="${err}|(^|[^a-z])(warn|warning)([^a-z]|\$)"
  info="${warn}|(^|[^a-z])info([^a-z]|\$)"
  case "$(printf '%s' "${1:-}" | tr '[:lower:]' '[:upper:]')" in
    ERROR|FATAL) printf '%s' "$err" ;;
    WARN|WARNING) printf '%s' "$warn" ;;
    INFO) printf '%s' "$info" ;;
    *) printf '' ;;
  esac
}

# tk__logfilter [JSON] : filter standard input with the log options.
tk__logfilter() {
  local mask=1
  [ "${OPT_NO_MASK:-}" = true ] && mask=0
  TK_L_SEARCH="${OPT_SEARCH:-}" TK_L_EXCLUDE="${OPT_EXCLUDE:-}" TK_L_LEVEL="$(tk__log_level_re "${OPT_SEVERITY:-}")" \
    TK_L_MASK="$mask" TK_L_JSON="${1:-0}" awk -f "${TK_COMMON_DIR}/tk-logfilter.awk"
}

# tk_filter_lines : verb for scripts that filter text read from --file or stdin.
tk_filter_lines() {
  local src="${1:-}"
  if [ -n "$src" ]; then
    [ -r "$src" ] || tk_die "$E_ARGS" "Cannot read file: ${src}"
    tk__logfilter 0 < "$src"
  else
    tk__logfilter 0
  fi
}

# tk__log_flags : fill TK_LOG_FLAGS from the standard log options.
tk__log_flags() {
  local multi="$1"
  TK_LOG_FLAGS=()
  [ "${OPT_PREVIOUS:-}" = true ] && TK_LOG_FLAGS+=(--previous)
  # kubectl wants a Go duration; "1d" or a bare number are not valid there.
  [ -n "${OPT_SINCE:-}" ] && TK_LOG_FLAGS+=("--since=$(tk_seconds "${OPT_SINCE}")s")
  [ -n "${OPT_SINCE_TIME:-}" ] && TK_LOG_FLAGS+=("--since-time=${OPT_SINCE_TIME}")
  if [ -n "${OPT_TAIL:-}" ] && [ "${OPT_TAIL}" != 0 ]; then TK_LOG_FLAGS+=("--tail=${OPT_TAIL}"); fi
  [ "${OPT_TIMESTAMPS:-}" = true ] && TK_LOG_FLAGS+=(--timestamps)
  if [ -n "${OPT_CONTAINER:-}" ]; then
    TK_LOG_FLAGS+=(-c "${OPT_CONTAINER}")
  elif [ "${OPT_ALL_CONTAINERS:-}" = true ] || [ "$multi" = 1 ]; then
    TK_LOG_FLAGS+=(--all-containers=true)
  fi
  [ "$multi" = 1 ] && TK_LOG_FLAGS+=(--prefix)
  return 0
}

# tk__log_pods KIND VALUE : write the pod names to a file (TK_LOG_NAMES) and
# count them (TK_LOG_TOTAL). Stops the script when the pods cannot be listed.
tk__log_pods() {
  local kind="$1" value="$2" names max="${OPT_MAX_PODS:-20}"
  tk_tmpfile lognames; names="$TK_TMPFILE"
  TK_RC=0
  case "$kind" in
    pod) printf '%s\n' "$value" > "$names" ;;
    selector) tk_probe tpl '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}' pods "--selector=${value}" > "$names" ;;
    all) tk_probe tpl '{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}' pods > "$names" ;;
    *) tk_die "$E_GENERAL" "Library error: unknown log target '${kind}'." ;;
  esac
  if [ "${TK_RC:-0}" -ne 0 ]; then
    [ -n "${TK_ERR:-}" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "$TK_CLASS"
    exit "$TK_CLASS"
  fi
  TK_LOG_NAMES="$names"
  TK_LOG_TOTAL="$(grep -c . "$names")"
  if [ "$TK_LOG_TOTAL" -eq 0 ]; then
    tk_note "No pods matched in namespace '$(tk_ns_label)'. Nothing to show."
  fi
  if [ "$TK_LOG_TOTAL" -gt "$max" ]; then
    tk_warn "${TK_LOG_TOTAL} pods matched; reading the first ${max} only (raise --max-pods to read more)."
  fi
  return 0
}

# tk_logs KIND [VALUE]
#   pod NAME         logs of one pod
#   selector LABELS  logs of every pod that matches the label selector
#   all              logs of every pod in the namespace
# At most --max-pods pods are read. --follow streams until Ctrl+C or --timeout.
tk_logs() {
  local kind="$1" value="${2:-}" max="${OPT_MAX_PODS:-20}" limit raw names p n=0 total=0 rc fmt="${OPT_OUTPUT:-text}" multi=1 failed=0
  [ "$kind" = pod ] && multi=0
  tk_conflict previous follow
  tk__log_flags "$multi"
  # ---- follow: stream until Ctrl+C or the time limit -----------------------------
  if [ "${OPT_FOLLOW:-}" = true ]; then
    limit="${OPT_TIMEOUT:-1800}"
    case "$kind" in
      pod) tk__kcmd 1 1 logs "$value" "${TK_LOG_FLAGS[@]}" --follow ;;
      selector) tk__kcmd 1 1 logs "--selector=${value}" "--max-log-requests=${max}" "${TK_LOG_FLAGS[@]}" --follow ;;
      *) tk_die "$E_ARGS" "--follow needs one pod or a label selector. Use follow-logs with --pod or --selector." ;;
    esac
    tk_note "Following logs. Stops after ${limit}s or when you press Ctrl+C."
    tk_debug "run: ${TK_CMD[*]}"
    tk_with_timeout "$limit" "${TK_CMD[@]}" | tk__logfilter 0
    rc="${PIPESTATUS[0]}"
    if [ "$rc" -eq 124 ]; then tk_note "Time limit of ${limit}s reached. Stopped following."; return 0; fi
    [ "$rc" -eq 0 ] || tk_die "$E_GENERAL" "kubectl logs stopped with exit code ${rc}."
    return 0
  fi
  # ---- which pods ------------------------------------------------------------------
  tk__log_pods "$kind" "$value"; names="$TK_LOG_NAMES"; total="$TK_LOG_TOTAL"
  # ---- read ------------------------------------------------------------------------
  tk_tmpfile lograw; raw="$TK_TMPFILE"
  : > "$raw"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    n=$((n + 1)); [ "$n" -gt "$max" ] && break
    tk__kube_exec 1 0 0 logs "$p" "${TK_LOG_FLAGS[@]}" >> "$raw"
    if [ "$TK_RC" -ne 0 ]; then
      if [ "$multi" = 0 ]; then
        [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
        case "$TK_ERR" in
          *"previous terminated container"*) tk_note "This container has not restarted, so there are no previous logs. Run without --previous." ;;
          *"is waiting to start"*|*ContainerCreating*|*PodInitializing*) tk_note "The container has not started yet, so it has no logs. See get-pod-events for the reason." ;;
          *"a container name must be specified"*) tk_note "The pod has several containers. Add --container NAME or --all-containers." ;;
        esac
        tk_kube_hint "$TK_CLASS"
        exit "$TK_CLASS"
      fi
      failed=$((failed + 1))
      tk_warn "No logs from pod ${p}: $(printf '%s' "$TK_ERR" | head -n 1)"
    fi
  done < "$names"
  # ---- filter and print --------------------------------------------------------------
  if [ "$fmt" = json ]; then
    printf '{\n  "script": %s,\n  "version": %s,\n  "timestamp": %s,\n  "context": %s,\n  "namespace": %s,\n  "status": "OK",\n  "pods_matched": %s,\n  "pods_without_logs": %s,\n  "lines": [\n' \
      "$(tk_json_string "${TK_NAME:-}")" "$(tk_json_string "$TK_VERSION")" "$(tk_json_string "$(tk_now_iso)")" \
      "$(tk_json_string "$(tk_context_name)")" "$(tk_json_string "$(tk_ns_label)")" "$total" "$failed"
    tk__logfilter 1 < "$raw"
    printf '  ]\n}\n'
  else
    tk__logfilter 0 < "$raw"
  fi
  return 0
}

# tk_logs_export DIR KIND [VALUE] : save the logs of every matching pod to
# DIR/<pod>.log (filtered and masked like tk_logs) and print a summary table.
tk_logs_export() {
  local dir="$1" kind="$2" value="${3:-}" max="${OPT_MAX_PODS:-20}" names total p n=0 one rows lines status
  mkdir -p "$dir" 2>/dev/null || tk_die "$E_ARGS" "Cannot create the folder: ${dir}"
  tk__log_flags 1
  tk__log_pods "$kind" "$value"; names="$TK_LOG_NAMES"; total="$TK_LOG_TOTAL"
  tk_tmpfile logone; one="$TK_TMPFILE"
  tk_tmpfile logrows; rows="$TK_TMPFILE"
  : > "$rows"
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    n=$((n + 1)); [ "$n" -gt "$max" ] && break
    tk__kube_exec 1 0 0 logs "$p" "${TK_LOG_FLAGS[@]}" > "$one"
    if [ "$TK_RC" -ne 0 ]; then
      status="no logs: $(printf '%s' "$TK_ERR" | head -n 1)"
      printf '%s\t0\t\t%s\n' "$p" "$status" >> "$rows"
      continue
    fi
    ( umask 077; tk__logfilter 0 < "$one" > "${dir}/${p}.log" )
    lines="$(grep -c '' "${dir}/${p}.log")"
    printf '%s\t%s\t%s\tsaved\n' "$p" "$lines" "${dir}/${p}.log" >> "$rows"
  done < "$names"
  tk_format "POD,LINES,FILE,STATUS" < "$rows"
  tk_note "Log files can contain personal or confidential data. Review them before sharing."
  return 0
}
