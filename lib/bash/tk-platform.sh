#!/usr/bin/env bash
# =============================================================================
# tk-platform.sh - helpers for the platform components:
#   istioctl queries, Keycloak administration (through the helper script inside
#   the Keycloak pod), PostgreSQL (psql inside the database pod) and Prometheus
#   queries (through the API server, or a direct address).
#
# Rules kept by every function here:
#   * secrets travel on standard input or in private temporary files, never on
#     a command line and never into logs;
#   * read functions never abort: they set TK_RC / TK_ERR / TK_CLASS so that
#     checks can tell "could not look" from "looked and it is broken";
#   * changing functions show a PREVIEW in --dry-run (Keycloak and psql have no
#     real dry run) and say so.
#
# Test seams (used by the automated tests only): TK_TEST_PEXEC, TK_TEST_KC_HELPER
# and TK_TEST_PSQL name a local program that stands in for the pod or the tool in it.
# =============================================================================

# tk__pexec NS TARGET CONTAINER INFILE COMMAND... : kubectl exec into a workload.
# INFILE (may be empty) is sent as standard input. Never aborts.
tk__pexec() {
  local ns="$1" target="$2" container="$3" infile="$4" errf
  local cflag=()
  shift 4
  tk_tmpfile pexec; errf="$TK_TMPFILE"
  if [ -n "${TK_TEST_PEXEC:-}" ]; then
    # Automated tests only: a local program plays the part of the pod.
    "$TK_TEST_PEXEC" "$ns" "$target" "${container:--}" "$@" < "${infile:-/dev/null}" 2> "$errf"; TK_RC=$?
    TK_ERR="$(cat "$errf")"
    [ "$TK_RC" -ne 0 ] && TK_CLASS="$E_HEALTH"
    return 0
  fi
  [ -n "$container" ] && cflag=("--container=${container}")
  if [ -n "$infile" ]; then
    tk__kcmd 0 2 exec "--namespace=${ns}" --stdin "$target" ${cflag[@]+"${cflag[@]}"} -- "$@"
    tk_debug "run: ${TK_CMD[*]} (standard input from a private file)"
    "${TK_CMD[@]}" < "$infile" 2> "$errf"; TK_RC=$?
  else
    tk__kcmd 0 2 exec "--namespace=${ns}" "$target" ${cflag[@]+"${cflag[@]}"} -- "$@"
    tk_debug "run: ${TK_CMD[*]}"
    "${TK_CMD[@]}" < /dev/null 2> "$errf"; TK_RC=$?
  fi
  TK_ERR="$(grep -v '^Defaulted container' "$errf" || true)"
  if [ "$TK_RC" -ne 0 ]; then
    case "$TK_ERR" in
      *"command terminated with exit code"*) TK_CLASS="$E_HEALTH" ;;
      *) TK_CLASS="$(tk_kube_classify "$TK_ERR")"; [ "$TK_RC" -eq 127 ] && TK_CLASS="$E_DEP" ;;
    esac
  fi
  return 0
}

# tk__platform_fail WHAT : print the stored error with a hint and exit.
tk__platform_fail() {
  [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
  case "$TK_CLASS" in
    "$E_AUTH") tk_note "HINT: ${1} refused the sign-in. Check the administrator Secret and run the matching check-*-admin-access script." ;;
    "$E_NOTFOUND") tk_note "HINT: ${1}: nothing with that name was found. Check the names, the realm or database, and the --namespace." ;;
    "$E_HEALTH"|"$E_GENERAL") tk_note "HINT: ${1} reported an error. Read the message above; the component's logs usually say more." ;;
    *) tk_kube_hint "$TK_CLASS" ;;
  esac
  exit "$TK_CLASS"
}

