#!/usr/bin/env bash
# =============================================================================
# tk-kube.sh - safe wrappers around kubectl.
#
# Rules followed here:
#   * the context and namespace are always passed explicitly to kubectl; the
#     active kubeconfig context is never changed behind the user's back
#   * every failure is classified into a meaningful exit code with a hint
#   * change operations show the target first and support --dry-run
# =============================================================================
# shellcheck disable=SC2034

TK_CMD=()
TK_RC=0
TK_ERR=""
TK_CLASS=1

# --- Target information --------------------------------------------------------
tk_context_name() {
  if [ -n "${OPT_CONTEXT:-}" ]; then printf '%s' "$OPT_CONTEXT"; return 0; fi
  if [ -z "$TK_CTX_CACHE" ]; then
    if tk_has kubectl; then
      if [ -n "${OPT_KUBECONFIG:-}" ]; then
        TK_CTX_CACHE="$(kubectl --kubeconfig "$OPT_KUBECONFIG" config current-context 2>/dev/null)"
      else
        TK_CTX_CACHE="$(kubectl config current-context 2>/dev/null)"
      fi
    fi
    [ -z "$TK_CTX_CACHE" ] && TK_CTX_CACHE="unknown"
  fi
  printf '%s' "$TK_CTX_CACHE"
}
# tk_effective_namespace : the namespace kubectl will really use.
tk_effective_namespace() {
  if [ -n "${OPT_NAMESPACE:-}" ]; then printf '%s' "$OPT_NAMESPACE"; return 0; fi
  if [ -z "$TK_NS_CACHE" ]; then
    tk__kcmd 0 1 config view --minify -o 'jsonpath={..namespace}'
    TK_NS_CACHE="$("${TK_CMD[@]}" 2>/dev/null)"
    [ -z "$TK_NS_CACHE" ] && TK_NS_CACHE="default"
  fi
  printf '%s' "$TK_NS_CACHE"
}
tk_ns_label() {
  if [ "${OPT_ALL_NAMESPACES:-}" = true ]; then printf '(all namespaces)'
  elif [ -n "${OPT_NAMESPACE:-}" ]; then printf '%s' "$OPT_NAMESPACE"
  elif tk_has kubectl; then tk_effective_namespace
  else printf 'default'; fi
}
tk_server_url() {
  tk__kcmd 0 1 config view --minify -o 'jsonpath={.clusters[0].cluster.server}'
  "${TK_CMD[@]}" 2>/dev/null
}