# tk__secret_to_file FILE SECRETREF KEY PROMPT : put a secret value into a
# private temporary file (path in TK_TMPFILE). Source: FILE, else the
# Kubernetes Secret SECRETREF (NAMESPACE/NAME) key KEY, else a hidden prompt.
tk__secret_to_file() {
  local file="$1" ref="$2" key="$3" prompt="$4" out tf v
  tk_tmpfile secret; out="$TK_TMPFILE"
  : > "$out"; chmod 600 "$out"
  if [ -n "$file" ]; then
    tk_secret_from_file "$file" > "$out"
  elif [ -n "$ref" ]; then
    case "$ref" in */*) ;; *) tk_die "$E_ARGS" "A Secret reference must look like NAMESPACE/NAME (got '${ref}')." ;; esac
    [ -n "$key" ] || tk_die "$E_ARGS" "A key inside the Secret is required."
    tk_tmpfile tpl; tf="$TK_TMPFILE"
    printf '{{with index .data "%s"}}{{. | base64decode}}{{end}}' "$key" > "$tf"
    tk__kube_exec 0 0 0 get secret "${ref#*/}" "--namespace=${ref%%/*}" -o "go-template-file=${tf}" > "$out"
    if [ "$TK_RC" -ne 0 ]; then
      [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
      tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
    fi
    [ -s "$out" ] || tk_die "$E_NOTFOUND" "Secret ${ref} has no key '${key}' (or the value is empty)."
  else
    v="$(tk_secret_value "" "$prompt")" || exit $?
    printf '%s' "$v" > "$out"; v=""
  fi
  TK_TMPFILE="$out"
}

# --- istioctl ---------------------------------------------------------------------
# tk_ic ARGS... : istioctl with the selected kubeconfig and context. Read-only
# use; never aborts (probe function).
tk_ic() {
  local errf
  if ! tk_has istioctl; then
    TK_ERR="istioctl: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127
  fi
  TK_CMD=(istioctl)
  [ -n "${OPT_KUBECONFIG:-}" ] && TK_CMD[${#TK_CMD[@]}]="--kubeconfig=${OPT_KUBECONFIG}"
  [ -n "${OPT_CONTEXT:-}" ] && TK_CMD[${#TK_CMD[@]}]="--context=${OPT_CONTEXT}"
  TK_CMD[${#TK_CMD[@]}]="--istioNamespace=$(tk_cfg ISTIO_NAMESPACE istio-system)"
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
  tk_tmpfile ic; errf="$TK_TMPFILE"
  tk_debug "run: ${TK_CMD[*]}"
  "${TK_CMD[@]}" 2> "$errf"; TK_RC=$?
  TK_ERR="$(cat "$errf")"
  [ "$TK_RC" -ne 0 ] && TK_CLASS="$(tk_kube_classify "$TK_ERR")"
  return "$TK_RC"
}

# --- Keycloak -----------------------------------------------------------------------
# tk__kc_exec NS INFILE HELPER-ARGS... : run the administration helper that the
# Keycloak chart mounts into the pod (/opt/toolkit/bin/kc-admin.sh). The helper
# signs in with the administrator Secret mounted in the pod, so no credential
# leaves the cluster. Helper exit codes: 10 sign-in refused, 6 not found, 2 usage.
tk__kc_exec() {
  local ns="$1" infile="$2" errf
  shift 2
  if [ -n "${TK_TEST_KC_HELPER:-}" ]; then
    tk_tmpfile kc; errf="$TK_TMPFILE"
    if [ -n "$infile" ]; then "$TK_TEST_KC_HELPER" "$@" < "$infile" 2> "$errf"; TK_RC=$?
    else "$TK_TEST_KC_HELPER" "$@" < /dev/null 2> "$errf"; TK_RC=$?; fi
    TK_ERR="$(cat "$errf")"; TK_CLASS="$E_HEALTH"
  else
    tk__pexec "$ns" "$(tk_cfg KEYCLOAK_WORKLOAD statefulset/keycloak)" keycloak "$infile" /opt/toolkit/bin/kc-admin.sh "$@"
  fi
  if [ "$TK_RC" -ne 0 ] && [ "$TK_CLASS" = "$E_HEALTH" ]; then
    case "$TK_RC" in
      10) TK_CLASS="$E_AUTH" ;;
      6) TK_CLASS="$E_NOTFOUND" ;;
      2) TK_CLASS="$E_ARGS" ;;
      *) case "$TK_ERR" in
           *"not found"*|*"Not Found"*|*"404"*) TK_CLASS="$E_NOTFOUND" ;;
           *"409"*|*"Conflict"*|*"already exists"*) TK_CLASS="$E_CONFLICT" ;;
           *"401"*|*"Unauthorized"*|*"invalid_grant"*) TK_CLASS="$E_AUTH" ;;
           *"403"*|*"Forbidden"*) TK_CLASS="$E_PERM" ;;
           *) TK_CLASS="$E_GENERAL" ;;
         esac ;;
    esac
  fi
  return 0
}
# tk_kc NS KCADM-ARGS... : read from Keycloak (probe function; never aborts).
tk_kc() {
  local ns="$1"; shift
  tk__kc_exec "$ns" "" "$@"
  return "$TK_RC"
}
# tk_kc_table NS FIELDS KCADM-GET-ARGS... : "kcadm get" as TAB-separated rows.
tk_kc_table() {
  local ns="$1" fields="$2" tf
  shift 2
  tk_tmpfile kct; tf="$TK_TMPFILE"
  tk__kc_exec "$ns" "" get "$@" --fields "$fields" --format csv --noquotes > "$tf"
  [ "$TK_RC" -eq 0 ] && tr ',' '\t' < "$tf"
  return "$TK_RC"
}
# tk_kc_run NS KCADM-ARGS... : change something in Keycloak (verb kc-run).
tk_kc_run() {
  local ns="$1"; shift
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:"
    tk_note "  kcadm.sh $*"
    return 0
  fi
  tk__kc_exec "$ns" "" "$@"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail Keycloak
  [ -n "$TK_ERR" ] && tk_debug "keycloak: ${TK_ERR}"
  return 0
}
# tk_kc_secret NS FILE SECRETREF KEY HELPER-ARGS... : send a secret value to the
# helper on standard input (verb kc-secret), for "set-password REALM USER" and
# "set-client-secret REALM CLIENT".
tk_kc_secret() {
  local ns="$1" file="$2" ref="$3" key="$4" sf
  shift 4
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:"
    tk_note "  kc-admin.sh $*   (the secret value is sent on standard input and never shown)"
    return 0
  fi
  tk__secret_to_file "$file" "$ref" "$key" "New secret value"; sf="$TK_TMPFILE"
  tk__kc_exec "$ns" "$sf" "$@"
  : > "$sf"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail Keycloak
  return 0
}
# tk_kc_file NS FILE KCADM-ARGS... : send a local file (JSON) to kcadm on
# standard input (verb kc-file); the kcadm arguments must contain "-f -".
tk_kc_file() {
  local ns="$1" file="$2"
  shift 2
  [ -f "$file" ] || tk_die "$E_NOTFOUND" "File not found: ${file}"
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (Keycloak has no dry run; nothing was changed). Would run in the Keycloak pod:"
    tk_note "  kcadm.sh $*   (with ${file} as input)"
    return 0
  fi
  tk__kc_exec "$ns" "$file" "$@"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail Keycloak
  return 0
}

# --- PostgreSQL ------------------------------------------------------------------------
# tk__pg_exec NS DB SQLFILE [NAME=VALUE...] : run SQL with psql inside the
# database pod (local socket, no password needed there). The SQL travels on
# standard input; NAME=VALUE pairs become psql variables, used in SQL as
# :"name" (identifier) or :'name' (text) so that psql does the quoting.
tk__pg_exec() {
  local ns="$1" db="$2" sqlf="$3" errf a
  shift 3
  local cmd=(psql -X -q "--username=$(tk_cfg POSTGRES_ADMIN_USER postgres)" "--dbname=${db}" -v ON_ERROR_STOP=1)
  for a in "$@"; do cmd[${#cmd[@]}]="-v"; cmd[${#cmd[@]}]="$a"; done
  cmd[${#cmd[@]}]="-f"; cmd[${#cmd[@]}]="-"
  if [ -n "${TK_TEST_PSQL:-}" ]; then
    tk_tmpfile pg; errf="$TK_TMPFILE"
    "$TK_TEST_PSQL" "${cmd[@]:1}" < "$sqlf" 2> "$errf"; TK_RC=$?
    TK_ERR="$(cat "$errf")"; TK_CLASS="$E_HEALTH"
  else
    tk__pexec "$ns" "$(tk_cfg POSTGRES_WORKLOAD statefulset/postgresql)" postgresql "$sqlf" "${cmd[@]}"
  fi
  if [ "$TK_RC" -ne 0 ] && [ "$TK_CLASS" = "$E_HEALTH" ]; then
    case "$TK_ERR" in
      *"does not exist"*) TK_CLASS="$E_NOTFOUND" ;;
      *"already exists"*) TK_CLASS="$E_CONFLICT" ;;
      *"permission denied"*|*"must be owner"*|*"must be superuser"*) TK_CLASS="$E_PERM" ;;
      *"password authentication failed"*|*"authentication failed"*) TK_CLASS="$E_AUTH" ;;
      *"could not connect"*|*"Connection refused"*|*"No such file or directory"*|*"the database system is starting up"*) TK_CLASS="$E_HEALTH" ;;
      *) TK_CLASS="$E_GENERAL" ;;
    esac
  fi
  return 0
}
# tk__pg_sqlfile SQL : write the psql preamble and SQL into a private file (TK_TMPFILE).
tk__pg_sqlfile() {
  local out
  tk_tmpfile sql; out="$TK_TMPFILE"
  {
    printf '%s\n' '\pset tuples_only on' '\pset format unaligned' "\\pset fieldsep '\\t'"
    printf "SET statement_timeout = '%ss';\n" "$(tk_cfg REQUEST_TIMEOUT 30)"
    printf '%s\n' "$1"
  } > "$out"
  chmod 600 "$out"
  TK_TMPFILE="$out"
}
# tk_pg NS DB SQL [NAME=VALUE...] : read with SQL (probe function); TAB-separated rows.
tk_pg() {
  local ns="$1" db="$2" sql="$3" sf
  shift 3
  tk__pg_sqlfile "$sql"; sf="$TK_TMPFILE"
  tk__pg_exec "$ns" "$db" "$sf" "$@"
  return "$TK_RC"
}
# tk_pg_run NS DB SQL [NAME=VALUE...] : change something with SQL (verb pg-run).
tk_pg_run() {
  local ns="$1" db="$2" sql="$3" sf
  shift 3
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (psql has no dry run; nothing was changed). Would run in database '${db}':"
    tk_note "  ${sql}"
    [ $# -gt 0 ] && tk_note "  with: $*"
    return 0
  fi
  tk__pg_sqlfile "$sql"; sf="$TK_TMPFILE"
  tk__pg_exec "$ns" "$db" "$sf" "$@"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail PostgreSQL
  return 0
}
# tk_pg_password NS ROLE FILE SECRETREF KEY : set the password of a database
# role (verb pg-password). The value is read from FILE, a Kubernetes Secret or
# a hidden prompt and reaches psql on standard input only.
tk_pg_password() {
  local ns="$1" role="$2" file="$3" ref="$4" key="$5" sf pw out
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (psql has no dry run; nothing was changed). Would run:"
    tk_note "  ALTER ROLE \"${role}\" PASSWORD '***'"
    return 0
  fi
  tk__secret_to_file "$file" "$ref" "$key" "New password for database role ${role}"; sf="$TK_TMPFILE"
  pw="$(cat "$sf")"; : > "$sf"
  case "$pw" in *"$TK_NL"*) tk_die "$E_ARGS" "The password must be a single line." ;; esac
  tk_tmpfile sql; out="$TK_TMPFILE"
  : > "$out"; chmod 600 "$out"
  # Inside a SQL string only the single quote needs doubling (standard_conforming_strings).
  printf 'ALTER ROLE :"role" PASSWORD '"'"'%s'"'"';\n' "${pw//\'/\'\'}" > "$out"
  pw=""
  tk__pg_exec "$ns" postgres "$out" "role=${role}"
  : > "$out"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail PostgreSQL
  return 0
}

# --- Prometheus ---------------------------------------------------------------------------
tk__urlencode() {
  local s="$1" i c out=""
  local LC_ALL=C
  for ((i = 0; i < ${#s}; i++)); do
    c="${s:i:1}"
    case "$c" in
      [a-zA-Z0-9.~_-]) out="${out}${c}" ;;
      *) out="${out}$(printf '%%%02X' "'$c")" ;;
    esac
  done
  printf '%s' "$out"
}
# tk__prom_raw PATH : JSON from the Prometheus HTTP API. PATH starts with
# /api/v1/ and is already URL-encoded. Uses --prometheus-url / PROMETHEUS_URL
# when set, else the API server's service proxy (needs the "services/proxy"
# permission in the monitoring namespace).
tk__prom_raw() {
  local path="$1" url ns svc errf bodyf code
  url="${OPT_PROMETHEUS_URL:-$(tk_cfg PROMETHEUS_URL)}"
  if [ -n "$url" ]; then
    if ! tk_has curl; then TK_ERR="curl: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 0; fi
    tk_tmpfile prom; errf="$TK_TMPFILE"
    tk_tmpfile promb; bodyf="$TK_TMPFILE"
    tk_debug "run: curl ${url%/}${path}"
    code="$(curl --silent --show-error --max-time "$(tk_cfg REQUEST_TIMEOUT 30)" --output "$bodyf" --write-out '%{http_code}' "${url%/}${path}" 2> "$errf")"; TK_RC=$?
    TK_ERR="$(cat "$errf")"
    if [ "$TK_RC" -ne 0 ]; then
      TK_CLASS="$E_NETWORK"
    else
      case "$code" in
        2??) cat "$bodyf" ;;
        *)
          # Prometheus explains a refused query in a JSON body; pass it on.
          if grep -q '"status" *: *"error"' "$bodyf" 2>/dev/null; then cat "$bodyf"
          else TK_RC=1; TK_CLASS="$E_NETWORK"; TK_ERR="Prometheus at ${url} answered HTTP ${code}."; fi ;;
      esac
    fi
  else
    ns="$(tk_cfg MONITORING_NAMESPACE monitoring)"; svc="$(tk_cfg PROMETHEUS_SERVICE prometheus-operated:9090)"
    tk__kube_exec 0 0 0 get "--raw=/api/v1/namespaces/${ns}/services/${svc}/proxy${path}"
  fi
  return 0
}
# tk__prom_jq PATH FILTER : fetch and convert with jq. A Prometheus error
# answer becomes a failure with its message.
tk__prom_jq() {
  local path="$1" filter="$2" tf
  if ! tk_has jq; then TK_ERR="jq: command not found (needed to read Prometheus answers)"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tk_tmpfile promj; tf="$TK_TMPFILE"
  tk__prom_raw "$path" > "$tf"
  [ "$TK_RC" -eq 0 ] || return "$TK_RC"
  if [ "$(jq -r '.status // "error"' "$tf" 2>/dev/null)" != success ]; then
    TK_ERR="Prometheus answered with an error: $(jq -r '.error // "unreadable answer"' "$tf" 2>/dev/null)"
    TK_CLASS="$E_GENERAL"; TK_RC=1; return 1
  fi
  jq -r "$filter" "$tf"
  return 0
}
# tk_prom QUERY : instant query; rows "labels<TAB>value". No rows = no data.
tk_prom() {
  tk__prom_jq "/api/v1/query?query=$(tk__urlencode "$1")" \
    '.data.result[] | [((.metric | to_entries | map(.key + "=" + .value) | join(",")) | if . == "" then "(no labels)" else . end), (.value[1] // "")] | @tsv'
}
# tk_prom_value QUERY : the value of the first sample (empty when no data).
tk_prom_value() {
  tk__prom_jq "/api/v1/query?query=$(tk__urlencode "$1")" '(.data.result[0].value[1]) // empty'
}
# tk_prom_targets [HEALTH] : scrape targets: pool, namespace, pod or instance,
# health, last error. HEALTH (up, down, unknown) keeps only those targets.
tk_prom_targets() {
  local want="${1:-}"
  case "$want" in ''|up|down|unknown) ;; *) TK_ERR="Library error: unknown target health ${want}"; TK_RC=1; return 1 ;; esac
  tk__prom_jq "/api/v1/targets?state=active" \
    '.data.activeTargets[] | select("'"$want"'" == "" or .health == "'"$want"'") | [.scrapePool, (.labels.namespace // "-"), (.labels.pod // .labels.instance // "-"), .health, ((.lastError // "") | if . == "" then "-" else . end)] | @tsv'
}
# tk_prom_range QUERY SINCE STEP : range query over the last SINCE (90, 15m,
# 1h) with one sample every STEP; rows "labels<TAB>time<TAB>value".
tk_prom_range() {
  local q="$1" since step end start
  since="$(tk_seconds "${2:-1h}")" || { TK_ERR="Not a duration: ${2}"; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; }
  step="$(tk_seconds "${3:-60}")" || { TK_ERR="Not a duration: ${3}"; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; }
  [ "$step" -ge 1 ] || step=1
  if [ $((since / step)) -gt 11000 ]; then TK_ERR="Too many samples: ${since}s / ${step}s. Prometheus allows 11000 per series; use a larger --step."; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; fi
  end="$(tk_now_epoch)"; start=$((end - since))
  tk__prom_jq "/api/v1/query_range?query=$(tk__urlencode "$q")&start=${start}&end=${end}&step=${step}" \
    '.data.result[] | ((.metric | to_entries | map(.key + "=" + .value) | join(",")) | if . == "" then "(no labels)" else . end) as $l | .values[] | [$l, (.[0] | floor | todate), .[1]] | @tsv'
}
# tk_prom_rules : alerting and recording rules: group, name, type, state, health.
tk_prom_rules() {
  tk__prom_jq "/api/v1/rules" \
    '.data.groups[] | .name as $g | .rules[] | [$g, .name, .type, (.state // "-"), (.health // "-")] | @tsv'
}
# tk_prom_alerts : alerts that are pending or firing: name, severity, state, summary.
tk_prom_alerts() {
  tk__prom_jq "/api/v1/alerts" \
    '.data.alerts[] | [.labels.alertname, (.labels.severity // "-"), .state, (.annotations.summary // "-")] | @tsv'
}
# tk_prom_label_values LABEL : every value of a label.
tk_prom_label_values() {
  tk__prom_jq "/api/v1/label/$(tk__urlencode "$1")/values" '.data[]'
}
# tk_prom_ready : succeeds when Prometheus answers its readiness address.
tk_prom_ready() {
  tk__prom_raw "/-/ready"
  return "$TK_RC"
}

# --- Istio routing checks -------------------------------------------------------------
# Go-templates shared by the routing checks (one TAB-separated row per item).
TK_TPL_VS_HOSTS='{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{$hosts := .spec.hosts}}{{if .spec.gateways}}{{range .spec.gateways}}{{$g := .}}{{range $hosts}}{{$g}}{{"\t"}}{{$ns}}{{"\t"}}{{.}}{{"\t"}}{{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}{{else}}{{range $hosts}}mesh{{"\t"}}{{$ns}}{{"\t"}}{{.}}{{"\t"}}{{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}{{end}}'
TK_TPL_GW_HOSTS='{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{range .spec.servers}}{{range .hosts}}{{$ns}}/{{$n}}{{"\t"}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}'
TK_TPL_VS_DESTS='{{range .items}}{{$ns := .metadata.namespace}}{{$n := .metadata.name}}{{range .spec.http}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{range .spec.tcp}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{range .spec.tls}}{{range .route}}{{$ns}}{{"\t"}}{{$n}}{{"\t"}}{{.destination.host}}{{"\n"}}{{end}}{{end}}{{end}}'

# tk__tpl_rows TEMPLATE KUBECTL-GET-ARGS... : rows of a go-template into TK_ROWS_FILE.
tk__tpl_rows() {
  local tf
  tk_tmpfile tpl; tf="$TK_TMPFILE"
  printf '%s' "$1" > "$tf"; shift
  TK_ROWS_FILE="${tf}.rows"
  tk__kube_exec 0 0 0 get "$@" -o "go-template-file=${tf}" > "$TK_ROWS_FILE"
  return "$TK_RC"
}
# tk__vs_scope : kubectl arguments that select the VirtualServices to check
# (--all-namespaces, or the selected namespace).
tk__vs_scope() {
  if [ "${OPT_ALL_NAMESPACES:-}" = true ] || [ -z "${OPT_NAMESPACE:-}" ]; then printf '%s' "--all-namespaces"; else printf '%s' "--namespace=${OPT_NAMESPACE}"; fi
}
# tk_route_conflicts : one line for every host that more than one
# VirtualService claims on the same gateway (or inside the mesh).
tk_route_conflicts() {
  tk__tpl_rows "$TK_TPL_VS_HOSTS" virtualservices.networking.istio.io --all-namespaces || return "$TK_RC"
  awk -F '\t' '
    { g = $1; if (g != "mesh" && g !~ /\//) g = $2 "/" g
      k = g "\t" $3; if (seen[k "\t" $4]++) next
      n[k]++; who[k] = (who[k] == "" ? $4 : who[k] ", " $4) }
    END { for (k in n) if (n[k] > 1) { split(k, p, "\t")
            printf "host %s on %s is claimed by %d VirtualServices: %s\n", p[2], (p[1] == "mesh" ? "the mesh (no gateway)" : "gateway " p[1]), n[k], who[k] } }
  ' "$TK_ROWS_FILE" | LC_ALL=C sort
  return 0
}
# tk_route_gateway_problems : VirtualServices whose gateway does not exist, or
# whose host the gateway does not serve.
tk_route_gateway_problems() {
  local vs
  tk__tpl_rows "$TK_TPL_VS_HOSTS" virtualservices.networking.istio.io "$(tk__vs_scope)" || return "$TK_RC"
  vs="$TK_ROWS_FILE"
  tk__tpl_rows "$TK_TPL_GW_HOSTS" gateways.networking.istio.io --all-namespaces || return "$TK_RC"
  awk -F '\t' '
    FNR == NR { h = $2; sub(/^[^\/]*\//, "", h); gw[$1] = 1; hosts[$1] = (hosts[$1] == "" ? h : hosts[$1] "," h); next }
    $1 == "mesh" { next }
    { g = $1; if (g !~ /\//) g = $2 "/" g
      if (!(g in gw)) { if (!miss[$4 "\t" g]++) printf "VirtualService %s: gateway %s does not exist\n", $4, g; next }
      n = split(hosts[g], hl, ","); ok = 0
      for (i = 1; i <= n; i++) {
        gh = hl[i]
        if (gh == "*" || gh == $3) ok = 1
        else if (substr(gh, 1, 2) == "*." && length($3) > length(gh) - 1 && substr($3, length($3) - length(gh) + 2) == substr(gh, 2)) ok = 1
      }
      if (!ok) printf "VirtualService %s: host %s is not served by gateway %s (it serves: %s)\n", $4, $3, g, hosts[g] }
  ' "$TK_ROWS_FILE" "$vs" | LC_ALL=C sort
  return 0
}
# tk_route_backend_problems : route destinations that name a Service which
# does not exist or has no ready endpoint.
tk_route_backend_problems() {
  local rows ns name host sns sname n domain
  domain="$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local)"
  tk__tpl_rows "$TK_TPL_VS_DESTS" virtualservices.networking.istio.io "$(tk__vs_scope)" || return "$TK_RC"
  rows="$TK_ROWS_FILE"
  LC_ALL=C sort -u "$rows" > "${rows}.u"
  while IFS="$TK_TAB" read -r ns name host; do
    [ -n "$host" ] || continue
    case "$host" in
      *".svc.${domain}"|*.svc) sname="${host%%.*}"; sns="${host#*.}"; sns="${sns%%.*}" ;;
      *.*.*) printf 'VirtualService %s/%s: destination %s is outside the cluster (not checked; needs a ServiceEntry when outbound traffic is restricted)\n' "$ns" "$name" "$host"; continue ;;
      *.*) sname="${host%%.*}"; sns="${host#*.}" ;;
      *) sname="$host"; sns="$ns" ;;
    esac
    tk__kube_exec 0 0 0 get service "$sname" "--namespace=${sns}" -o name > /dev/null
    if [ "$TK_RC" -ne 0 ]; then
      if [ "$TK_CLASS" = "$E_NOTFOUND" ]; then
        printf 'VirtualService %s/%s: Service %s does not exist in namespace %s\n' "$ns" "$name" "$sname" "$sns"; TK_RC=0; continue
      fi
      return "$TK_RC"
    fi
    tk__tpl_rows '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' \
      endpointslices.discovery.k8s.io "--namespace=${sns}" "--selector=kubernetes.io/service-name=${sname}" || return "$TK_RC"
    n="$(grep -c . "$TK_ROWS_FILE" || true)"
    [ "$n" -gt 0 ] || printf 'VirtualService %s/%s: Service %s in namespace %s has no ready endpoint\n' "$ns" "$name" "$sname" "$sns"
  done < "${rows}.u"
  TK_RC=0
  return 0
}
# tk_gateway_address : the external address of the ingress gateway Service
# (load balancer IP or host name). Fails when there is none.
tk_gateway_address() {
  local out
  tk__tpl_rows '{{range .items}}{{range .status.loadBalancer.ingress}}{{or .ip .hostname}}{{"\n"}}{{end}}{{end}}' \
    services "--namespace=$(tk_cfg ISTIO_GATEWAY_NAMESPACE istio-ingress)" "--selector=$(tk_cfg ISTIO_GATEWAY_SELECTOR istio=ingressgateway)" || return "$TK_RC"
  out="$(head -n 1 "$TK_ROWS_FILE")"
  [ -n "$out" ] || { TK_RC=1; TK_CLASS="$E_NOTFOUND"; return 1; }
  printf '%s\n' "$out"
}

# --- Requests and certificates inside the mesh -----------------------------------------
# tk_pod_http NS POD METHOD URL [TOKEN-FILE] [SECONDS] : send one HTTP request
# from inside a pod (curl must exist there) and print the status code. "000"
# means no HTTP answer at all (refused, reset, timed out) - with mutual TLS
# that is what a rejected plain-text caller sees. A bearer token is read from
# TOKEN-FILE and reaches curl on standard input, never on a command line.
tk_pod_http() {
  local ns="$1" pod="$2" method="${3:-GET}" url="$4" tokenf="${5:-}" secs="${6:-10}" hf of out
  tk_tmpfile http; of="$TK_TMPFILE"
  if [ -n "$tokenf" ]; then
    [ -f "$tokenf" ] || { TK_ERR="Token file not found: ${tokenf}"; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; }
    tk_tmpfile hdr; hf="$TK_TMPFILE"; : > "$hf"; chmod 600 "$hf"
    printf 'Authorization: Bearer %s\n' "$(tr -d '\r\n' < "$tokenf")" > "$hf"
    tk__pexec "$ns" "pod/${pod}" "" "$hf" curl --silent --show-error --output /dev/null --max-time "$secs" --request "$method" --header @- --write-out '%{http_code}' "$url" > "$of"
    : > "$hf"
  else
    tk__pexec "$ns" "pod/${pod}" "" "" curl --silent --show-error --output /dev/null --max-time "$secs" --request "$method" --write-out '%{http_code}' "$url" > "$of"
  fi
  out="$(tr -d '\r\n' < "$of")"
  if [ "$TK_RC" -ne 0 ] && [ "$TK_CLASS" = "$E_HEALTH" ]; then
    # curl ran but got no HTTP answer: that is a result, not a failure to look.
    printf '000\n'; TK_RC=0; return 0
  fi
  [ "$TK_RC" -eq 0 ] && printf '%s\n' "${out:-000}"
  return "$TK_RC"
}
# tk_proxy_certs NS POD : the certificates the Istio sidecar of a pod holds,
# asked from Envoy itself. Rows: kind (workload or root), identity, valid
# from, expires, days left. Private keys never leave the proxy.
tk_proxy_certs() {
  local ns="$1" pod="$2" tf
  if ! tk_has jq; then TK_ERR="jq: command not found (needed to read the proxy's certificate list)"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tk_tmpfile certs; tf="$TK_TMPFILE"
  tk__pexec "$ns" "pod/${pod}" istio-proxy "" pilot-agent request GET certs > "$tf"
  [ "$TK_RC" -eq 0 ] || return "$TK_RC"
  jq -r '.certificates[]? | (((.cert_chain // [])[] | ["workload", .]), ((.ca_cert // [])[] | ["root", .])) | [.[0], ((.[1].subject_alt_names // []) | map(.uri // .dns // "") | join(",")), (.[1].valid_from // ""), (.[1].expiration_time // ""), ((.[1].days_until_expiration // "") | tostring)] | @tsv' "$tf"
}
# tk_mtls_effective NS : the mutual TLS mode that applies to a namespace and
# where it comes from. The first word is the mode (STRICT, PERMISSIVE, DISABLE).
tk_mtls_effective() {
  local ns="$1" root row mode name
  local t='{{range .items}}{{if not .spec.selector}}{{with .spec.mtls}}{{.mode}}{{end}}{{"\t"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}'
  root="$(tk_cfg ISTIO_NAMESPACE istio-system)"
  tk__tpl_rows "$t" peerauthentications.security.istio.io "--namespace=${ns}" || return "$TK_RC"
  row="$(awk -F '\t' '$1 != "" && $1 != "UNSET" { print; exit }' "$TK_ROWS_FILE")"
  if [ -n "$row" ]; then
    mode="${row%%"$TK_TAB"*}"; name="${row#*"$TK_TAB"}"
    printf '%s (PeerAuthentication %s/%s)\n' "$mode" "$ns" "$name"; return 0
  fi
  tk__tpl_rows "$t" peerauthentications.security.istio.io "--namespace=${root}" || return "$TK_RC"
  row="$(awk -F '\t' '$1 != "" && $1 != "UNSET" { print; exit }' "$TK_ROWS_FILE")"
  if [ -n "$row" ]; then
    mode="${row%%"$TK_TAB"*}"; name="${row#*"$TK_TAB"}"
    printf '%s (mesh-wide PeerAuthentication %s/%s)\n' "$mode" "$root" "$name"; return 0
  fi
  printf 'PERMISSIVE (Istio default: no PeerAuthentication applies)\n'
}

# --- Certificates with OpenSSL -------------------------------------------------------------
# Private keys are written with owner-only permissions and are never printed.
tk__need_openssl() { tk_has openssl || tk_die "$E_DEP" "Required tool not found on PATH: openssl  (install: https://www.openssl.org/ or your package manager)"; }
tk__private_file() { ( umask 077; : > "$1" ) || tk_die "$E_GENERAL" "Cannot write ${1}"; chmod 600 "$1" 2>/dev/null || true; }
tk__openssl_run() {
  local errf
  tk_tmpfile ossl; errf="$TK_TMPFILE"
  tk_debug "run: openssl $*"
  openssl "$@" > "${errf}.out" 2> "$errf"; TK_RC=$?
  if [ "$TK_RC" -ne 0 ]; then
    cat "$errf" >&2
    tk_die "$E_TLS" "openssl $1 failed (exit ${TK_RC})."
  fi
}
# tk_cert_ca DIR COMMON-NAME DAYS : create a certificate authority (verb cert-ca).
tk_cert_ca() {
  local dir="$1" cn="$2" days="$3" cfg
  tk__need_openssl
  if [ -e "${dir}/ca.key" ] && [ "${OPT_FORCE:-}" != true ]; then
    tk_die "$E_CONFLICT" "A certificate authority already exists in ${dir} (ca.key). A new one would make every certificate signed by the old one untrusted. Use --force to replace it."
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was written): would create ${dir}/ca.key (private key, owner-only) and ${dir}/ca.crt (CN=${cn}, valid ${days} days)."
    return 0
  fi
  mkdir -p "$dir" || tk_die "$E_GENERAL" "Cannot create ${dir}"
  tk_tmpfile cacfg; cfg="$TK_TMPFILE"
  printf '%s\n' '[req]' 'distinguished_name = dn' 'prompt = no' 'x509_extensions = v3_ca' '[dn]' "CN = ${cn}" 'O = Kubernetes Platform Toolkit Demonstration' \
    '[v3_ca]' 'basicConstraints = critical, CA:TRUE, pathlen:0' 'keyUsage = critical, keyCertSign, cRLSign' 'subjectKeyIdentifier = hash' > "$cfg"
  tk__private_file "${dir}/ca.key"
  tk__openssl_run genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out "${dir}/ca.key"
  tk__openssl_run req -x509 -new -key "${dir}/ca.key" -sha256 -days "$days" -config "$cfg" -out "${dir}/ca.crt"
  tk_note "Created ${dir}/ca.crt (public, give it to clients as their trust anchor) and ${dir}/ca.key (PRIVATE, never share or commit it)."
}
# tk_cert_leaf KIND DIR NAME COMMON-NAME DAYS CA-DIR [SAN...] : create a key and a
# certificate signed by the CA in CA-DIR (verb cert-leaf). KIND is server or
# client. Each SAN is one name such as DNS:app.demo.local or IP:10.0.0.1.
# With --expired the certificate's validity ended in the past (for tests).
tk_cert_leaf() {
  local kind="$1" dir="$2" name="$3" cn="$4" days="$5" cadir="$6" sans="" cfg ext eku work item
  shift 6
  for item in "$@"; do [ -n "$item" ] && sans="${sans:+${sans},}${item}"; done
  tk__need_openssl
  [ -f "${cadir}/ca.crt" ] && [ -f "${cadir}/ca.key" ] || tk_die "$E_NOTFOUND" "No certificate authority in ${cadir} (ca.crt and ca.key). Create one with create-demo-ca."
  if [ -e "${dir}/${name}.key" ] && [ "${OPT_FORCE:-}" != true ]; then
    tk_die "$E_CONFLICT" "${dir}/${name}.key already exists. Use --force to replace the key and certificate."
  fi
  case "$kind" in server) eku="serverAuth" ;; client) eku="clientAuth" ;; *) tk_die "$E_GENERAL" "Library error: unknown certificate kind ${kind}" ;; esac
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was written): would create ${dir}/${name}.key, ${dir}/${name}.crt and ${dir}/${name}-fullchain.crt (CN=${cn}, ${eku}, names: ${sans:-none}, signed by ${cadir}/ca.crt)."
    return 0
  fi
  mkdir -p "$dir" || tk_die "$E_GENERAL" "Cannot create ${dir}"
  tk_tmpfile leafcfg; cfg="$TK_TMPFILE"
  printf '%s\n' '[req]' 'distinguished_name = dn' 'prompt = no' '[dn]' "CN = ${cn}" > "$cfg"
  tk_tmpfile leafext; ext="$TK_TMPFILE"
  printf '%s\n' '[v3_leaf]' 'basicConstraints = critical, CA:FALSE' 'keyUsage = critical, digitalSignature, keyEncipherment' "extendedKeyUsage = ${eku}" 'subjectKeyIdentifier = hash' 'authorityKeyIdentifier = keyid' > "$ext"
  [ -n "$sans" ] && printf 'subjectAltName = %s\n' "$sans" >> "$ext"
  tk__private_file "${dir}/${name}.key"
  tk__openssl_run genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "${dir}/${name}.key"
  tk__openssl_run req -new -key "${dir}/${name}.key" -sha256 -config "$cfg" -out "${cfg}.csr"
  if [ "${OPT_EXPIRED:-}" = true ]; then
    # "openssl ca" accepts explicit dates on every OpenSSL version.
    work="${cfg}.ca"; mkdir -p "${work}/new" && : > "${work}/index.txt"
    printf '%s\n' '[ca]' 'default_ca = tk' '[tk]' "database = ${work}/index.txt" "new_certs_dir = ${work}/new" "serial = ${work}/serial" 'default_md = sha256' 'policy = any' 'unique_subject = no' \
      '[any]' 'commonName = supplied' > "${work}/ca.cnf"
    tk__openssl_run ca -batch -config "${work}/ca.cnf" -notext -create_serial -in "${cfg}.csr" -out "${dir}/${name}.crt" \
      -cert "${cadir}/ca.crt" -keyfile "${cadir}/ca.key" -startdate 200101000000Z -enddate 200102000000Z -extfile "$ext" -extensions v3_leaf
    tk_warn "The certificate ${dir}/${name}.crt is EXPIRED on purpose (valid 2020-01-01 to 2020-01-02). Use it only for rejection tests."
  else
    tk__openssl_run x509 -req -in "${cfg}.csr" -CA "${cadir}/ca.crt" -CAkey "${cadir}/ca.key" -CAcreateserial -CAserial "${cfg}.srl" -sha256 -days "$days" -extfile "$ext" -extensions v3_leaf -out "${dir}/${name}.crt"
  fi
  cat "${dir}/${name}.crt" "${cadir}/ca.crt" > "${dir}/${name}-fullchain.crt"
  tk_note "Created ${dir}/${name}.crt, ${dir}/${name}-fullchain.crt (public) and ${dir}/${name}.key (PRIVATE, never share or commit it)."
}
# tk__cert_end_epoch FILE : expiry of a certificate as seconds since 1970.
tk__cert_end_epoch() {
  local end
  end="$(openssl x509 -in "$1" -noout -enddate 2>/dev/null | cut -d= -f2)"
  [ -n "$end" ] || return 1
  date -u -d "$end" +%s 2>/dev/null || date -u -j -f '%b %e %T %Y %Z' "$end" +%s 2>/dev/null
}
# tk_cert_days_left FILE : whole days until the certificate expires (negative when expired).
tk_cert_days_left() {
  local e now
  tk_has openssl || { TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; return 127; }
  [ -f "$1" ] || { TK_ERR="File not found: $1"; TK_CLASS="$E_NOTFOUND"; return 6; }
  e="$(tk__cert_end_epoch "$1")" || { TK_ERR="Cannot read a certificate from $1"; TK_CLASS="$E_TLS"; return 12; }
  now="$(date -u +%s)"
  if [ "$e" -ge "$now" ]; then printf '%s\n' $(( (e - now) / 86400 )); else printf -- '-%s\n' $(( (now - e) / 86400 + 1 )); fi
}
# tk_cert_info FILE : facts about a certificate, as "label<TAB>value" rows.
tk_cert_info() {
  local f="$1" txt
  tk_has openssl || { TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; return 127; }
  [ -f "$f" ] || { TK_ERR="File not found: $f"; TK_CLASS="$E_NOTFOUND"; return 6; }
  txt="$(openssl x509 -in "$f" -noout -text 2>/dev/null)" || { TK_ERR="Cannot read a certificate from $f (PEM expected)"; TK_CLASS="$E_TLS"; return 12; }
  printf 'Subject\t%s\n' "$(openssl x509 -in "$f" -noout -subject -nameopt RFC2253 | sed 's/^subject= *//')"
  printf 'Issuer\t%s\n' "$(openssl x509 -in "$f" -noout -issuer -nameopt RFC2253 | sed 's/^issuer= *//')"
  printf 'Serial number\t%s\n' "$(openssl x509 -in "$f" -noout -serial | cut -d= -f2)"
  printf 'Valid from\t%s\n' "$(openssl x509 -in "$f" -noout -startdate | cut -d= -f2)"
  printf 'Valid until\t%s\n' "$(openssl x509 -in "$f" -noout -enddate | cut -d= -f2)"
  printf 'Days left\t%s\n' "$(tk_cert_days_left "$f")"
  printf 'Names (SAN)\t%s\n' "$(printf '%s\n' "$txt" | awk '/X509v3 Subject Alternative Name/ { getline; gsub(/^[ \t]+/, ""); print; exit }')"
  printf 'Certificate authority\t%s\n' "$(printf '%s\n' "$txt" | awk '/CA:TRUE/ { f = 1 } END { print (f ? "yes" : "no") }')"
  printf 'Usage\t%s\n' "$(printf '%s\n' "$txt" | awk '/X509v3 Extended Key Usage/ { getline; gsub(/^[ \t]+/, ""); print; f = 1; exit } END { if (!f) print "-" }')"
}
# tk_cert_verify CA-FILE CERT-FILE : does the certificate chain up to the CA
# and is it inside its validity period?
tk_cert_verify() {
  local errf
  tk_has openssl || { TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; return 127; }
  tk_tmpfile vfy; errf="$TK_TMPFILE"
  # Further certificates in the file (intermediates) may complete the chain.
  if [ -n "$1" ]; then
    openssl verify -CAfile "$1" -untrusted "$2" "$2" > "${errf}.out" 2> "$errf"; TK_RC=$?
  else
    # No CA given: this computer's default trust store decides.
    openssl verify -untrusted "$2" "$2" > "${errf}.out" 2> "$errf"; TK_RC=$?
  fi
  TK_ERR="$(cat "$errf" "${errf}.out" | grep -v ': OK$' | tr '\n' ' ')"; TK_ERR="${TK_ERR% }"
  if [ "$TK_RC" -eq 0 ]; then printf 'OK\n'; else TK_CLASS="$E_TLS"; fi
  return "$TK_RC"
}
# tk_cert_has_san FILE NAME : succeeds when NAME (a DNS name, IP address or
# URI) is one of the certificate's subject alternative names. Prints the names.
tk_cert_has_san() {
  local f="$1" want="$2" sans item rest hit=1
  tk_has openssl || { TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; return 127; }
  sans="$(openssl x509 -in "$f" -noout -text 2>/dev/null | awk '/X509v3 Subject Alternative Name/ { getline; gsub(/^[ \t]+/, ""); print; exit }')"
  printf '%s\n' "${sans:-(none)}"
  rest="$sans"
  while [ -n "$rest" ]; do
    item="${rest%%,*}"; item="${item# }"
    case "$item" in "DNS:${want}"|"IP Address:${want}"|"URI:${want}") hit=0 ;; esac
    # A wildcard name covers exactly one more label: *.demo.local covers
    # shop.demo.local, but neither demo.local nor a.b.demo.local.
    case "$item" in
      "DNS:*."*)
        case "$want" in
          *".${item#DNS:\*.}") case "${want%".${item#DNS:\*.}"}" in ''|*.*) ;; *) hit=0 ;; esac ;;
        esac ;;
    esac
    case "$rest" in *,*) rest="${rest#*,}" ;; *) rest="" ;; esac
  done
  [ "$hit" -eq 0 ] || TK_CLASS="$E_TLS"
  return "$hit"
}
# tk_p12_keystore OUT CERT KEY CA-FILE ALIAS PASSWORD-FILE : write a PKCS12
# keystore with the key, its certificate and the CA (verb p12-keystore). The
# keystore password comes from a file or a hidden prompt, never an argument.
tk_p12_keystore() {
  local out="$1" cert="$2" key="$3" ca="$4" alias="$5" pwfile="$6" pf
  tk__need_openssl
  [ -e "$out" ] && [ "${OPT_FORCE:-}" != true ] && tk_die "$E_CONFLICT" "${out} already exists. Use --force to replace it."
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was written): would create the PKCS12 keystore ${out} (alias ${alias}) from ${cert} and its key."
    return 0
  fi
  tk__secret_to_file "$pwfile" "" "" "Password for the new keystore"; pf="$TK_TMPFILE"
  tk__private_file "$out"
  tk__openssl_run pkcs12 -export -in "$cert" -inkey "$key" -certfile "$ca" -name "$alias" -out "$out" -passout "file:${pf}"
  : > "$pf"
  tk_note "Created ${out} (contains a PRIVATE key; protect it like the key file)."
}
# tk_p12_truststore OUT CA-FILE ALIAS PASSWORD-FILE : write a PKCS12 trust
# store that Java accepts, with the CA as a trusted certificate (verb
# p12-truststore). Needs keytool from a JDK.
tk_p12_truststore() {
  local out="$1" ca="$2" alias="$3" pwfile="$4" pf
  tk_has keytool || tk_die "$E_DEP" "Required tool not found on PATH: keytool  (it is part of every JDK; install Java 25 and add its bin folder to PATH)"
  [ -e "$out" ] && [ "${OPT_FORCE:-}" != true ] && tk_die "$E_CONFLICT" "${out} already exists. Use --force to replace it."
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was written): would create the PKCS12 trust store ${out} with ${ca} as trusted certificate '${alias}'."
    return 0
  fi
  tk__secret_to_file "$pwfile" "" "" "Password for the new trust store"; pf="$TK_TMPFILE"
  rm -f "$out"
  tk_debug "run: keytool -importcert ... -keystore ${out}"
  keytool -importcert -noprompt -trustcacerts -alias "$alias" -file "$ca" -keystore "$out" -storetype PKCS12 "-storepass:file" "$pf" > /dev/null 2> "${pf}.err"; TK_RC=$?
  : > "$pf"
  if [ "$TK_RC" -ne 0 ]; then cat "${pf}.err" >&2; tk_die "$E_TLS" "keytool failed (exit ${TK_RC})."; fi
  tk_note "Created ${out} (holds only public certificates; the password protects it against tampering)."
}