# --- Building and running kubectl ---------------------------------------------
# tk__kcmd NSD MODE ARGS... : fill TK_CMD with the full kubectl command line.
#   NSD  1 = add the namespace flags, 0 = cluster-scoped
#   MODE 0 = short request (adds --request-timeout), 1/2 = long running
tk__kcmd() {
  local nsd="$1" mode="$2"; shift 2
  TK_CMD=(kubectl)
  [ -n "${OPT_KUBECONFIG:-}" ] && TK_CMD[${#TK_CMD[@]}]="--kubeconfig=${OPT_KUBECONFIG}"
  [ -n "${OPT_CONTEXT:-}" ] && TK_CMD[${#TK_CMD[@]}]="--context=${OPT_CONTEXT}"
  [ "$mode" = 0 ] && TK_CMD[${#TK_CMD[@]}]="--request-timeout=$(tk_cfg REQUEST_TIMEOUT 30)s"
  if [ $# -gt 0 ]; then TK_CMD[${#TK_CMD[@]}]="$1"; shift; fi
  if [ "$nsd" = 1 ]; then
    if [ "${OPT_ALL_NAMESPACES:-}" = true ]; then TK_CMD[${#TK_CMD[@]}]="--all-namespaces"
    elif [ -n "${OPT_NAMESPACE:-}" ]; then TK_CMD[${#TK_CMD[@]}]="--namespace=${OPT_NAMESPACE}"; fi
  fi
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
}

# tk_kube_classify STDERR RC : map a kubectl failure to a toolkit exit code.
tk_kube_classify() {
  local e="$1"
  case "$e" in
    *"x509:"*|*"certificate has expired"*|*"certificate signed by unknown authority"*|*"tls: "*|*"certificate is not valid"*) echo "$E_TLS" ;;
    *"Unauthorized"*|*"You must be logged in"*|*"provide credentials"*|*"getting credentials"*|*"AADSTS"*|*"kubelogin"*|*"token has expired"*|*"invalid bearer token"*) echo "$E_AUTH" ;;
    *"Forbidden"*|*"forbidden:"*|*"is forbidden"*) echo "$E_PERM" ;;
    *"Unable to connect to the server"*|*"connection refused"*|*"was refused"*|*"no such host"*|*"i/o timeout"*|*"dial tcp"*|*"TLS handshake timeout"*|*"couldn't get current server API group list"*|*"Client.Timeout exceeded"*|*"ServiceUnavailable"*) echo "$E_CLUSTER" ;;
    *"context was not found"*|*"does not exist in"*|*"no context exists"*|*"current-context is not set"*|*"invalid configuration"*|*"no configuration has been provided"*) echo "$E_CONFIG" ;;
    *"command not found"*|*"executable file not found"*) echo "$E_DEP" ;;
    *"NotFound"*|*"not found"*|*"doesn't have a resource type"*|*"no matches for kind"*|*"could not find the requested resource"*) echo "$E_NOTFOUND" ;;
    *"AlreadyExists"*|*"already exists"*|*"the object has been modified"*|*"Conflict"*) echo "$E_CONFLICT" ;;
    *"timed out"*|*"Timeout"*|*"deadline exceeded"*) echo "$E_TIMEOUT" ;;
    *"error validating"*|*"is invalid"*|*"Invalid value"*|*"unknown field"*|*"strict decoding error"*|*"admission webhook"*|*"BadRequest"*) echo "$E_VALIDATION" ;;
    *) echo "$E_GENERAL" ;;
  esac
}
tk_kube_hint() {
  case "${TK_ERR:-}" in
    *"Metrics API not available"*)
      tk_note "HINT: this cluster has no working Metrics Server, so there are no usage numbers. Run check-metrics-server; install it with install-metrics-server."
      return 0 ;;
  esac
  case "$1" in
    "$E_CLUSTER") tk_note "HINT: the cluster did not answer. Run check-cluster-access and check-kubeconfig." ;;
    "$E_PERM") tk_note "HINT: your account is not allowed to do this. Run check-user-permission to see what you may do." ;;
    "$E_NOTFOUND") tk_note "HINT: nothing with that name was found. Check the name, the --namespace and the --context." ;;
    "$E_AUTH") tk_note "HINT: sign-in problem. Refresh your credentials (AKS: azure-login, then get-aks-credentials)." ;;
    "$E_TLS") tk_note "HINT: TLS or certificate problem. Run diagnose-certificate." ;;
    "$E_TIMEOUT") tk_note "HINT: the operation took too long. Try a larger --timeout and check get-cluster-events." ;;
    "$E_CONFIG") tk_note "HINT: kubeconfig or context problem. Run list-contexts and validate-context." ;;
    "$E_CONFLICT") tk_note "HINT: the resource already exists or was changed by someone else. Read it again before retrying." ;;
    "$E_VALIDATION") tk_note "HINT: the API server rejected the request as invalid. Read the message above; --dry-run shows the same check safely." ;;
  esac
}

# tk__kube_exec NSD MODE ABORT ARGS... : run kubectl.
#   ABORT 1 = print the error and exit with the classified code
#         0 = return the exit code; details stay in TK_RC, TK_ERR, TK_CLASS
tk__kube_exec() {
  local nsd="$1" mode="$2" abort="$3" errf
  shift 3
  tk__kcmd "$nsd" "$mode" "$@"
  tk_debug "run: ${TK_CMD[*]}"
  TK_ERR=""
  if [ "$mode" = 1 ]; then
    "${TK_CMD[@]}"; TK_RC=$?
  else
    tk_tmpfile kerr; errf="$TK_TMPFILE"
    "${TK_CMD[@]}" 2>"$errf"; TK_RC=$?
    TK_ERR="$(cat "$errf")"
  fi
  if [ "$TK_RC" -ne 0 ]; then
    TK_CLASS="$(tk_kube_classify "$TK_ERR" "$TK_RC")"
    if [ "$abort" = 1 ]; then
      [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
      tk_kube_hint "$TK_CLASS"
      exit "$TK_CLASS"
    fi
    return "$TK_RC"
  fi
  if [ -n "$TK_ERR" ] && [ -z "${TK_QUIET_ERR:-}" ]; then printf '%s\n' "$TK_ERR" >&2; fi
  return 0
}

# Verbs: k = cluster-scoped, kn = namespaced, *stream = interactive/long running.
tk_k()        { tk__kube_exec 0 0 1 "$@"; }
tk_kn()       { tk__kube_exec 1 0 1 "$@"; }
tk_kstream()  { tk__kube_exec 0 1 1 "$@"; }
tk_knstream() { tk__kube_exec 1 1 1 "$@"; }
tk_klong()    { tk__kube_exec 0 2 1 "$@"; }
tk_knlong()   { tk__kube_exec 1 2 1 "$@"; }
tk_k_try()    { tk__kube_exec 0 0 0 "$@"; return 0; }
tk_kn_try()   { tk__kube_exec 1 0 0 "$@"; return 0; }
# tk_k_ok ARGS... : true when the (quiet) kubectl call succeeds.
tk_k_ok()     { tk__kube_exec 0 0 0 "$@" >/dev/null; }
tk_kn_ok()    { tk__kube_exec 1 0 0 "$@" >/dev/null; }

# tk_probe TYPE ARGS... : run something and print its stdout; never aborts.
# Result details are left in TK_RC (exit code), TK_ERR (stderr), TK_CLASS.
#   k | kn      kubectl (cluster-scoped | namespaced)
#   tpl | ctpl  go-template text followed by "kubectl get" arguments
#   x           any external command
#   fn          a shell function
tk_probe() {
  local kind="$1" nsd tf ef
  shift
  TK_ERR=""; TK_RC=0; TK_CLASS="$E_GENERAL"
  case "$kind" in
    k)  tk__kube_exec 0 0 0 "$@" ;;
    kn) tk__kube_exec 1 0 0 "$@" ;;
    tpl|ctpl)
      nsd=1; [ "$kind" = ctpl ] && nsd=0
      tk_tmpfile tpl; tf="$TK_TMPFILE"
      printf '%s' "$1" > "$tf"; shift
      # A field that does not exist prints as "<no value>"; treat it as empty.
      tk__kube_exec "$nsd" 0 0 get "$@" -o "go-template-file=${tf}" > "${tf}.out"
      sed 's/<no value>//g' "${tf}.out" ;;
    ktpl)
      # ktpl TEMPLATE KUBECTL-ARGS... : any kubectl command that accepts -o go-template
      tk_tmpfile tpl; tf="$TK_TMPFILE"
      printf '%s' "$1" > "$tf"; shift
      tk__kube_exec 0 0 0 "$@" -o "go-template-file=${tf}" > "${tf}.out"
      sed 's/<no value>//g' "${tf}.out" ;;
    x)
      tk_tmpfile xerr; ef="$TK_TMPFILE"
      tk_debug "run: $*"
      "$@" 2>"$ef"; TK_RC=$?
      TK_ERR="$(cat "$ef")"
      [ "$TK_RC" -eq 127 ] && TK_CLASS="$E_DEP" ;;
    fn) "$@"; TK_RC=$? ;;
    count)
      # count PROBE... : number of non-empty lines the inner probe prints
      tk_tmpfile count; tf="$TK_TMPFILE"
      tk_probe "$@" > "$tf"
      [ "$TK_RC" -eq 0 ] && grep -c . "$tf"
      [ "$TK_RC" -eq 0 ] || true ;;
    px)
      # px POD COMMAND... : run a command inside a pod (kubectl exec). When the
      # command itself fails, that is a finding (class HEALTH) and not a cluster
      # access problem, so checks report FAIL instead of UNKNOWN.
      local xpod="$1"
      shift
      tk__kube_exec 1 0 0 exec "$xpod" -- "$@"
      case "$TK_ERR" in *"command terminated with exit code"*) TK_CLASS="$E_HEALTH" ;; esac ;;
    az)
      # az ARGS... : Azure CLI with the selected subscription; never aborts.
      # Not signed in / no access are "could not look", not failures.
      tk_az_try "$@"
      if [ "$TK_RC" -ne 0 ]; then
        case "$TK_ERR" in
          *"az login"*|*"AADSTS"*|*"not logged in"*|*"No subscription found"*|*"expired"*) TK_CLASS="$E_AUTH" ;;
          *"AuthorizationFailed"*|*"does not have authorization"*|*"Forbidden"*) TK_CLASS="$E_PERM" ;;
          *"ResourceNotFound"*|*"ResourceGroupNotFound"*|*"was not found"*|*"could not be found"*) TK_CLASS="$E_NOTFOUND" ;;
          *"command not found"*) TK_CLASS="$E_DEP" ;;
          *) [ "$TK_RC" -eq 127 ] && TK_CLASS="$E_DEP" ;;
        esac
      fi ;;
    h)
      # h HELM-ARGS... : Helm with the selected kubeconfig and context
      tk__helm_exec 0 "$@" ;;
    witherr)
      # witherr PROBE... : standard output followed by the error output. Used
      # where a tool reports its findings as warnings (kubectl dry runs).
      TK_QUIET_ERR=1
      tk_probe "$@"
      TK_QUIET_ERR=""
      [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" ;;
    join)
      # join PROBE... -- PROBE... : the output of both probes, one after the other
      local ja=() jb=() jseen=0 jw
      for jw in "$@"; do
        if [ "$jseen" = 0 ] && [ "$jw" = "--" ]; then jseen=1; continue; fi
        if [ "$jseen" = 0 ]; then ja+=("$jw"); else jb+=("$jw"); fi
      done
      tk_probe "${ja[@]}"
      [ "$TK_RC" -eq 0 ] && tk_probe "${jb[@]}" ;;
    newer)
      # newer DURATION PROBE... : keep rows whose first TAB field (a time) is newer
      # than DURATION ago. An empty DURATION keeps everything.
      local dur="$1" cut
      shift
      tk_tmpfile filt; tf="$TK_TMPFILE"
      tk_probe "$@" > "$tf"
      if [ "$TK_RC" -eq 0 ]; then
        if [ -n "$dur" ]; then
          cut="$(tk_cutoff_iso "$dur")"
          awk -F '\t' -v c="$cut" '$1 >= c' "$tf"
        else
          cat "$tf"
        fi
      fi ;;
    catalog-count)
      # catalog-count PROBE... : one row per known problem found in the output:
      # title, number of matching lines, first matching line.
      local cid cpat ctitle crest cn cex
      tk_tmpfile filt; tf="$TK_TMPFILE"
      tk_probe "$@" > "$tf"
      if [ "$TK_RC" -eq 0 ]; then
        while IFS="$TK_TAB" read -r cid cpat ctitle crest; do
          case "$cid" in ''|'#'*) continue ;; esac
          cn="$(grep -E -i -c -- "$cpat" "$tf" 2>/dev/null)"
          [ "${cn:-0}" -gt 0 ] || continue
          cex="$(grep -E -i -m 1 -- "$cpat" "$tf" | cut -c1-140 | tr '\t' ' ')"
          printf '%s\t%s\t%s\t%s\n' "$ctitle" "$cn" "$cid" "$cex"
        done < "$(tk_catalog_file)"
      fi ;;
    last|first|grep|grepv)
      # Line filters around another probe:
      #   last N PROBE... / first N PROBE...   keep the last / first N lines
      #   grep REGEX PROBE... / grepv REGEX PROBE...   keep / drop matching lines
      # REGEX is a case-insensitive extended regular expression.
      local arg="$1"
      shift
      tk_tmpfile filt; tf="$TK_TMPFILE"
      tk_probe "$@" > "$tf"
      if [ "$TK_RC" -eq 0 ]; then
        case "$kind" in
          last)  tail -n "$arg" "$tf" ;;
          first) head -n "$arg" "$tf" ;;
          grep)  grep -E -i -- "$arg" "$tf" || true ;;
          grepv) grep -E -i -v -- "$arg" "$tf" || true ;;
        esac
      fi ;;
    *) tk_die "$E_GENERAL" "Library error: unknown probe type '${kind}'." ;;
  esac
  return 0
}