# tk_tls_secret_rows NS : every TLS Secret of a namespace with the facts of
# its certificate. Rows: secret, days left, valid until, subject, names.
# Only tls.crt (public) is read; tls.key is never requested.
tk_tls_secret_rows() {
  local ns="$1" names n tf cf days end subj san
  if ! tk_has openssl; then TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tk__tpl_rows '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' secrets "--namespace=${ns}" || return "$TK_RC"
  names="$(cat "$TK_ROWS_FILE")"
  tk_tmpfile crt; cf="$TK_TMPFILE"
  for n in $names; do
    tk_tmpfile tpl; tf="$TK_TMPFILE"
    printf '%s' '{{with index .data "tls.crt"}}{{. | base64decode}}{{end}}' > "$tf"
    tk__kube_exec 0 0 0 get secret "$n" "--namespace=${ns}" -o "go-template-file=${tf}" > "$cf"
    [ "$TK_RC" -eq 0 ] || return "$TK_RC"
    if days="$(tk_cert_days_left "$cf" 2>/dev/null)" && [ -n "$days" ]; then
      end="$(openssl x509 -in "$cf" -noout -enddate | cut -d= -f2)"
      subj="$(openssl x509 -in "$cf" -noout -subject -nameopt RFC2253 | sed 's/^subject= *//')"
      san="$(openssl x509 -in "$cf" -noout -text | awk '/X509v3 Subject Alternative Name/ { getline; gsub(/^[ \t]+/, ""); print; exit }')"
      printf '%s\t%s\t%s\t%s\t%s\n' "$n" "$days" "$end" "${subj:--}" "${san:--}"
    else
      printf '%s\t%s\t%s\t%s\t%s\n' "$n" "?" "(no readable certificate in tls.crt)" "-" "-"
    fi
  done
  TK_RC=0
  return 0
}