# --- Lists -----------------------------------------------------------------------
# tk_list HEADERS TEMPLATE RESOURCE [KUBECTL-ARGS...]  (namespaced)
# tk_clist ...                                          (cluster-scoped)
# The go-template prints one TAB-separated row per item; kubectl evaluates it,
# so the result is the same on Linux, macOS and Windows.
tk_list()  { tk__list 1 "$@"; }
tk_clist() { tk__list 0 "$@"; }
tk__list() {
  local nsd="$1" headers="$2" tpl="$3" tf data start now limit interval
  shift 3
  if [ "${OPT_OUTPUT:-}" = native ]; then
    tk__kube_exec "$nsd" 0 1 get "$@" -o wide
    return 0
  fi
  tk_tmpfile tpl; tf="$TK_TMPFILE"
  printf '%s' "$tpl" > "$tf"
  tk_tmpfile rows; data="$TK_TMPFILE"
  if [ "${OPT_WATCH:-}" = true ]; then
    limit="${OPT_TIMEOUT:-300}"; interval="${OPT_INTERVAL:-5}"
    start="$(date +%s)"
    while :; do
      tk__kube_exec "$nsd" 0 1 get "$@" -o "go-template-file=${tf}" > "$data"
      [ -t 1 ] && printf '\033[H\033[2J'
      printf 'Refreshing every %ss - stops after %ss or Ctrl+C - %s\n\n' "$interval" "$limit" "$(tk_now_iso)"
      tk_format "$headers" < "$data"
      now="$(date +%s)"
      [ $((now - start)) -ge "$limit" ] && break
      sleep "$interval"
    done
    tk_note "Watch finished (time limit reached). Use --timeout to watch longer."
    return 0
  fi
  tk__kube_exec "$nsd" 0 1 get "$@" -o "go-template-file=${tf}" > "$data"
  tk__since_filter "$headers" "$data"
  tk_format "$headers" < "$data"
}
# tk__since_filter HEADERS FILE : when the script has a --since option and the
# first column is a time (":age"), keep only the rows newer than that.
tk__since_filter() {
  local cutoff
  [ -n "${OPT_SINCE:-}" ] || return 0
  case "${1%%,*}" in *:age) ;; *) return 0 ;; esac
  cutoff="$(tk_cutoff_iso "$OPT_SINCE")"
  awk -F '\t' -v c="$cutoff" '$1 >= c' "$2" > "$2.new" && mv "$2.new" "$2"
}

# --- Change operations -----------------------------------------------------------
tk_protected_context() {
  local ctx pats p
  pats="$(tk_cfg PROTECTED_CONTEXTS)"
  [ -z "$pats" ] && return 1
  ctx="$(tk_context_name)"
  local IFS=','
  for p in $pats; do
    # shellcheck disable=SC2254
    case "$ctx" in $p) return 0 ;; esac
  done
  return 1
}
# tk_banner ACTION NSD DESTRUCTIVE : show what is about to change, and where.
tk_banner() {
  local action="$1" nsd="${2:-1}" destructive="${3:-0}" title="CHANGE OPERATION" mode="LIVE"
  [ "$destructive" = 1 ] && title="DESTRUCTIVE OPERATION"
  [ "${OPT_DRY_RUN:-}" = true ] && mode="DRY RUN (nothing will be changed)"
  {
    printf '%s\n' "------------------------------------------------------------"
    printf '%s%s%s\n' "$TK_C_YEL" "$title" "$TK_C_OFF"
    printf '  Action    : %s\n' "$action"
    printf '  Context   : %s\n' "$(tk_context_name)"
    printf '  Cluster   : %s\n' "$(tk_server_url)"
    [ "$nsd" = 1 ] && printf '  Namespace : %s\n' "$(tk_ns_label)"
    printf '  Mode      : %s\n' "$mode"
    printf '%s\n' "------------------------------------------------------------"
  } >&2
  if tk_protected_context; then
    tk_confirm "Context '$(tk_context_name)' is listed in PROTECTED_CONTEXTS."
  fi
}
# tk_guard_namespace NAME : refuse to delete namespaces the platform depends on.
tk_guard_namespace() {
  local ns="$1" p
  local IFS=','
  for p in $(tk_cfg PROTECTED_NAMESPACES "default,kube-system,kube-public,kube-node-lease"); do
    if [ "$ns" = "$p" ]; then
      tk_die "$E_UNSUPPORTED" "Namespace '${ns}' is protected (PROTECTED_NAMESPACES). This toolkit will not delete it."
    fi
  done
}
# tk__mutate NSD DESTRUCTIVE DRYMODE DESCRIPTION KUBECTL-ARGS...
tk__mutate() {
  local nsd="$1" destructive="$2" drymode="$3" desc="$4"
  shift 4
  tk_banner "$desc" "$nsd" "$destructive"
  [ "$destructive" = 1 ] && tk_confirm "About to: ${desc}."
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    if [ "$drymode" = server ]; then
      tk__kube_exec "$nsd" 0 1 "$@" --dry-run=server
      tk_note "DRY RUN: the API server checked the request. Nothing was changed."
    else
      tk__kcmd "$nsd" 1 "$@"
      tk_note "PREVIEW ONLY: this operation has no server-side dry run. Nothing was executed."
      tk_note "  Would run: ${TK_CMD[*]}"
    fi
    return 0
  fi
  tk__kube_exec "$nsd" 2 1 "$@"
  tk_note "Done: ${desc}"
}
tk_mutate()           { tk__mutate 1 0 server "$@"; }
tk_cmutate()          { tk__mutate 0 0 server "$@"; }
tk_destroy()          { tk__mutate 1 1 server "$@"; }
tk_cdestroy()         { tk__mutate 0 1 server "$@"; }
tk_mutate_preview()   { tk__mutate 1 0 preview "$@"; }
tk_cmutate_preview()  { tk__mutate 0 0 preview "$@"; }
tk_destroy_preview()  { tk__mutate 1 1 preview "$@"; }
tk_cdestroy_preview() { tk__mutate 0 1 preview "$@"; }