# tk_secret_copy NAME FROM-NAMESPACE TO-NAMESPACE : copy a Secret to another
# namespace (verb secret-copy). Values travel base64-encoded in a private
# temporary file and are never shown. Used where two namespaces must hold the
# same credential (a client secret for Keycloak and for the application).
tk_secret_copy() {
  local name="$1" from="$2" to="$3" tf mf
  tk_tmpfile tpl; tf="$TK_TMPFILE"
  printf '%s' '{"apiVersion":"v1","kind":"Secret","metadata":{"name":"{{.metadata.name}}","labels":{"app.kubernetes.io/managed-by":"k8s-platform-toolkit","tk.toolkit/copied-from":"'"$from"'"}},"type":"{{.type}}","data":{ {{- $first := true}}{{range $k, $v := .data}}{{if not $first}},{{end}}"{{$k}}":"{{$v}}"{{$first = false}}{{end}} }}' > "$tf"
  tk_tmpfile copy; mf="${TK_TMPFILE}.json"
  ( umask 077; : > "$mf" ) || tk_die "$E_GENERAL" "Cannot write the temporary file."
  tk__kube_exec 0 0 0 get secret "$name" "--namespace=${from}" -o "go-template-file=${tf}" > "$mf"
  if [ "$TK_RC" -ne 0 ]; then
    rm -f "$mf"
    [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
    tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk__kube_exec 0 0 1 apply -f "$mf" "--namespace=${to}" --field-manager=k8s-platform-toolkit --dry-run=server >&2
    rm -f "$mf"
    tk_note "DRY RUN: secret/${name} would be copied from namespace ${from} to ${to} (values hidden)."
    return 0
  fi
  tk__kube_exec 0 0 1 apply -f "$mf" "--namespace=${to}" --field-manager=k8s-platform-toolkit
  rm -f "$mf"
  tk_note "Done: secret/${name} copied from namespace ${from} to ${to} (values hidden)."
}

# tk_pg_dump NS DATABASE OUTFILE : back up one database into a local file
# (verb pg-dump). pg_dump runs inside the database pod; the archive (custom
# format) travels as base64 text, so no "kubectl cp" and no tar are needed.
# Meant for demonstration-sized databases: the whole dump passes through memory.
tk_pg_dump() {
  local ns="$1" db="$2" out="$3" tf
  [ -e "$out" ] && [ "${OPT_FORCE:-}" != true ] && tk_die "$E_CONFLICT" "The file already exists: ${out} (use --force to overwrite it)."
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was read or written): would dump database '${db}' with pg_dump (custom format) into ${out}."
    return 0
  fi
  mkdir -p "$(dirname "$out")" || tk_die "$E_GENERAL" "Cannot create the folder of ${out}"
  tk_tmpfile dump; tf="$TK_TMPFILE"
  # shellcheck disable=SC2016
  tk__pexec "$ns" "$(tk_cfg POSTGRES_WORKLOAD statefulset/postgresql)" postgresql "" bash -c 'set -o pipefail; pg_dump --username=$1 --dbname=$2 --format=custom --no-password | base64' tk "$(tk_cfg POSTGRES_ADMIN_USER postgres)" "$db" > "$tf"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail PostgreSQL
  ( umask 077; : > "$out" ) || tk_die "$E_GENERAL" "Cannot write: ${out}"
  base64 -d < "$tf" > "$out" 2>/dev/null || base64 -D < "$tf" > "$out" 2>/dev/null || tk_die "$E_GENERAL" "Cannot decode the dump received from the pod."
  [ -s "$out" ] || tk_die "$E_GENERAL" "The dump is empty. Nothing usable was written to ${out}."
  tk_note "Done: database '${db}' saved to ${out} ($(wc -c < "$out" | tr -d ' ') bytes). The file contains ALL data of the database, including password hashes: store it encrypted."
}
# tk_pg_restore NS DATABASE INFILE : restore a dump made by tk_pg_dump (verb
# pg-restore). Existing objects are dropped and recreated in ONE transaction:
# the database ends up either fully restored or untouched.
tk_pg_restore() {
  local ns="$1" db="$2" in="$3" tf
  [ -f "$in" ] || tk_die "$E_NOTFOUND" "Backup file not found: ${in}"
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "PREVIEW ONLY (nothing was changed): would restore database '${db}' from ${in} with pg_restore --clean --single-transaction."
    return 0
  fi
  tk_tmpfile restore; tf="$TK_TMPFILE"
  ( umask 077; base64 < "$in" > "$tf" ) || tk_die "$E_GENERAL" "Cannot read: ${in}"
  # shellcheck disable=SC2016
  tk__pexec "$ns" "$(tk_cfg POSTGRES_WORKLOAD statefulset/postgresql)" postgresql "$tf" bash -c 'set -o pipefail; base64 -d | pg_restore --username=$1 --dbname=$2 --clean --if-exists --single-transaction --exit-on-error --no-password' tk "$(tk_cfg POSTGRES_ADMIN_USER postgres)" "$db"
  : > "$tf"
  [ "$TK_RC" -eq 0 ] || tk__platform_fail PostgreSQL
  tk_note "Done: database '${db}' was restored from ${in}."
}

# --- RabbitMQ (demonstration queue) -----------------------------------------------------
# tk_rabbit NS POD ACTION QUEUE [COUNT] : talk to RabbitMQ's management API from
# a test pod. ACTION: declare | publish | consume | depth. The user name and
# password come from the Secret rabbitmq-auth in the messaging namespace and
# reach curl as a configuration on standard input - never on a command line.
tk_rabbit() {
  local ns="$1" pod="$2" action="$3" queue="$4" count="${5:-1}" mns base cf of user pass i m r c
  mns="$(tk_cfg MESSAGING_NAMESPACE messaging)"
  base="http://rabbitmq.${mns}.svc.$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local):15672/api"
  case "$queue" in *[!A-Za-z0-9._-]*) TK_ERR="Queue names may contain letters, digits, dot, underscore and hyphen only."; TK_CLASS="$E_ARGS"; TK_RC=2; return 2 ;; esac
  tk__secret_to_file "" "${mns}/rabbitmq-auth" username ""; user="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  tk__secret_to_file "" "${mns}/rabbitmq-auth" password ""; pass="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  pass="${pass//\\/\\\\}"; pass="${pass//\"/\\\"}"
  tk_tmpfile rabbit; cf="$TK_TMPFILE"; : > "$cf"; chmod 600 "$cf"
  {
    printf 'silent\nshow-error\nfail\nmax-time = 20\nuser = "%s:%s"\nheader = "content-type: application/json"\n' "$user" "$pass"
    case "$action" in
      declare)
        printf 'request = "PUT"\ndata = "{\\"auto_delete\\":false,\\"durable\\":true,\\"arguments\\":{}}"\nurl = "%s/queues/%%2F/%s"\n' "$base" "$queue" ;;
      publish)
        i=1
        while [ "$i" -le "$count" ]; do
          [ "$i" -gt 1 ] && printf 'next\nsilent\nshow-error\nfail\nmax-time = 20\nuser = "%s:%s"\nheader = "content-type: application/json"\n' "$user" "$pass"
          printf 'request = "POST"\noutput = "/dev/null"\ndata = "{\\"properties\\":{\\"delivery_mode\\":2},\\"routing_key\\":\\"%s\\",\\"payload\\":\\"toolkit demonstration message %s\\",\\"payload_encoding\\":\\"string\\"}"\nurl = "%s/exchanges/%%2F/amq.default/publish"\n' "$queue" "$i" "$base"
          i=$((i + 1))
        done ;;
      consume)
        printf 'request = "POST"\ndata = "{\\"count\\":%s,\\"ackmode\\":\\"ack_requeue_false\\",\\"encoding\\":\\"auto\\"}"\nurl = "%s/queues/%%2F/%s/get"\n' "$count" "$base" "$queue" ;;
      depth)
        printf 'url = "%s/queues/%%2F/%s?columns=name,messages,messages_ready,consumers"\n' "$base" "$queue" ;;
      *) TK_ERR="Library error: unknown RabbitMQ action ${action}"; TK_CLASS="$E_GENERAL"; TK_RC=1; return 1 ;;
    esac
  } >> "$cf"
  user=""; pass=""
  tk_tmpfile rabbitout; of="$TK_TMPFILE"
  tk__pexec "$ns" "pod/${pod}" "" "$cf" curl --config - > "$of"
  : > "$cf"
  if [ "$TK_RC" -ne 0 ]; then
    if [ "$TK_CLASS" = "$E_HEALTH" ]; then
      case "$TK_ERR" in
        *"error: 401"*) TK_CLASS="$E_AUTH"; TK_ERR="RabbitMQ refused the user name or password from Secret ${mns}/rabbitmq-auth (HTTP 401)." ;;
        *"error: 404"*) TK_CLASS="$E_NOTFOUND"; TK_ERR="RabbitMQ has no queue named '${queue}' (HTTP 404)." ;;
        *"Could not resolve"*|*"Failed to connect"*|*"timed out"*|*"Couldn't connect"*) TK_CLASS="$E_NETWORK"; TK_ERR="RabbitMQ's management API at ${base} cannot be reached from pod ${pod}. Is RabbitMQ installed (install-rabbitmq)? ${TK_ERR}" ;;
      esac
    fi
    return "$TK_RC"
  fi
  case "$action" in
    declare) printf 'queue %s is ready\n' "$queue" ;;
    publish) printf 'published %s message(s) to queue %s\n' "$count" "$queue" ;;
    consume) m="$(grep -o '"payload_encoding"' "$of" | grep -c . || true)"; printf 'took %s message(s) from queue %s\n' "${m:-0}" "$queue" ;;
    depth)
      m="$(sed -n 's/.*"messages":\([0-9][0-9]*\).*/\1/p' "$of" | head -n 1)"
      r="$(sed -n 's/.*"messages_ready":\([0-9][0-9]*\).*/\1/p' "$of" | head -n 1)"
      c="$(sed -n 's/.*"consumers":\([0-9][0-9]*\).*/\1/p' "$of" | head -n 1)"
      printf 'queue=%s messages=%s ready=%s consumers=%s\n' "$queue" "${m:-unknown}" "${r:-unknown}" "${c:-unknown}" ;;
  esac
  return 0
}

# --- Autoscaling helpers -------------------------------------------------------------------
# tk_limit VALUE OPTION MAXIMUM [MINIMUM] : stop with a usage error when a
# number given by the user is outside the allowed range (verb limit). Keeps
# load tests and similar actions inside safe bounds.
tk_limit() {
  local v="$1" opt="$2" max="$3" min="${4:-0}"
  case "$v" in ''|*[!0-9]*) tk_die "$E_ARGS" "${opt} must be a whole number (got '${v}')." ;; esac
  [ "$v" -le "$max" ] || tk_die "$E_ARGS" "${opt} ${v} is above the safety limit of ${max}."
  [ "$v" -ge "$min" ] || tk_die "$E_ARGS" "${opt} ${v} is below the minimum of ${min}."
  return 0
}
# tk_wait_replicas NS DEPLOYMENT OP NUMBER SECONDS : wait until the number of
# ready replicas of a Deployment is ge / le / eq NUMBER, checking every 5
# seconds for at most SECONDS. Prints the last number seen; fails on timeout.
tk_wait_replicas() {
  local ns="$1" dep="$2" op="$3" want="$4" secs="${5:-120}" waited=0 cur="" tf
  tk_tmpfile tpl; tf="$TK_TMPFILE"
  printf '%s' '{{or .status.readyReplicas 0}}' > "$tf"
  while :; do
    tk__kube_exec 0 0 0 get deployment "$dep" "--namespace=${ns}" -o "go-template-file=${tf}" > "${tf}.out"
    [ "$TK_RC" -eq 0 ] || return "$TK_RC"
    cur="$(tr -d '[:space:]' < "${tf}.out")"; cur="${cur:-0}"
    case "$op" in
      ge) [ "$cur" -ge "$want" ] && break ;;
      le) [ "$cur" -le "$want" ] && break ;;
      eq) [ "$cur" -eq "$want" ] && break ;;
      *) TK_ERR="Library error: unknown comparison ${op}"; TK_RC=1; return 1 ;;
    esac
    if [ "$waited" -ge "$secs" ]; then
      printf '%s\n' "$cur"
      TK_ERR="Still ${cur} ready replica(s) after ${secs} seconds."; TK_CLASS="$E_TIMEOUT"; TK_RC=1
      return 1
    fi
    sleep 5; waited=$((waited + 5))
  done
  printf '%s\n' "$cur"
  return 0
}
# tk_pod_load NS POD URL REQUESTS DURATION RATE : send a bounded stream of GET
# requests from a test pod and print "sent=N". The loop stops after REQUESTS
# requests or DURATION seconds, never sends more than RATE requests a second,
# and ends early when the marker file /tmp/tk-stop-traffic appears in the pod
# (stop-load-test creates it). Answers are thrown away.
TK_LOAD_LOOP='rm -f /tmp/tk-stop-traffic; n=0; end=$(($(date +%s)+$3)); while [ $n -lt $2 ] && [ $(date +%s) -lt $end ] && [ ! -e /tmp/tk-stop-traffic ]; do j=0; while [ $j -lt $4 ] && [ $n -lt $2 ]; do curl -s -o /dev/null -m 5 $1; n=$((n+1)); j=$((j+1)); done; sleep 1; done; echo sent=$n'
tk_pod_load() {
  local ns="$1" pod="$2" url="$3" requests="$4" duration="$5" rate="$6"
  case "$url" in *[[:space:]\'\"\;\|\<\>\`\$\\]*) TK_ERR="The address contains characters that are not allowed in a load test (spaces, quotes or shell characters)."; TK_CLASS="$E_ARGS"; TK_RC=2; return 2 ;; esac
  tk__pexec "$ns" "pod/${pod}" "" "" sh -c "$TK_LOAD_LOOP" tk "$url" "$requests" "$duration" "$rate"
  return "$TK_RC"
}
# tk_file_lines FILE : number of non-empty lines in a file (0 when it is missing).
tk_file_lines() {
  if [ -f "$1" ]; then grep -c . "$1" || true; else printf '0\n'; fi
  return 0
}
# tk_file_text FILE : print a file (nothing when it is missing).
tk_file_text() {
  if [ -f "$1" ]; then cat "$1"; fi
  return 0
}
# tk_duration_seconds VALUE : a duration (90, 90s, 5m, 1h30m, 2d) as seconds.
tk_duration_seconds() {
  local v
  v="$(tk_seconds "$1")" || { TK_ERR="Not a duration: ${1}"; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; }
  printf '%s\n' "$v"
}
# tk_ratio_ok VALUE : succeeds when VALUE is a number between 0 and 1.
tk_ratio_ok() {
  case "$1" in
    0|1|0.[0-9]*|1.0|1.00|.[0-9]*) case "${1#*.}" in *[!0-9]*) return 1 ;; esac; return 0 ;;
  esac
  return 1
}

# --- TLS endpoints and expiry ----------------------------------------------------------
# tk_tls_fetch HOST PORT OUTFILE [ADDRESS] [SECONDS] : open a TLS connection
# (server name HOST, connecting to ADDRESS when given) and save the
# certificates the server presents, leaf first, as PEM. Nothing is verified
# here - the caller inspects and verifies the saved file.
tk_tls_fetch() {
  local host="$1" port="$2" out="$3" addr="${4:-}" secs="${5:-10}" rawf errf pid killer n
  [ -n "$addr" ] || addr="$host"
  if ! tk_has openssl; then TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tk_tmpfile tlsraw; rawf="$TK_TMPFILE"
  tk_tmpfile tlserr; errf="$TK_TMPFILE"
  tk_debug "run: openssl s_client -connect ${addr}:${port} -servername ${host} -showcerts"
  openssl s_client -connect "${addr}:${port}" -servername "$host" -showcerts < /dev/null > "$rawf" 2> "$errf" &
  pid=$!
  ( sleep "$secs"; kill "$pid" 2>/dev/null ) > /dev/null 2>&1 &
  killer=$!
  wait "$pid" 2>/dev/null
  kill "$killer" 2>/dev/null
  wait "$killer" 2>/dev/null
  awk '/-----BEGIN CERTIFICATE-----/,/-----END CERTIFICATE-----/' "$rawf" > "$out"
  n="$(grep -c 'BEGIN CERTIFICATE' "$out" || true)"
  if [ "${n:-0}" -eq 0 ]; then
    TK_ERR="${addr}:${port} presented no certificate within ${secs} seconds (not reachable, not a TLS port, or the server refused the name ${host})."
    TK_CLASS="$E_NETWORK"; TK_RC=1
    return 1
  fi
  TK_RC=0
  printf 'presented %s certificate(s)\n' "$n"
  return 0
}
# tk_tls_secrets_expiring NS DAYS : the TLS Secrets of a namespace whose
# certificate has fewer than DAYS days left (or cannot be read). Rows:
# secret, days left, valid until.
tk_tls_secrets_expiring() {
  local ns="$1" limit="$2" tf name days end rest
  tk_tmpfile exp; tf="$TK_TMPFILE"
  tk_tls_secret_rows "$ns" > "$tf" || return "$TK_RC"
  while IFS="$(printf '\t')" read -r name days end rest; do
    [ -n "$name" ] || continue
    case "$days" in
      ''|*[!0-9-]*) printf '%s\t%s\t%s\n' "$name" "$days" "$end" ;;
      *) if [ "$days" -lt "$limit" ]; then printf '%s\t%s\t%s\n' "$name" "$days" "$end"; fi ;;
    esac
  done < "$tf"
  TK_RC=0
  return 0
}