# --- Templates -------------------------------------------------------------------
# tk_value KEY : value used by %{KEY} placeholders and ${KEY} in task steps.
tk_value() {
  local key="$1" var
  case "$key" in
    NS) tk_effective_namespace ;;
    CTX) tk_context_name ;;
    ROOT) printf '%s' "$TK_ROOT" ;;
    TMP) tk_tmpdir; printf '%s' "$TK_TMPDIR" ;;
    NOW) tk_now_iso ;;
    DEVNULL) printf '/dev/null' ;;
    SERVER) tk_server_url ;;
    PROFILE) printf '%s' "${TK_PROFILE_NAME:-(none - defaults only)}" ;;
    STAMP) tk_stamp ;;
    STAMPLOWER) tk_stamp | tr '[:upper:]' '[:lower:]' ;;
    DOMAIN) tk_cfg CLUSTER_DNS_DOMAIN ;;
    OUT) printf '%s/output' "$TK_ROOT" ;;
    CFG.*) tk_cfg "${key#CFG.}" ;;
    VER.*.*) key="${key#VER.}"; tk_ver "${key%%.*}" "${key#*.}" ;;
    *) var="OPT_$(tk_upper "$key")"; printf '%s' "${!var:-}" ;;
  esac
}
tk__filter() { # VALUE FILTER
  case "$2" in
    ''|raw) printf '%s' "$1" ;;
    q) tk_json_string "$1" ;;
    int) case "$1" in ''|*[!0-9]*) tk_die "$E_ARGS" "Expected a number but got '$1'." ;; esac; printf '%s' "$1" ;;
    lower) tk_lower "$1" ;;
    b64) printf '%s' "$1" | base64 | tr -d '\n' ;;
    *) tk_die "$E_GENERAL" "Library error: unknown template filter '$2'." ;;
  esac
}
tk__subst() { # LINE -> substituted line; uses TK_ITEM, TK_ITEM_K, TK_ITEM_V for loops
  local rest="$1" out="" pre expr key filter val
  while :; do
    case "$rest" in *'%{'*'}'*) ;; *) break ;; esac
    pre="${rest%%'%{'*}"; rest="${rest#*'%{'}"
    expr="${rest%%'}'*}"; rest="${rest#*'}'}"
    key="${expr%%|*}"; filter=""
    case "$expr" in *'|'*) filter="${expr#*|}" ;; esac
    case "$key" in
      item) val="${TK_ITEM:-}" ;; k) val="${TK_ITEM_K:-}" ;; v) val="${TK_ITEM_V:-}" ;;
      *) val="$(tk_value "$key")" || exit $? ;;
    esac
    val="$(tk__filter "$val" "$filter")" || exit $?
    out="${out}${pre}${val}"
  done
  printf '%s\n' "${out}${rest}"
}
# tk__cond EXPR : evaluate "a|b,!c" - comma means AND, bar means OR, ! negates.
tk__cond() {
  local expr="$1" term atom any neg val
  local IFS=','
  for term in $expr; do
    any=0
    IFS='|'
    for atom in $term; do
      neg=0; case "$atom" in '!'*) neg=1; atom="${atom#!}" ;; esac
      val="$(tk_value "$atom")"
      if [ "$neg" = 1 ]; then [ -z "$val" ] && any=1; else [ -n "$val" ] && any=1; fi
    done
    IFS=','
    [ "$any" = 1 ] || return 1
  done
  return 0
}
# tk_render TEMPLATE : print the template with placeholders filled in.
#   %{name}       option value        %{name|q}  as a quoted JSON/YAML string
#   %{CFG.KEY}    configuration       %{VER.component.field}  pinned version
#   line  #?name        keep the line only when the option has a value
#   line  #?!name       keep the line only when it has none
#   line  #?a|b,!c      comma = AND, bar = OR (here: a or b is set, and c is not)
#   line  #*name        repeat the line for each item of a repeatable option
#                       (%{item}, or %{k} and %{v} for KEY=VALUE items)
tk_render() {
  local line cond keep items item
  local re_cond='^(.*[^[:space:]])?[[:space:]]*#\?([!A-Za-z0-9_.,|-]+)[[:space:]]*$'
  local re_each='^(.*[^[:space:]])?[[:space:]]*#\*([A-Za-z0-9_-]+)[[:space:]]*$'
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    if [[ $line =~ $re_cond ]]; then
      line="${BASH_REMATCH[1]}"; cond="${BASH_REMATCH[2]}"; keep=1
      tk__cond "$cond" || keep=0
      [ "$keep" = 1 ] || continue
    fi
    if [[ $line =~ $re_each ]]; then
      line="${BASH_REMATCH[1]}"
      items="$(tk_value "${BASH_REMATCH[2]}")"
      [ -z "$items" ] && continue
      while IFS= read -r item; do
        [ -z "$item" ] && continue
        TK_ITEM="$item"; TK_ITEM_K="${item%%=*}"; TK_ITEM_V="${item#*=}"
        tk__subst "$line" || exit $?
      done <<TK_EACH
${items}
TK_EACH
      continue
    fi
    tk__subst "$line" || exit $?
  done <<TK_TEMPLATE
$1
TK_TEMPLATE
}