# --- Access tokens (JWT) ---------------------------------------------------------------
# The token is read from a file, decoded on this computer and never printed.
# The signature is not verified here: that is the job of the mesh and the
# applications, which have the issuer's keys.
# tk__jwt_payload FILE : the decoded payload (JSON) of the token in FILE.
tk__jwt_payload() {
  local f="$1" tok part
  if [ ! -f "$f" ]; then TK_ERR="Token file not found: ${f}"; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; fi
  if ! tk_has jq; then TK_ERR="jq: command not found (needed to read tokens)"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; fi
  tok="$(tr -d ' \r\n\t' < "$f")"
  tok="${tok#Bearer}"
  case "$tok" in
    *.*.*) ;;
    *) tok=""; TK_ERR="The file does not hold a JWT (three base64url parts separated by dots)."; TK_CLASS="$E_VALIDATION"; TK_RC=8; return 8 ;;
  esac
  part="${tok#*.}"; part="${part%%.*}"; tok=""
  part="$(printf '%s' "$part" | tr '_-' '/+')"
  case $(( ${#part} % 4 )) in
    2) part="${part}==" ;;
    3) part="${part}=" ;;
  esac
  if ! printf '%s' "$part" | base64 --decode 2>/dev/null | jq -c . 2>/dev/null; then
    TK_ERR="The middle part of the token is not readable JSON: this is not a JWT access token."; TK_CLASS="$E_VALIDATION"; TK_RC=8
    return 8
  fi
  TK_RC=0
  return 0
}
# tk_jwt_claim FILE CLAIM : one claim (a dotted path such as realm_access.roles
# is allowed). Lists are printed with spaces between the items.
tk_jwt_claim() {
  local pf
  tk_tmpfile jwt; pf="$TK_TMPFILE"; : > "$pf"; chmod 600 "$pf"
  tk__jwt_payload "$1" > "$pf" || { : > "$pf"; return "$TK_RC"; }
  jq -r --arg c "$2" 'getpath($c | split(".")) | if type == "array" then join(" ") elif . == null then empty else tostring end' "$pf"
  : > "$pf"
  return 0
}
# tk_jwt_seconds_left FILE : seconds until the token expires (negative when expired).
tk_jwt_seconds_left() {
  local exp ef
  # No command substitution around the call: the error details must survive.
  tk_tmpfile jwtexp; ef="$TK_TMPFILE"
  tk_jwt_claim "$1" exp > "$ef" || return "$TK_RC"
  exp="$(tr -d '[:space:]' < "$ef")"
  case "$exp" in ''|*[!0-9]*) TK_ERR="The token has no usable 'exp' claim."; TK_CLASS="$E_VALIDATION"; TK_RC=8; return 8 ;; esac
  printf '%s\n' "$(( exp - $(tk_now_epoch) ))"
  return 0
}
# tk_jwt_rows FILE : the claims that matter for access decisions, as
# "label<TAB>value" rows. The signature and the raw token are not shown.
tk_jwt_rows() {
  local pf
  tk_tmpfile jwt; pf="$TK_TMPFILE"; : > "$pf"; chmod 600 "$pf"
  tk__jwt_payload "$1" > "$pf" || { : > "$pf"; return "$TK_RC"; }
  jq -r --argjson now "$(tk_now_epoch)" '
    def list: if type == "array" then join(" ") elif . == null then "(none)" else tostring end;
    ["Issuer (iss)", (.iss // "(none)")],
    ["Subject (sub)", (.sub // "(none)")],
    ["User name (preferred_username)", (.preferred_username // "(none)")],
    ["Client that asked (azp)", (.azp // "(none)")],
    ["Audience (aud)", (.aud | list)],
    ["Token type (typ)", (.typ // "(none)")],
    ["Scope", (.scope // "(none)")],
    ["Realm roles", ((.realm_access.roles // null) | list)],
    ["Client roles", (if (.resource_access | type) == "object" then (.resource_access | to_entries | map(.key + ": " + ((.value.roles // []) | join(" "))) | join("; ")) else "(none)" end)],
    ["Issued at (iat)", (if (.iat | type) == "number" then (.iat | floor | todate) else "(none)" end)],
    ["Expires at (exp)", (if (.exp | type) == "number" then ((.exp | floor | todate) + (if .exp > $now then " (in " + ((.exp - $now) | floor | tostring) + " seconds)" else " (EXPIRED " + (($now - .exp) | floor | tostring) + " seconds ago)" end)) else "(none)" end)]
    | @tsv' "$pf"
  : > "$pf"
  return 0
}

# tk_rabbit_connection_secret TO-NAMESPACE  (verb rabbit-connection-secret)
# Create the Secret rabbitmq-connection in an application namespace. Key
# "host" is the AMQP address with user name and password, for KEDA's rabbitmq
# trigger. Key "curl-config" is a one-line curl configuration (user = "U:P")
# that the demonstration worker mounts as a file. kubectl itself builds both
# from the Secret rabbitmq-auth with a template; the result goes through a
# private temporary file and is never shown.
tk_rabbit_connection_secret() {
  local to="$1" mns host tf mf
  mns="$(tk_cfg MESSAGING_NAMESPACE messaging)"
  host="rabbitmq.${mns}.svc.$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local)"
  tk_tmpfile tpl; tf="$TK_TMPFILE"
  printf '%s' '{"apiVersion":"v1","kind":"Secret","metadata":{"name":"rabbitmq-connection","labels":{"app.kubernetes.io/managed-by":"k8s-platform-toolkit"}},"type":"Opaque","stringData":{"host":{{printf "amqp://%s:%s@'"$host"':5672/" (index .data "username" | base64decode | urlquery) (index .data "password" | base64decode | urlquery) | printf "%q"}},"curl-config":{{printf "user = %q\n" (printf "%s:%s" (index .data "username" | base64decode) (index .data "password" | base64decode)) | printf "%q"}}}}' > "$tf"
  tk_tmpfile rconn; mf="${TK_TMPFILE}.json"
  ( umask 077; : > "$mf" ) || tk_die "$E_GENERAL" "Cannot write the temporary file."
  tk__kube_exec 0 0 0 get secret rabbitmq-auth "--namespace=${mns}" -o "go-template-file=${tf}" > "$mf"
  if [ "$TK_RC" -ne 0 ]; then
    rm -f "$mf"
    [ -n "$TK_ERR" ] && tk_note "$TK_ERR"
    tk_kube_hint "$TK_CLASS"; exit "$TK_CLASS"
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk__kube_exec 0 0 1 apply -f "$mf" "--namespace=${to}" --field-manager=k8s-platform-toolkit --dry-run=server >&2
    rm -f "$mf"
    tk_note "DRY RUN: secret/rabbitmq-connection would be written to namespace ${to} (value hidden)."
    return 0
  fi
  tk__kube_exec 0 0 1 apply -f "$mf" "--namespace=${to}" --field-manager=k8s-platform-toolkit
  rm -f "$mf"
  tk_note "Done: secret/rabbitmq-connection written to namespace ${to} (value hidden)."
}

# --- Deployment inventory ---------------------------------------------------------------
# The toolkit notes every Helm release it installs in output/inventory/CONTEXT.tsv
# (time, demonstration, kind, namespace, name), so that a cleanup can remove
# exactly what a demonstration created and nothing else.
# tk_inventory_rows [DEMO] [NAMESPACE] : recorded Helm releases as
# "NAMESPACE=RELEASE" lines, newest first, each once.
tk_inventory_rows() {
  local f demo="${1:-}" ns="${2:-}"
  TK_RC=0
  f="$(tk_inventory_file)"
  [ -f "$f" ] || return 0
  awk -F '\t' -v d="$demo" -v n="$ns" '$3 == "helm-release" && (d == "" || $2 == d) && (n == "" || $4 == n) { line[++c] = $4 "=" $5 }
    END { for (i = c; i >= 1; i--) if (!(line[i] in seen)) { seen[line[i]] = 1; print line[i] } }' "$f"
  return 0
}
# tk_inventory_table [DEMO] : the inventory as rows (time, demonstration, kind, namespace, name).
tk_inventory_table() {
  local f demo="${1:-}"
  TK_RC=0
  f="$(tk_inventory_file)"
  [ -f "$f" ] || return 0
  awk -F '\t' -v d="$demo" 'd == "" || $2 == d' "$f"
  return 0
}
# tk_inventory_forget DEMO NAMESPACE NAME  (verb inventory-forget) : drop the
# rows of something that was removed. Not done in a dry run.
tk_inventory_forget() {
  local f tmp
  [ "${OPT_DRY_RUN:-}" = true ] && return 0
  f="$(tk_inventory_file)"
  [ -f "$f" ] || return 0
  tk_tmpfile inv; tmp="$TK_TMPFILE"
  awk -F '\t' -v d="$1" -v n="$2" -v r="$3" '!($2 == d && $4 == n && $5 == r)' "$f" > "$tmp" && cat "$tmp" > "$f"
  return 0
}

# --- Java applications ------------------------------------------------------------------
# tk_java_apps : names of the demonstration applications (folders under
# applications/ that contain a pom.xml), one per line.
tk_java_apps() {
  local d
  for d in "$TK_ROOT"/applications/*/; do
    if [ -f "${d}pom.xml" ]; then basename "$d"; fi
  done
  return 0
}
# tk_java_app_resolve NAME : sets TK_APP_DIR to the folder of one application.
# Only plain application names are accepted, so a name can never point
# outside the applications folder.
tk_java_app_resolve() {
  local all
  TK_APP_DIR=""
  all="$(tk_java_apps | tr '\n' ' ')"; all="${all% }"
  case "$1" in
    ''|*[!a-z0-9-]*) TK_ERR="'$1' is not an application name. Applications: ${all}"; TK_CLASS="$E_ARGS"; return 2 ;;
  esac
  if [ ! -f "$TK_ROOT/applications/$1/pom.xml" ]; then
    TK_ERR="There is no application '$1'. Applications: ${all}"; TK_CLASS="$E_NOTFOUND"; return 6
  fi
  TK_APP_DIR="$TK_ROOT/applications/$1"
  return 0
}
tk_java_app_dir() { tk_java_app_resolve "$1" || return $?; printf '%s\n' "$TK_APP_DIR"; }
# tk_java_jar NAME : path of the built jar; fails when it was not built yet.
tk_java_jar() {
  tk_java_app_resolve "$1" || return $?
  if [ ! -f "$TK_APP_DIR/target/$1.jar" ]; then
    TK_ERR="applications/$1/target/$1.jar does not exist yet. Build it first: build-java-application --name $1"
    TK_CLASS="$E_NOTFOUND"; return 6
  fi
  printf '%s\n' "$TK_APP_DIR/target/$1.jar"
}
# maven APP GOALS... : run Maven for one application - with the bundled Maven
# Wrapper, or with the installed Maven when --use-system-maven is given.
# Reads the options use-system-maven, maven-settings, offline, skip-tests and
# dry-run (when the script declares them) and INTERNAL_MAVEN_REPO_URL.
tk_maven() {
  local app="$1" repo settings rc
  local -a cmd
  shift
  tk_java_app_resolve "$app" || tk_die "$TK_CLASS" "$TK_ERR"
  if [ "${OPT_USE_SYSTEM_MAVEN:-}" = true ]; then
    tk_has mvn || tk_die "$E_DEP" "Maven (mvn) is not installed. Leave out --use-system-maven to use the bundled Maven Wrapper (mvnw)."
    cmd=(mvn)
  else
    [ -f "$TK_APP_DIR/mvnw" ] || tk_die "$E_NOTFOUND" "applications/${app}/mvnw is missing. Restore it with: python3 tools/sync-applications.py"
    cmd=(sh "$TK_APP_DIR/mvnw")
  fi
  cmd+=(--batch-mode --no-transfer-progress --file "$TK_APP_DIR/pom.xml")
  repo="$(tk_cfg INTERNAL_MAVEN_REPO_URL)"
  if [ -n "${OPT_MAVEN_SETTINGS:-}" ]; then
    [ -f "$OPT_MAVEN_SETTINGS" ] || tk_die "$E_NOTFOUND" "Maven settings file not found: ${OPT_MAVEN_SETTINGS}"
    cmd+=(--settings "$OPT_MAVEN_SETTINGS")
  elif [ -n "$repo" ]; then
    # Send every download to the internal repository. This file holds no password;
    # a repository that needs one is configured in your own settings (--maven-settings).
    tk_tmpfile maven-settings; settings="$TK_TMPFILE"
    printf '<settings>\n  <mirrors>\n    <mirror>\n      <id>internal</id>\n      <mirrorOf>*</mirrorOf>\n      <url>%s</url>\n    </mirror>\n  </mirrors>\n</settings>\n' \
      "$(printf '%s' "$repo" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')" > "$settings"
    cmd+=(--settings "$settings")
  fi
  if [ "${OPT_OFFLINE:-}" = true ]; then cmd+=(--offline); fi
  if [ "${OPT_SKIP_TESTS:-}" = true ]; then cmd+=(-DskipTests); fi
  cmd+=("$@")
  if tk_preview "${cmd[@]}"; then return 0; fi
  tk_debug "run: ${cmd[*]}"
  # With an internal repository the wrapper downloads Maven itself from there too.
  if [ -n "$repo" ]; then MVNW_REPOURL="$repo" "${cmd[@]}"; rc=$?; else "${cmd[@]}"; rc=$?; fi
  if [ "$rc" -ne 0 ]; then
    tk_die "$E_GENERAL" "Maven failed (exit ${rc}) for ${app}. The first line above that starts with [ERROR] says why."
  fi
  return 0
}
# tk_java_image NAME [IMAGE] : the image repository of an application. IMAGE
# when given; otherwise REGISTRY_HOST/NAME; with the aks profile and
# AZURE_CONTAINER_REGISTRY set: <registry>.azurecr.io/NAME; otherwise NAME
# alone (a local image, enough for Kind and Docker Desktop).
tk_java_image() {
  local name="$1" image="${2:-}" host acr
  if [ -n "$image" ]; then printf '%s\n' "$image"; return 0; fi
  host="$(tk_cfg REGISTRY_HOST)"; acr="$(tk_cfg AZURE_CONTAINER_REGISTRY)"
  if [ -z "$host" ] && [ -n "$acr" ] && [ "${TK_PROFILE_NAME:-}" = aks ]; then
    case "$acr" in *.*) host="$acr" ;; *) host="${acr}.azurecr.io" ;; esac
  fi
  if [ -n "$host" ]; then printf '%s/%s\n' "${host%/}" "$name"; else printf '%s\n' "$name"; fi
  return 0
}
# tk_image_has_registry REPOSITORY : true when an image name starts with a
# registry host (contains a dot or a colon before the first slash, or is localhost).
tk_image_has_registry() {
  local first
  case "$1" in */*) first="${1%%/*}" ;; *) return 1 ;; esac
  case "$first" in localhost|*.*|*:*) return 0 ;; esac
  return 1
}
# need-jdk : stop (exit 3) unless a JDK 25 or newer is on this computer. In a
# dry run it only warns, so that a preview works everywhere.
tk_need_jdk() {
  local found
  found="$(tk_tool_at_least java 25)" && tk_has javac && return 0
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_warn "A JDK 25 is needed for the real run (java: ${found:-not installed})."
    return 0
  fi
  tk_die "$E_DEP" "A JDK 25 or newer (with javac) is needed to build on this computer (java: ${found:-not installed}). Run check-java-version for details, or build inside Docker instead, which needs no JDK: build-java-docker-image."
}
# need-secret NAME ADVICE : stop (exit 6) unless the Secret NAME exists in the
# namespace of the script. ADVICE says how to create it.
tk_need_secret() {
  tk_ok kn get secret "$1" -o name && return 0
  tk_fail 6 "Secret $1 is missing in namespace $(tk_value NS). $2"
}
# tk_spring_profile : the Spring profile of the demonstration applications
# that matches the toolkit profile (kind, aks or generic).
tk_spring_profile() {
  case "$(tk_cfg PLATFORM generic)" in
    kind|docker-desktop) printf 'kind\n' ;;
    aks) printf 'aks\n' ;;
    *) printf 'generic\n' ;;
  esac
  return 0
}
# warn-replicas NUMBER : java-web-client and java-admin keep sessions in the
# memory of each pod, so more than one replica signs users out at random.
tk_warn_replicas() {
  case "${1:-}" in ''|1) return 0 ;; esac
  tk_warn "This application keeps sign-in sessions in the memory of each pod. With $1 replicas a user is signed out whenever a request reaches another pod. Use one replica, or add sticky sessions (a DestinationRule with consistent hashing on the session cookie)."
  return 0
}

# --- Tokens from Keycloak ---------------------------------------------------------------
# The requests run with curl inside a test pod. Secrets and passwords are read
# from Kubernetes Secrets and travel on standard input only; tokens are printed
# for the caller (save-to writes them into a private file) and never shown.
tk__realm_internal() {
  printf 'http://keycloak.%s.svc.%s:8080/realms/%s' "$(tk_cfg KEYCLOAK_NAMESPACE identity)" "$(tk_cfg CLUSTER_DNS_DOMAIN cluster.local)" "$1"
}
tk__curlq() { local v="$1"; v="${v//\\/\\\\}"; v="${v//\"/\\\"}"; printf '%s' "$v"; }
# tk__token_pick RESPONSEFILE WHICH : print the access, id or refresh token of a token response.
tk__token_pick() {
  local resp="$1" which="${2:-access}" err desc
  tk_has jq || { TK_ERR="jq: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; }
  if ! jq -e --arg k "${which}_token" '.[$k] | type == "string"' "$resp" >/dev/null 2>&1; then
    err="$(jq -r '.error // empty' "$resp" 2>/dev/null)"; desc="$(jq -r '.error_description // empty' "$resp" 2>/dev/null)"
    TK_ERR="Keycloak did not issue the ${which} token: ${err:-no such token in the answer}${desc:+ (${desc})}."
    TK_CLASS="$E_AUTH"; TK_RC=10; return 10
  fi
  jq -r --arg k "${which}_token" '.[$k]' "$resp"
  TK_RC=0; return 0
}
# tk_token_client REALM CLIENT SECRET_NAMESPACE FROM_NAMESPACE POD [SCOPE] :
# an access token by OAuth 2.0 Client Credentials. The client secret comes
# from the Secret CLIENT-oidc (key client-secret) in SECRET_NAMESPACE.
tk_token_client() {
  local realm="$1" client="$2" sns="$3" ns="$4" pod="$5" scope="${6:-}" secret cf of rc
  tk__secret_to_file "" "${sns}/${client}-oidc" client-secret ""; secret="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  tk_tmpfile tokencfg; cf="$TK_TMPFILE"; : > "$cf"; chmod 600 "$cf"
  {
    printf 'silent\nshow-error\nmax-time = 20\nuser = "%s:%s"\ndata = "grant_type=client_credentials"\n' "$(tk__curlq "$client")" "$(tk__curlq "$secret")"
    if [ -n "$scope" ]; then printf 'data-urlencode = "scope=%s"\n' "$(tk__curlq "$scope")"; fi
    printf 'url = "%s/protocol/openid-connect/token"\n' "$(tk__realm_internal "$realm")"
  } >> "$cf"
  secret=""
  tk_tmpfile tokenout; of="$TK_TMPFILE"; : > "$of"; chmod 600 "$of"
  tk__pexec "$ns" "pod/${pod}" "" "$cf" curl --config - > "$of"
  : > "$cf"
  if [ "$TK_RC" -ne 0 ]; then
    if [ "$TK_CLASS" = "$E_HEALTH" ]; then
      TK_CLASS="$E_NETWORK"; TK_ERR="Keycloak's token endpoint cannot be reached from pod ${pod} in namespace ${ns}. ${TK_ERR}"
    fi
    : > "$of"; return "$TK_RC"
  fi
  tk__token_pick "$of" access; rc=$?
  : > "$of"
  return "$rc"
}
# tk_token_user REALM CLIENT SECRET_NAMESPACE USER FROM_NAMESPACE POD [WHICH] [REDIRECT_URI] :
# a token of a demonstration user, obtained with the Authorization Code flow
# with PKCE (lib/common/oidc-login.sh runs in the test pod). WHICH is access
# (default), id or refresh. The password comes from the Secret
# keycloak-demo-users in Keycloak's namespace, the client secret from
# CLIENT-oidc in SECRET_NAMESPACE.
tk_token_user() {
  local realm="$1" client="$2" sns="$3" user="$4" ns="$5" pod="$6" which="${7:-access}" redirect="${8:-}"
  local kns secret pass verifier challenge cf of rc
  tk_has openssl || { TK_ERR="openssl: command not found"; TK_CLASS="$E_DEP"; TK_RC=127; return 127; }
  case "$user" in ''|*[!A-Za-z0-9._@-]*) TK_ERR="'${user}' is not a valid user name."; TK_CLASS="$E_ARGS"; TK_RC=2; return 2 ;; esac
  kns="$(tk_cfg KEYCLOAK_NAMESPACE identity)"
  if [ -z "$redirect" ]; then
    if [ "$client" = java-admin ]; then redirect="https://$(tk_cfg ADMIN_HOST admin.demo.local)/login/oauth2/code/keycloak"
    else redirect="https://$(tk_cfg APPLICATION_HOST app.demo.local)/login/oauth2/code/keycloak"; fi
  fi
  tk__secret_to_file "" "${sns}/${client}-oidc" client-secret ""; secret="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  tk__secret_to_file "" "${kns}/keycloak-demo-users" "$user" ""; pass="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  # PKCE: a random verifier; the challenge is its SHA-256 hash in base64url.
  verifier="$(openssl rand -hex 32)"
  challenge="$(printf '%s' "$verifier" | openssl dgst -sha256 -binary | openssl base64 -A | tr '+/' '-_' | tr -d '=')"
  tk_tmpfile logincfg; cf="$TK_TMPFILE"; : > "$cf"; chmod 600 "$cf"
  {
    printf 'data-urlencode = "username=%s"\ndata-urlencode = "password=%s"\n' "$(tk__curlq "$user")" "$(tk__curlq "$pass")"
    printf '#---\n'
    printf 'user = "%s:%s"\ndata-urlencode = "code_verifier=%s"\n' "$(tk__curlq "$client")" "$(tk__curlq "$secret")" "$verifier"
  } >> "$cf"
  secret=""; pass=""; verifier=""
  tk_tmpfile tokenout; of="$TK_TMPFILE"; : > "$of"; chmod 600 "$of"
  tk__pexec "$ns" "pod/${pod}" "" "$cf" sh -c "$(cat "${TK_COMMON_DIR}/oidc-login.sh")" tk "$(tk__realm_internal "$realm")" "$client" "$redirect" "$challenge" "openid profile email" > "$of"
  : > "$cf"
  if [ "$TK_RC" -ne 0 ]; then
    case "$TK_ERR" in
      *"error=refused"*) TK_CLASS="$E_AUTH"; TK_ERR="Keycloak did not sign in user '${user}': wrong password in Secret ${kns}/keycloak-demo-users, a disabled user, or a pending action such as 'update password'." ;;
      *"error=no_form"*) TK_CLASS="$E_VALIDATION"; TK_ERR="Keycloak showed no login form for client '${client}'. The client may not exist in realm '${realm}', or the redirect address ${redirect} is not registered for it (check-oidc-redirect)." ;;
      *"error=no_answer"*) TK_CLASS="$E_NETWORK"; TK_ERR="Keycloak cannot be reached from pod ${pod} in namespace ${ns} ($(tk__realm_internal "$realm")). ${TK_ERR}" ;;
    esac
    : > "$of"; return "$TK_RC"
  fi
  tk__token_pick "$of" "$which"; rc=$?
  : > "$of"
  return "$rc"
}
# tk_token_client_to FILE ARGS... / tk_token_user_to FILE ARGS... : like the
# functions above, but the token goes into a private FILE and only the words
# "token issued" are printed - safe to use as the probe of a report check.
tk_token_client_to() {
  local out="$1"
  shift
  ( umask 077; : > "$out" ) || { TK_ERR="Cannot write ${out}"; TK_CLASS="$E_GENERAL"; TK_RC=1; return 1; }
  tk_token_client "$@" > "$out"
  if [ "$TK_RC" -ne 0 ]; then : > "$out"; return "$TK_RC"; fi
  printf 'token issued\n'
}
tk_token_user_to() {
  local out="$1"
  shift
  ( umask 077; : > "$out" ) || { TK_ERR="Cannot write ${out}"; TK_CLASS="$E_GENERAL"; TK_RC=1; return 1; }
  tk_token_user "$@" > "$out"
  if [ "$TK_RC" -ne 0 ]; then : > "$out"; return "$TK_RC"; fi
  printf 'token issued\n'
}
# tk_pod_location NAMESPACE POD URL [SECONDS] : status code and redirect target
# of one request sent from a pod, as "STATUS LOCATION" (redirects are not followed).
tk_pod_location() {
  local ns="$1" pod="$2" url="$3" secs="${4:-10}" of out
  tk_tmpfile loc; of="$TK_TMPFILE"
  tk__pexec "$ns" "pod/${pod}" "" "" curl --silent --show-error --output /dev/null --max-time "$secs" --write-out '%{http_code} %{redirect_url}' "$url" > "$of"
  out="$(tr -d '\r\n' < "$of")"
  if [ "$TK_RC" -ne 0 ] && [ "$TK_CLASS" = "$E_HEALTH" ]; then printf '000 \n'; TK_RC=0; return 0; fi
  [ "$TK_RC" -eq 0 ] && printf '%s\n' "${out:-000 }"
  return "$TK_RC"
}
# tk_sso_logout_check REALM CLIENT SECRET_NAMESPACE USER FROM_NAMESPACE POD :
# sign a demonstration user in, end the session at Keycloak's logout endpoint
# and prove that the refresh token is refused afterwards.
tk_sso_logout_check() {
  local realm="$1" client="$2" sns="$3" user="$4" ns="$5" pod="$6" rf refresh secret cf of base
  tk_tmpfile refresh; rf="$TK_TMPFILE"; : > "$rf"; chmod 600 "$rf"
  tk_token_user "$realm" "$client" "$sns" "$user" "$ns" "$pod" refresh > "$rf"
  if [ "$TK_RC" -ne 0 ]; then : > "$rf"; return "$TK_RC"; fi
  refresh="$(tr -d '\r\n' < "$rf")"; : > "$rf"
  base="$(tk__realm_internal "$realm")"
  tk__secret_to_file "" "${sns}/${client}-oidc" client-secret ""; secret="$(cat "$TK_TMPFILE")"; : > "$TK_TMPFILE"
  tk_tmpfile logoutcfg; cf="$TK_TMPFILE"; : > "$cf"; chmod 600 "$cf"
  {
    # First request: end the session. Second request: try to use the refresh token again.
    printf 'silent\nshow-error\nmax-time = 20\nuser = "%s:%s"\ndata-urlencode = "refresh_token=%s"\noutput = "/dev/null"\nurl = "%s/protocol/openid-connect/logout"\n' \
      "$(tk__curlq "$client")" "$(tk__curlq "$secret")" "$(tk__curlq "$refresh")" "$base"
    printf 'next\nsilent\nshow-error\nmax-time = 20\nuser = "%s:%s"\ndata = "grant_type=refresh_token"\ndata-urlencode = "refresh_token=%s"\nurl = "%s/protocol/openid-connect/token"\n' \
      "$(tk__curlq "$client")" "$(tk__curlq "$secret")" "$(tk__curlq "$refresh")" "$base"
  } >> "$cf"
  secret=""; refresh=""
  tk_tmpfile logoutout; of="$TK_TMPFILE"; : > "$of"; chmod 600 "$of"
  tk__pexec "$ns" "pod/${pod}" "" "$cf" curl --config - > "$of"
  : > "$cf"
  if [ "$TK_RC" -ne 0 ]; then
    if [ "$TK_CLASS" = "$E_HEALTH" ]; then TK_CLASS="$E_NETWORK"; TK_ERR="Keycloak cannot be reached from pod ${pod}. ${TK_ERR}"; fi
    : > "$of"; return "$TK_RC"
  fi
  if grep -q '"access_token"' "$of"; then
    : > "$of"
    TK_ERR="After the logout Keycloak still accepted the refresh token: the session was NOT ended."; TK_CLASS="$E_VALIDATION"; TK_RC=8; return 8
  fi
  if grep -q 'invalid_grant' "$of"; then
    : > "$of"; printf 'refresh token refused after logout (invalid_grant)\n'; TK_RC=0; return 0
  fi
  : > "$of"
  TK_ERR="Unexpected answer from Keycloak to the refresh attempt after logout."; TK_CLASS="$E_VALIDATION"; TK_RC=8; return 8
}
# tk_parent_domain HOST : the host name without its first label (app.demo.local -> demo.local).
tk_parent_domain() {
  case "$1" in *.*.*) printf '%s\n' "${1#*.}" ;; *) printf '%s\n' "$1" ;; esac
  return 0
}

# --- Air-gapped installation --------------------------------------------------------------
# What must be brought into a network without internet access is read from
# config/versions.yaml (two-level YAML: component, then field).
# tk_versions_table all|charts|images : tab-separated rows.
#   all     COMPONENT VERSION NOTE
#   charts  COMPONENT CHART VERSION REPOSITORY URL   (charts from a repository;
#           the toolkit's own charts in helm/ have no repository and are left out)
#   images  USED-BY IMAGE
tk_versions_table() {
  awk -v kind="${1:-all}" '
    function unq(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); if (s ~ /^".*"$/) s = substr(s, 2, length(s) - 2); return s }
    function flush() {
      if (comp == "") return
      if (kind == "all" && ("version" in f)) printf "%s\t%s\t%s\n", comp, f["version"], f["note"]
      if (kind == "charts" && ("chart" in f) && ("chart_version" in f) && f["repo_url"] != "") printf "%s\t%s\t%s\t%s\t%s\n", comp, f["chart"], f["chart_version"], f["repo_name"], f["repo_url"]
      if (kind == "images") for (i = 1; i <= n; i++) if (comp == "images" || order[i] ~ /(^|_)image$/) printf "%s\t%s\n", (comp == "images" ? order[i] : comp), f[order[i]]
    }
    { sub(/\r$/, "") }
    /^[A-Za-z0-9_.-]+:[ \t]*(#.*)?$/ { flush(); comp = $0; sub(/:.*/, "", comp); delete f; n = 0; next }
    /^  [A-Za-z0-9_.-]+:/ { k = $0; sub(/^  /, "", k); v = k; sub(/:.*/, "", k); sub(/^[^:]*:/, "", v); f[k] = unq(v); order[++n] = k }
    END { flush() }' "${TK_CONFIG_DIR}/versions.yaml"
  return 0
}
# tk_image_target REGISTRY IMAGE : name of IMAGE in an internal registry. The
# source registry host is dropped, the path and tag are kept, a digest is removed.
tk_image_target() {
  local reg="${1%/}" img="${2%%@*}" first
  case "$img" in
    */*) first="${img%%/*}"; case "$first" in localhost|*.*|*:*) img="${img#*/}" ;; esac ;;
  esac
  printf '%s/%s\n' "$reg" "$img"
}
tk__image_file() { printf '%s' "$1" | tr '/:@' '___'; }
# tk_airgap_map REGISTRY : rows "USED-BY <tab> SOURCE <tab> TARGET" for every pinned image.
tk_airgap_map() {
  local by img
  [ -n "${1:-}" ] || { TK_ERR="No internal registry given (REGISTRY_HOST in the profile, or --registry)."; TK_CLASS="$E_ARGS"; TK_RC=2; return 2; }
  tk_versions_table images | while IFS="$TK_TAB" read -r by img; do
    [ -n "$img" ] && printf '%s\t%s\t%s\n' "$by" "$img" "$(tk_image_target "$1" "$img")"
  done
  return 0
}
# tk__airgap_run COMMAND... : run one step of a batch; count failures instead of stopping.
tk__airgap_run() {
  if tk_preview "$@"; then return 0; fi
  tk_debug "run: $*"
  if "$@"; then TK_AIRGAP_OK=$((TK_AIRGAP_OK + 1)); else TK_AIRGAP_BAD=$((TK_AIRGAP_BAD + 1)); tk_warn "Failed: $*"; fi
  return 0
}
tk__airgap_end() {
  [ "${OPT_DRY_RUN:-}" = true ] && return 0
  tk_note "$1: ${TK_AIRGAP_OK} done, ${TK_AIRGAP_BAD} failed."
  [ "$TK_AIRGAP_BAD" -eq 0 ] || tk_die "$E_PARTIAL" "$1: ${TK_AIRGAP_BAD} item(s) failed (see the warnings above). Fix the cause and run the script again; finished items are quick the second time."
  return 0
}
# airgap-charts-pull DIR : download every pinned Helm chart as a .tgz file.
tk_airgap_charts_pull() {
  local dir="$1" comp chart ver rname url
  tk_has helm || tk_die "$E_DEP" "helm: command not found"
  [ "${OPT_DRY_RUN:-}" = true ] || mkdir -p "$dir" || tk_die "$E_ARGS" "Cannot create the folder: $dir"
  TK_AIRGAP_OK=0; TK_AIRGAP_BAD=0
  # shellcheck disable=SC2034  # comp and rname are columns that this loop does not need
  while IFS="$TK_TAB" read -r comp chart ver rname url; do
    [ -n "$chart" ] || continue
    case "$url" in
      oci://*) tk__airgap_run helm pull "${url%/}/${chart}" "--version=${ver}" "--destination=${dir}" ;;
      *) tk__airgap_run helm pull "$chart" "--repo=${url}" "--version=${ver}" "--destination=${dir}" ;;
    esac
  done <<TK_ROWS
$(tk_versions_table charts)
TK_ROWS
  tk__airgap_end "Charts"
}
# airgap-charts-push DIR TARGET : upload every chart archive in DIR to an OCI registry.
tk_airgap_charts_push() {
  local dir="$1" target="$2" f found=0
  tk_has helm || tk_die "$E_DEP" "helm: command not found"
  case "$target" in oci://*) ;; *) tk_die "$E_ARGS" "The target must be an OCI address such as oci://registry.internal.example.com/charts (got '${target}')." ;; esac
  TK_AIRGAP_OK=0; TK_AIRGAP_BAD=0
  for f in "$dir"/*.tgz; do
    [ -f "$f" ] || continue
    found=1
    tk__airgap_run helm push "$f" "$target"
  done
  [ "$found" -eq 1 ] || tk_die "$E_NOTFOUND" "No chart archives (*.tgz) in ${dir}. Run download-required-charts first."
  tk__airgap_end "Charts"
}
# airgap-images ACTION [ARGUMENT] : pull | save DIR | load DIR | mirror REGISTRY
tk_airgap_images() {
  local action="$1" arg="${2:-}" by img f found=0 target
  tk_has docker || tk_die "$E_DEP" "docker: command not found"
  TK_AIRGAP_OK=0; TK_AIRGAP_BAD=0
  case "$action" in
    load)
      for f in "$arg"/*.tar; do
        [ -f "$f" ] || continue
        found=1
        tk__airgap_run docker load "--input=${f}"
      done
      [ "$found" -eq 1 ] || tk_die "$E_NOTFOUND" "No image archives (*.tar) in ${arg}. Run export-image-archives on a computer with internet access first."
      tk__airgap_end "Images"; return 0 ;;
    save) [ "${OPT_DRY_RUN:-}" = true ] || mkdir -p "$arg" || tk_die "$E_ARGS" "Cannot create the folder: $arg" ;;
    mirror) [ -n "$arg" ] || tk_die "$E_ARGS" "No internal registry given (REGISTRY_HOST in the profile, or --registry)." ;;
  esac
  while IFS="$TK_TAB" read -r by img; do
    [ -n "$img" ] || continue
    case "$action" in
      pull) tk__airgap_run docker pull "$img" ;;
      save) tk__airgap_run docker save "--output=${arg}/$(tk__image_file "$img").tar" "$img" ;;
      mirror)
        target="$(tk_image_target "$arg" "$img")"
        tk__airgap_run docker pull "$img"
        tk__airgap_run docker tag "$img" "$target"
        tk__airgap_run docker push "$target" ;;
      *) tk_die "$E_GENERAL" "Library error: unknown image action ${action}" ;;
    esac
  done <<TK_ROWS
$(tk_versions_table images)
TK_ROWS
  tk__airgap_end "Images"
}
# airgap-checksums DIR : write SHA256SUMS for every file below DIR (except SHA256SUMS itself).
tk_airgap_checksums() {
  local dir="${1%/}" f rel
  [ -d "$dir" ] || tk_die "$E_NOTFOUND" "Folder not found: $dir"
  if tk_preview "write ${dir}/SHA256SUMS"; then return 0; fi
  : > "${dir}/SHA256SUMS.tmp" || tk_die "$E_GENERAL" "Cannot write into ${dir}"
  # Only the list itself is left out. A list inside a sub-folder (images/SHA256SUMS)
  # is an ordinary file of the bundle and is covered like every other file.
  find "$dir" -type f | LC_ALL=C sort | while IFS= read -r f; do
    rel="${f#"$dir"/}"
    case "$rel" in SHA256SUMS | SHA256SUMS.tmp) continue ;; esac
    printf '%s  %s\n' "$(tk_sha256 "$f")" "$rel" >> "${dir}/SHA256SUMS.tmp"
  done
  mv "${dir}/SHA256SUMS.tmp" "${dir}/SHA256SUMS"
  tk_note "Wrote ${dir}/SHA256SUMS ($(grep -c . "${dir}/SHA256SUMS") files)."
}
# tk_airgap_problems DIR : compare every file with SHA256SUMS and print what
# is wrong, one line each (CHANGED, MISSING, NOT LISTED, INVALID ...). Prints
# nothing when the folder matches its list. Always succeeds: the caller decides.
tk_airgap_problems() {
  local dir="${1%/}" sum rel f listed cr
  TK_RC=0; TK_ERR=""
  if [ ! -f "${dir}/SHA256SUMS" ]; then printf 'NO LIST  %s/SHA256SUMS is missing\n' "$dir"; return 0; fi
  cr="$(printf '\r')"
  listed='
'
  while IFS= read -r sum || [ -n "$sum" ]; do
    sum="${sum%"$cr"}"
    [ -n "$sum" ] || continue
    case "$sum" in *"  "*) : ;; *) printf 'INVALID LINE  %s\n' "$sum"; continue ;; esac
    rel="${sum#*  }"; sum="${sum%%  *}"
    # A list must only name files inside the folder.
    case "/${rel}/" in */../* | //*) printf 'INVALID NAME  %s\n' "$rel"; continue ;; esac
    listed="${listed}${rel}
"
    if [ ! -f "${dir}/${rel}" ]; then printf 'MISSING  %s\n' "$rel"
    elif [ "$(tk_sha256 "${dir}/${rel}")" != "$sum" ]; then printf 'CHANGED  %s\n' "$rel"; fi
  done < "${dir}/SHA256SUMS"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    rel="${f#"$dir"/}"
    case "$rel" in SHA256SUMS | SHA256SUMS.tmp) continue ;; esac
    case "$listed" in *"
${rel}
"*) : ;; *) printf 'NOT LISTED  %s\n' "$rel" ;; esac
  done <<TK_FILES
$(find "$dir" -type f | LC_ALL=C sort)
TK_FILES
  return 0
}
# tk_airgap_verify DIR : true when the folder matches its SHA256SUMS list.
tk_airgap_verify() {
  if [ -n "$(tk_airgap_problems "$1")" ]; then TK_ERR="The files do not match their checksum list."; TK_CLASS="$E_GENERAL"; TK_RC=1; return 1; fi
  TK_RC=0; return 0
}
# tk_chart_images CHART : the image names a chart renders with its default
# values, one per line, sorted, without duplicates.
tk_chart_images() {
  helm template offline "$1" 2>/dev/null | sed -n 's/^[[:space:]-]*image:[[:space:]]*//p' | tr -d "\"'" | sed 's/[[:space:]]*$//' | LC_ALL=C sort -u
  return 0
}
# tk_dir_files DIR PATTERN : names of the files in DIR that match a glob pattern.
tk_dir_files() {
  local f
  for f in "$1"/$2; do
    [ -f "$f" ] && basename "$f"
  done
  return 0
}

# tk_first_set VALUE... : the first argument that is not empty; fails when all are empty.
tk_first_set() {
  local v
  for v in "$@"; do
    if [ -n "$v" ]; then printf '%s\n' "$v"; return 0; fi
  done
  return 1
}
# tk_public_test_images : names of the test image settings that are still empty
# (test pods would then come from public registries).
tk_public_test_images() {
  local k
  for k in TEST_IMAGE_CURL TEST_IMAGE_BUSYBOX TEST_IMAGE_NETSHOOT; do
    [ -n "$(tk_cfg "$k")" ] || printf '%s is not set\n' "$k"
  done
  return 0
}
# tk_bundle_versions_match DIR : true when DIR/versions.tsv equals the version
# table of this toolkit.
tk_bundle_versions_match() {
  [ -f "$1/versions.tsv" ] || { TK_ERR="$1/versions.tsv is missing."; return 1; }
  [ "$(tr -d '\r' < "$1/versions.tsv")" = "$(tk_versions_table all)" ] || { TK_ERR="versions.tsv differs from config/versions.yaml."; return 1; }
  return 0
}

# --- Script catalog -------------------------------------------------------------------------
# lib/common/script-map.tsv has one row per script: NAME, FOLDER, OPERATION, PURPOSE.
# tk_script_rows [CATEGORY] [TEXT] : rows "SCRIPT <tab> CATEGORY <tab> OPERATION <tab> PURPOSE".
# CATEGORY matches the folder (07-pods), its number (07) or its name (pods).
# Every word of TEXT must occur in the name or the purpose (upper/lower case ignored).
tk_script_rows() {
  TK_RC=0
  awk -F '\t' -v c="${1:-}" -v q="$(printf '%s' "${2:-}" | tr '[:upper:]' '[:lower:]')" '
    BEGIN { n = split(q, w, /[ \t]+/) }
    NF >= 4 {
      cat = $2; sub(/^scripts\//, "", cat); short = cat; sub(/^[0-9]+-/, "", short)
      if (c != "" && index(cat, c) != 1 && short != c) next
      hay = tolower($1 " " $4)
      for (i = 1; i <= n; i++) if (w[i] != "" && index(hay, w[i]) == 0) next
      printf "%s\t%s\t%s\t%s\n", $1, cat, $3, $4
    }' "${TK_COMMON_DIR}/script-map.tsv"
}
# tk_index_problems : scripts that are in the catalog but not complete on disk
# (.sh, .ps1 and .bat), and script files that are not in the catalog.
tk_index_problems() {
  local name dir rest f known
  TK_RC=0
  known='
'
  while IFS="$(printf '\t')" read -r name dir rest; do
    [ -n "$name" ] || continue
    known="${known}${dir}/${name}
"
    for f in sh ps1 bat; do
      [ -f "${TK_ROOT}/${dir}/${name}.${f}" ] || printf 'MISSING FILE  %s/%s.%s\n' "$dir" "$name" "$f"
    done
  done < "${TK_COMMON_DIR}/script-map.tsv"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    f="${f#"$TK_ROOT"/}"; f="${f%.*}"
    case "$known" in *"
${f}
"*) : ;; *) printf 'NOT IN THE CATALOG  %s\n' "$f" ;; esac
  done <<TK_FILES
$(find "${TK_ROOT}/scripts" -type f \( -name '*.sh' -o -name '*.ps1' -o -name '*.bat' \) | LC_ALL=C sort)
TK_FILES
  return 0
}
TK_HELP_SECTIONS="SCRIPT|PURPOSE|SIMPLE EXPLANATION|WHEN TO USE|USAGE|REQUIRED ARGUMENTS|OPTIONAL ARGUMENTS|EXAMPLES|EXPECTED OUTPUT|WHAT IT RUNS|SAFETY|REQUIRED DEPENDENCIES|REQUIRED PERMISSIONS|COMMON ERRORS|TROUBLESHOOTING|RELATED SCRIPTS|EXIT CODES|DOCUMENTATION"
# tk_help_problems [CATEGORY] : run --help of every script (no cluster, no
# credentials needed) and list scripts whose help fails or misses a section.
tk_help_problems() {
  local name cat rest out n=0 sec missing
  TK_RC=0
  while IFS="$(printf '\t')" read -r name cat rest; do
    [ -n "$name" ] || continue
    n=$((n + 1))
    [ $((n % 200)) -eq 0 ] && tk_note "  ... ${n} scripts checked"
    if ! out="$(KUBECONFIG=/nonexistent/kubeconfig PATH="$PATH" bash "${TK_ROOT}/scripts/${cat}/${name}.sh" --help 2>&1 < /dev/null)"; then
      printf 'HELP FAILS  %s\n' "$name"; continue
    fi
    missing=""
    while IFS= read -r sec; do
      printf '%s\n' "$out" | grep -x -F -- "$sec" > /dev/null || missing="${missing}${missing:+, }${sec}"
    done <<TK_SECTIONS
$(printf '%s\n' "$TK_HELP_SECTIONS" | tr '|' '\n')
TK_SECTIONS
    [ -z "$missing" ] || printf 'SECTION MISSING  %s: %s\n' "$name" "$missing"
  done <<TK_ROWS
$(tk_script_rows "${1:-}" "")
TK_ROWS
  return 0
}

# --- Test suites ----------------------------------------------------------------------------
# A suite is a list of tests with one result line each:
#   PASS      the test ran and succeeded
#   WARNING   it ran and succeeded with warnings (exit code 20)
#   FAIL      it ran and failed
#   NOT RUN   it could not be carried out here (tool missing, cluster not
#             reachable, the part under test is not installed, no permission).
#             NOT RUN is never counted as passed.
#   N/A       the test does not apply to this platform (a Windows-only test on
#             Linux, a Bash-only check in PowerShell). It does not change the
#             result of the suite; the other platform's run covers it.
# Files: output/test-results/SUITE.tsv (one row per test), SUITE.status (the
# totals) and SUITE/NN-name.log (the complete output of every test).
TK_SUITE=""; TK_SUITE_N=0; TK_SUITE_PASS=0; TK_SUITE_FAIL=0; TK_SUITE_WARN=0; TK_SUITE_NOTRUN=0; TK_SUITE_NA=0
TK_KIT_RESULT=""; TK_KIT_DETAIL=""
tk__test_dir() { printf '%s/output/test-results' "$TK_ROOT"; }
tk_suite_begin() {
  TK_SUITE="$1"; TK_SUITE_N=0; TK_SUITE_PASS=0; TK_SUITE_FAIL=0; TK_SUITE_WARN=0; TK_SUITE_NOTRUN=0; TK_SUITE_NA=0
  mkdir -p "$(tk__test_dir)/$1" || tk_die "$E_GENERAL" "Cannot create $(tk__test_dir)/$1"
  : > "$(tk__test_dir)/$1.tsv" || tk_die "$E_GENERAL" "Cannot write into $(tk__test_dir)"
  tk_say "TEST SUITE: $2"
  tk_say ""
}
tk__suite_record() {
  local title="$1" result="$2" detail="$3"
  printf '%s\t%s\t%s\t%s\n' "$TK_SUITE" "$title" "$result" "$detail" >> "$(tk__test_dir)/${TK_SUITE}.tsv"
  case "$result" in
    PASS) TK_SUITE_PASS=$((TK_SUITE_PASS + 1)) ;;
    WARNING) TK_SUITE_WARN=$((TK_SUITE_WARN + 1)) ;;
    "NOT RUN" | INCOMPLETE) TK_SUITE_NOTRUN=$((TK_SUITE_NOTRUN + 1)) ;;
    "N/A") TK_SUITE_NA=$((TK_SUITE_NA + 1)) ;;
    *) TK_SUITE_FAIL=$((TK_SUITE_FAIL + 1)) ;;
  esac
  if [ -n "$detail" ]; then tk_say "$(printf '%-10s %s  (%s)' "$result" "$title" "$detail")"; else tk_say "$(printf '%-10s %s' "$result" "$title")"; fi
}
tk__suite_log() {
  TK_SUITE_N=$((TK_SUITE_N + 1))
  TK_SUITE_LOG="$(tk__test_dir)/${TK_SUITE}/$(printf '%02d' "$TK_SUITE_N")-$1.log"
  TK_SUITE_LOG_SHORT="output/test-results/${TK_SUITE}/$(printf '%02d' "$TK_SUITE_N")-$1.log"
}
# suite-test TITLE SCRIPT ARGS... : run one toolkit script as a test.
tk_suite_test() {
  local title="$1" name="$2" path rc inner
  shift 2
  path="$(tk_script_path "$name")" || exit $?
  tk__call_env
  tk__suite_log "$name"
  tk_debug "test: ${name} $*"
  ( TK_LIB_LOADED="" bash "$path" "$@" ) > "$TK_SUITE_LOG" 2>&1 < /dev/null
  rc=$?
  # A test that is itself a suite reports its own totals.
  inner="$(sed -n 's/^RESULT: [A-Z]* *(\(.*\))$/\1/p' "$TK_SUITE_LOG" | head -n 1)"
  case "$rc" in
    0) tk__suite_record "$title" PASS "$inner" ;;
    19) tk__suite_record "$title" INCOMPLETE "${inner:+${inner}, }some tests could not be carried out here, see ${TK_SUITE_LOG_SHORT}" ;;
    20) tk__suite_record "$title" WARNING "passed with warnings, see ${TK_SUITE_LOG_SHORT}" ;;
    3) tk__suite_record "$title" "NOT RUN" "a required tool is not installed, see ${TK_SUITE_LOG_SHORT}" ;;
    4) tk__suite_record "$title" "NOT RUN" "the cluster did not answer" ;;
    5) tk__suite_record "$title" "NOT RUN" "this account is not allowed to run the test, see ${TK_SUITE_LOG_SHORT}" ;;
    6) tk__suite_record "$title" "NOT RUN" "the part under test was not found (not installed, or another namespace), see ${TK_SUITE_LOG_SHORT}" ;;
    16) tk__suite_record "$title" "N/A" "does not apply to this environment, see ${TK_SUITE_LOG_SHORT}" ;;
    130) tk_die 130 "Stopped." ;;
    *) tk__suite_record "$title" FAIL "${inner:+${inner}, }exit code ${rc}, see ${TK_SUITE_LOG_SHORT}"
       grep -E '^(\[FAIL\]|ERROR |FAIL )' "$TK_SUITE_LOG" 2>/dev/null | head -n 5 | sed 's/^/           /' ;;
  esac
  return 0
}
# suite-kit ACTION TITLE [ARG] : run one built-in check of the toolkit's own files.
tk_suite_kit() {
  tk__suite_log "$1"
  TK_KIT_RESULT="FAIL"; TK_KIT_DETAIL=""
  : > "$TK_SUITE_LOG"
  tk__testkit "$1" "$TK_SUITE_LOG" "${3:-}"
  case "$TK_KIT_RESULT" in
    PASS | "NOT RUN" | "N/A") : ;;
    *) TK_KIT_DETAIL="${TK_KIT_DETAIL:+${TK_KIT_DETAIL}, }see ${TK_SUITE_LOG_SHORT}" ;;
  esac
  tk__suite_record "$2" "$TK_KIT_RESULT" "$TK_KIT_DETAIL"
  return 0
}
# suite-end : print the totals and leave with the matching exit code
# (0 all passed, 15 a test failed, 19 nothing failed but some tests did not run).
tk_suite_end() {
  local total=$((TK_SUITE_PASS + TK_SUITE_WARN + TK_SUITE_FAIL + TK_SUITE_NOTRUN + TK_SUITE_NA)) result=PASS code=0 na=""
  if [ "$TK_SUITE_FAIL" -gt 0 ]; then result=FAIL; code="$E_HEALTH"
  elif [ "$TK_SUITE_NOTRUN" -gt 0 ]; then result=INCOMPLETE; code="$E_PARTIAL"
  elif [ "$TK_SUITE_WARN" -gt 0 ]; then
    result=WARNING
    [ "${OPT_FAIL_ON_WARNING:-}" = true ] && code="$E_WARNING"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$result" "$total" "$TK_SUITE_PASS" "$TK_SUITE_WARN" "$TK_SUITE_FAIL" "$TK_SUITE_NOTRUN" "$TK_SUITE_NA" "$(tk_now_iso)" > "$(tk__test_dir)/${TK_SUITE}.status" 2>/dev/null || true
  [ "$TK_SUITE_NA" -gt 0 ] && na=", not applicable ${TK_SUITE_NA}"
  tk_say ""
  tk_say "RESULT: ${result}   (tests ${total}: passed ${TK_SUITE_PASS}, warnings ${TK_SUITE_WARN}, failed ${TK_SUITE_FAIL}, not run ${TK_SUITE_NOTRUN}${na})"
  if [ "$TK_SUITE_NOTRUN" -gt 0 ]; then tk_say "NOT RUN means the test could not be carried out here. It says nothing about whether the tested part works."; fi
  tk_note "Details: output/test-results/${TK_SUITE}.tsv and the logs in output/test-results/${TK_SUITE}/"
  exit "$code"
}
tk__kit_files() { find "$@" -type f 2>/dev/null | LC_ALL=C sort; }
# tk__kit_render CHART [VALUES-FILE] : render a chart the way the chart tests
# do: with ci/test-values.yaml when the chart has one (values a chart cannot
# do without, such as the image), plus one optional example values file.
tk__kit_render() {
  local c="$1" extra="${2:-}"
  if [ -f "${c}/ci/test-values.yaml" ] && [ -n "$extra" ]; then helm template test-release "$c" --namespace demo --values "${c}/ci/test-values.yaml" --values "$extra"
  elif [ -f "${c}/ci/test-values.yaml" ]; then helm template test-release "$c" --namespace demo --values "${c}/ci/test-values.yaml"
  elif [ -n "$extra" ]; then helm template test-release "$c" --namespace demo --values "$extra"
  else helm template test-release "$c" --namespace demo; fi
}
# tk__testkit ACTION LOG [ARG] : one built-in check. Sets TK_KIT_RESULT
# (PASS, FAIL or "NOT RUN") and TK_KIT_DETAIL. Never exits.
tk__testkit() {
  local action="$1" log="$2" arg="${3:-}" rc=0 n=0 bad=0 f c out py
  case "$action" in
    bash-syntax)
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        case "$f" in *.sh) : ;; *) continue ;; esac
        n=$((n + 1)); bash -n "$f" >> "$log" 2>&1 || { bad=$((bad + 1)); printf 'syntax error: %s\n' "$f" >> "$log"; }
      done <<TK_FILES
$(tk__kit_files "${TK_ROOT}/scripts" "${TK_ROOT}/lib" "${TK_ROOT}/examples" "${TK_ROOT}/tests" "${TK_ROOT}/applications/_shared")
TK_FILES
      if [ "$bad" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="${n} files"; else TK_KIT_DETAIL="${bad} of ${n} files have syntax errors"; fi ;;
    shellcheck)
      tk_has shellcheck || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="shellcheck is not installed"; return 0; }
      { find "${TK_ROOT}/lib/bash" "${TK_ROOT}/lib/common" "${TK_ROOT}/tests" -name '*.sh' -type f -print0 | xargs -0 shellcheck -S warning &&
        find "${TK_ROOT}/scripts" "${TK_ROOT}/examples" -name '*.sh' -type f -print0 | xargs -0 -n 200 shellcheck -S error; } >> "$log" 2>&1 || rc=$?
      if [ "$rc" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="libraries at level warning, generated scripts at level error"; else TK_KIT_DETAIL="shellcheck reported findings"; fi ;;
    bats)
      tk_has bats || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="bats is not installed"; return 0; }
      bats "${TK_ROOT}/tests/bats" >> "$log" 2>&1 || rc=$?
      if [ "$rc" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="$(grep -c '^ok ' "$log") tests"; else TK_KIT_DETAIL="$(grep -c '^not ok ' "$log") of $(grep -c -E '^(ok|not ok) ' "$log") tests failed"; fi ;;
    powershell-syntax | pester | psscriptanalyzer | batch)
      tk_has pwsh || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="PowerShell 7 (pwsh) is not installed"; return 0; }
      POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off pwsh -NoLogo -NoProfile -NonInteractive -File "${TK_ROOT}/tests/pester/run.ps1" "$action" >> "$log" 2>&1 < /dev/null || rc=$?
      TK_KIT_DETAIL="$(tail -n 1 "$log")"
      case "$rc" in
        0) TK_KIT_RESULT=PASS ;;
        3) TK_KIT_RESULT="NOT RUN" ;;
        16) TK_KIT_RESULT="N/A" ;;
        *) TK_KIT_DETAIL="${TK_KIT_DETAIL:-failed}" ;;
      esac ;;
    helm-lint | helm-template | helm-unittest)
      tk_has helm || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="helm is not installed"; return 0; }
      if [ "$action" = helm-unittest ] && ! tk_has helm-unittest && ! helm plugin list 2>/dev/null | grep '^unittest' > /dev/null; then
        TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="the helm unittest plugin is not installed"; return 0
      fi
      for c in "${TK_ROOT}"/helm/*/; do
        c="${c%/}"; [ -f "${c}/Chart.yaml" ] || continue
        n=$((n + 1))
        case "$action" in
          helm-lint) helm lint "$c" >> "$log" 2>&1 || { bad=$((bad + 1)); printf 'FAILED: %s\n' "$c" >> "$log"; } ;;
          helm-template)
            tk__kit_render "$c" "" > /dev/null 2>> "$log" || { bad=$((bad + 1)); printf 'FAILED: %s (default values)\n' "$c" >> "$log"; }
            for f in "$c"/values-*.yaml; do
              [ -f "$f" ] || continue
              tk__kit_render "$c" "$f" > /dev/null 2>> "$log" || { bad=$((bad + 1)); printf 'FAILED: %s (%s)\n' "$c" "$f" >> "$log"; }
            done ;;
          helm-unittest)
            if tk_has helm-unittest; then helm-unittest "$c" >> "$log" 2>&1 || bad=$((bad + 1)); else helm unittest "$c" >> "$log" 2>&1 || bad=$((bad + 1)); fi ;;
        esac
      done
      if [ "$bad" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="${n} charts"; else TK_KIT_DETAIL="${bad} problem(s) in ${n} charts"; fi ;;
    schema)
      tk_has helm || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="helm is not installed"; return 0; }
      tk_has kubeconform || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="kubeconform is not installed (schema check without a cluster); with a cluster use the deploy scripts with --dry-run"; return 0; }
      for c in "${TK_ROOT}"/helm/*/; do
        c="${c%/}"; [ -f "${c}/Chart.yaml" ] || continue
        n=$((n + 1))
        tk__kit_render "$c" "" 2>> "$log" | kubeconform -strict -ignore-missing-schemas -summary - >> "$log" 2>&1 || bad=$((bad + 1))
      done
      if [ "$bad" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="${n} charts (custom resources without a public schema are skipped by kubeconform)"; else TK_KIT_DETAIL="${bad} of ${n} charts have schema errors"; fi ;;
    catalog)
      py=""; if tk_has python3; then py=python3; elif tk_has python; then py=python; fi
      [ -n "$py" ] || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="python is not installed (only needed to regenerate scripts)"; return 0; }
      "$py" -c 'import yaml' > /dev/null 2>&1 || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="the Python package PyYAML is not installed"; return 0; }
      { "$py" "${TK_ROOT}/tools/generate.py" --check && "$py" "${TK_ROOT}/tools/check-references.py" && "$py" "${TK_ROOT}/tools/sync-applications.py" --check; } >> "$log" 2>&1 || rc=$?
      if [ "$rc" -eq 0 ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="scripts, catalog and shared application files match the registry"; else TK_KIT_DETAIL="generated files differ from the registry"; fi ;;
    catalog-files)
      out="$(tk_index_problems)"
      if [ -z "$out" ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="$(grep -c . "${TK_COMMON_DIR}/script-map.tsv") scripts"; else printf '%s\n' "$out" >> "$log"; TK_KIT_DETAIL="$(printf '%s\n' "$out" | grep -c .) problem(s)"; fi ;;
    help)
      out="$(tk_help_problems "$arg")"
      if [ -z "$out" ]; then TK_KIT_RESULT=PASS; TK_KIT_DETAIL="$(tk_script_rows "$arg" "" | grep -c .) scripts"; else printf '%s\n' "$out" >> "$log"; TK_KIT_DETAIL="$(printf '%s\n' "$out" | grep -c .) problem(s)"; fi ;;
    help-parity)
      tk_has pwsh || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="PowerShell 7 (pwsh) is not installed"; return 0; }
      bash "${TK_ROOT}/tests/parity/${action}.sh" "$arg" >> "$log" 2>&1 < /dev/null || rc=$?
      TK_KIT_DETAIL="$(tail -n 1 "$log")"
      [ "$rc" -eq 0 ] && TK_KIT_RESULT=PASS ;;
    no-private-keys)
      out="$(find "${TK_ROOT}" \( -path "${TK_ROOT}/output" -o -path "${TK_ROOT}/secrets" -o -path "${TK_ROOT}/certificates" -o -path "${TK_ROOT}/backups" -o -path "${TK_ROOT}/reports" -o -name .git -o -name target -o -name node_modules \) -prune -o -type f \( -name '*.pem' -o -name '*.key' -o -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.env' -o -name '*.properties' -o -name '*.p12' -o -name '*.jks' -o -name '*.crt' -o -name '*.txt' -o -name '*.md' \) -print0 | xargs -0 grep -l -E -e '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----' /dev/null 2>/dev/null | LC_ALL=C sort)"
      if [ -z "$out" ]; then TK_KIT_RESULT=PASS; else printf '%s\n' "$out" >> "$log"; TK_KIT_DETAIL="$(printf '%s\n' "$out" | grep -c .) file(s) contain a private key"; fi ;;
    no-latest-tags)
      out="$(grep -r -n -E -e '^[[:space:]-]*(image|tag):[[:space:]]*["'"'"']?([^[:space:]"'"'"'#]+:)?latest["'"'"']?[[:space:]]*(#.*)?$' "${TK_ROOT}/helm" "${TK_ROOT}/manifests" "${TK_ROOT}/config" --include='*.yaml' --include='*.yml' 2>/dev/null | LC_ALL=C sort)"
      if [ -z "$out" ]; then TK_KIT_RESULT=PASS; else printf '%s\n' "$out" >> "$log"; TK_KIT_DETAIL="$(printf '%s\n' "$out" | grep -c .) line(s) use the tag latest"; fi ;;
    e2e)
      tk_has npx || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="Node.js (npx) is not installed"; return 0; }
      [ -n "${TK_E2E_BASE_URL:-}" ] || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="TK_E2E_BASE_URL is not set: the browser tests need a running demonstration (see tests/e2e/README.md)"; return 0; }
      [ -d "${TK_ROOT}/tests/e2e/node_modules/@playwright" ] || { TK_KIT_RESULT="NOT RUN"; TK_KIT_DETAIL="Playwright is not installed in tests/e2e (see tests/e2e/README.md)"; return 0; }
      ( cd "${TK_ROOT}/tests/e2e" && npx --no-install playwright test ) >> "$log" 2>&1 < /dev/null || rc=$?
      if [ "$rc" -eq 0 ]; then TK_KIT_RESULT=PASS; else TK_KIT_DETAIL="browser tests failed"; fi ;;
    *) tk_die "$E_GENERAL" "Library error: unknown built-in check ${action}" ;;
  esac
  return 0
}
# tk_test_rows : every recorded test as "SUITE <tab> TEST <tab> RESULT <tab> DETAIL".
tk_test_rows() {
  local f
  TK_RC=0
  while IFS= read -r f; do
    [ -n "$f" ] && cat "$f"
  done <<TK_FILES
$(find "$(tk__test_dir)" -maxdepth 1 -type f -name '*.tsv' 2>/dev/null | LC_ALL=C sort)
TK_FILES
  return 0
}
# tk_test_summary_rows : one row per suite: SUITE, RESULT, TESTS, PASSED, WARNINGS, FAILED, NOT RUN, TIME.
tk_test_summary_rows() {
  local f
  TK_RC=0
  while IFS= read -r f; do
    [ -n "$f" ] && printf '%s\t%s\n' "$(basename "$f" .status)" "$(head -n 1 "$f")"
  done <<TK_FILES
$(find "$(tk__test_dir)" -maxdepth 1 -type f -name '*.status' 2>/dev/null | LC_ALL=C sort)
TK_FILES
  return 0
}
# script-help NAME FLAG : print the help (--help, --examples or --explain) of
# any script, looked up in the catalog.
tk_script_help() {
  local dir
  dir="$(awk -F '\t' -v n="$1" '$1 == n { print $2; exit }' "${TK_COMMON_DIR}/script-map.tsv" 2>/dev/null)"
  [ -n "$dir" ] || tk_die "$E_NOTFOUND" "No script is called $1. Find the right name with search-scripts."
  ( TK_LIB_LOADED="" bash "${TK_ROOT}/${dir}/$1.sh" "$2" )
}