# tk_apply TEMPLATE  : render and "kubectl apply" into the selected namespace.
# tk_capply TEMPLATE : same, for cluster-scoped or self-namespaced manifests.
tk_apply()  { tk__apply 1 "$1"; }
tk_capply() { tk__apply 0 "$1"; }
tk__apply() {
  local nsd="$1" mf
  tk_tmpfile manifest; mf="${TK_TMPFILE}.yaml"
  tk_render "$2" > "$mf"
  tk_banner "Apply manifest ($(grep -c '^kind:' "$mf") resource(s): $(awk '/^kind:/ {printf "%s%s", s, $2; s=", "}' "$mf"))" "$nsd" 0
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    cat "$mf"
    tk__kube_exec "$nsd" 0 1 apply -f "$mf" --field-manager=k8s-platform-toolkit --dry-run=server >&2
    tk_note "DRY RUN: the API server checked the manifest. Nothing was changed."
    rm -f "$mf"
    return 0
  fi
  [ "${OPT_DEBUG:-}" = true ] && cat "$mf" >&2
  tk__kube_exec "$nsd" 2 1 apply -f "$mf" --field-manager=k8s-platform-toolkit
  rm -f "$mf"
}
# tk_delete_rendered TEMPLATE : delete what the template describes (confirmed).
tk_delete_rendered()  { tk__delete_rendered 1 "$1"; }
tk_cdelete_rendered() { tk__delete_rendered 0 "$1"; }
tk__delete_rendered() {
  local nsd="$1" mf
  tk_tmpfile manifest; mf="${TK_TMPFILE}.yaml"
  tk_render "$2" > "$mf"
  tk__mutate "$nsd" 1 server "Delete $(awk '/^kind:/ {printf "%s%s", s, $2; s=", "}' "$mf")" delete -f "$mf" --ignore-not-found
  rm -f "$mf"
}
# tk_render_to FILE TEMPLATE : write a rendered template to a file (no cluster).
tk_render_to() { tk_render "$2" > "$1"; }

# --- Waiting -----------------------------------------------------------------------
tk__wait() { # NSD ARGS...
  local nsd="$1"; shift
  tk__kube_exec "$nsd" 2 0 "$@" "--timeout=${OPT_TIMEOUT:-300}s"
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    case "$TK_ERR" in
      *"timed out"*|*"exceeded its progress deadline"*)
        tk_note "HINT: still not ready after ${OPT_TIMEOUT:-300}s. Use the diagnose-* scripts to find out why."
        exit "$E_TIMEOUT" ;;
    esac
    tk_kube_hint "$TK_CLASS"
    exit "$TK_CLASS"
  fi
}
tk_wait()          { tk__wait 1 wait "$@"; }
tk_cwait()         { tk__wait 0 wait "$@"; }
tk_rollout_wait()  { tk__wait 1 rollout status "$@"; }

# --- Inventory of what the toolkit created ---------------------------------------
tk_inventory_file() {
  local ctx; ctx="$(tk_context_name | tr -c 'A-Za-z0-9._-' '_')"
  printf '%s/output/inventory/%s.tsv' "$TK_ROOT" "$ctx"
}
tk_inventory_add() { # KIND NAMESPACE NAME
  local f; f="$(tk_inventory_file)"
  [ "${OPT_DRY_RUN:-}" = true ] && return 0
  mkdir -p "$(dirname "$f")" 2>/dev/null || return 0
  printf '%s\t%s\t%s\t%s\t%s\n' "$(tk_now_iso)" "${TK_DEMO:-manual}" "$1" "$2" "$3" >> "$f"
}

# --- Probes used by task steps ------------------------------------------------------
# tk_ok TYPE ARGS... : true when the quiet probe succeeds ("has TOOL" checks PATH).
tk_ok() {
  if [ "$1" = has ]; then tk_has "$2"; return $?; fi
  tk_probe "$@" >/dev/null
  [ "$TK_RC" -eq 0 ]
}
# tk_get TYPE ARGS... : print the probe's stdout; stops the script on failure.
# Use as: value="$(tk_get k get ...)" || exit $?
tk_get() {
  local f
  tk_tmpfile get; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    tk_kube_hint "$TK_CLASS"
    exit "$TK_CLASS"
  fi
  tk_trim "$(cat "$f")"
}
# tk_get_try TYPE ARGS... : like tk_get, but prints nothing when the probe fails.
tk_get_try() {
  local f
  tk_tmpfile get; f="$TK_TMPFILE"
  tk_probe "$@" > "$f"
  [ "$TK_RC" -eq 0 ] && tk_trim "$(cat "$f")"
  return 0
}

# --- Create-or-update ----------------------------------------------------------------
# tk_ensure DESCRIPTION KUBECTL-CREATE-ARGS... : build the object with
# "kubectl create --dry-run=client -o yaml" and send it with "kubectl apply",
# so that running the script twice is safe. The generated manifest can hold
# Secret data, so it lives in a private temporary file that is removed at once.
# A namespace that exists already is left exactly as it is: applying a bare
# namespace over it would take away labels that create-namespace (or a person)
# put there on purpose, such as the sidecar-injection or Pod Security labels.
tk_ensure()  { tk__ensure 1 "$@"; }
tk_censure() { tk__ensure 0 "$@"; }
tk__ensure() {
  local nsd="$1" desc="$2" mf
  shift 2
  if [ "${1:-}" = namespace ] && [ -n "${2:-}" ] && tk_ok k get namespace "$2" -o name; then
    tk_banner "$desc" "$nsd" 0
    tk_note "Namespace ${2} exists already. It was left as it is (its labels and annotations are not touched)."
    return 0
  fi
  tk_tmpfile ensure; mf="${TK_TMPFILE}.yaml"
  ( umask 077; : > "$mf" )
  tk__kube_exec "$nsd" 0 1 create "$@" --dry-run=client -o yaml > "$mf"
  tk_banner "$desc" "$nsd" 0
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk__kube_exec "$nsd" 0 1 apply -f "$mf" --field-manager=k8s-platform-toolkit --dry-run=server
    tk_note "DRY RUN: the API server checked the request. Nothing was changed."
  else
    tk__kube_exec "$nsd" 2 1 apply -f "$mf" --field-manager=k8s-platform-toolkit
    tk_note "Done: ${desc}"
  fi
  rm -f "$mf"
}
