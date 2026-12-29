#!/usr/bin/env bash
# =============================================================================
# tk-domain.sh - helpers for Keycloak (Admin REST API), Prometheus (HTTP API),
# certificates (OpenSSL / keytool) and component detection.
# =============================================================================
# shellcheck disable=SC2034

# --- Local tools ---------------------------------------------------------------------
tk_requirements_file() { printf '%s/tool-requirements.tsv' "$TK_COMMON_DIR"; }
# tk_tool_raw_version TOOL : print the tool's own version banner.
tk_tool_raw_version() {
  case "$1" in
    kubectl) kubectl version --client 2>&1 ;;
    helm) helm version --short 2>&1 ;;
    docker) docker --version 2>&1 ;;
    kind) kind version 2>&1 ;;
    az) az --version 2>/dev/null | head -n 1 ;;
    kubelogin) kubelogin --version 2>&1 ;;
    istioctl) istioctl version --remote=false 2>&1 ;;
    java|keytool) java -version 2>&1 | grep -E ' version "' ;;
    mvn) mvn -v 2>/dev/null | grep -i -m 1 'maven' ;;
    openssl) openssl version 2>&1 ;;
    jq) jq --version 2>&1 ;;
    yq) yq --version 2>&1 ;;
    curl) curl --version 2>&1 | head -n 1 ;;
    git) git --version 2>&1 ;;
    python3) python3 --version 2>&1 ;;
    pwsh) pwsh --version 2>&1 ;;
    bash) printf '%s\n' "$BASH_VERSION" ;;
    *) "$1" --version 2>&1 ;;
  esac
}
# tk_tool_version TOOL : print the version number only; return 1 when missing.
tk_tool_version() {
  local raw v
  tk_has "$1" || { [ "$1" = bash ] || return 1; }
  raw="$(tk_tool_raw_version "$1" | head -n 5)"
  v="$(printf '%s\n' "$raw" | grep -E -o '[0-9]+(\.[0-9]+)+' | head -n 1)"
  [ -z "$v" ] && v="$(printf '%s\n' "$raw" | grep -E -o '[0-9]+' | head -n 1)"
  [ -n "$v" ] || return 1
  printf '%s\n' "$v"
}
tk_tool_path() { command -v "$1" 2>/dev/null || return 1; }
# tk_version_ge A B : true when version A is the same as or newer than B.
tk_version_ge() {
  local a="$1" b="$2" x y i
  local IFS=.
  # shellcheck disable=SC2206
  local pa=($a) pb=($b)
  for i in 0 1 2 3; do
    x="${pa[i]:-0}"; y="${pb[i]:-0}"
    x="${x%%[!0-9]*}"; y="${y%%[!0-9]*}"
    [ -z "$x" ] && x=0; [ -z "$y" ] && y=0
    if [ "$((10#$x))" -gt "$((10#$y))" ]; then return 0; fi
    if [ "$((10#$x))" -lt "$((10#$y))" ]; then return 1; fi
  done
  return 0
}
tk_tool_minimum() { awk -F '\t' -v t="$1" '$1 == t { print $3; exit }' "$(tk_requirements_file)"; }
# tk_tool_at_least TOOL [MINIMUM] : print "installed X, minimum Y"; fail when older.
tk_tool_at_least() {
  local v min="${2:-}"
  v="$(tk_tool_version "$1")" || { printf 'not installed\n'; return 1; }
  [ -z "$min" ] && min="$(tk_tool_minimum "$1")"
  printf 'installed %s, minimum %s\n' "$v" "${min:-none}"
  [ -z "$min" ] && return 0
  tk_version_ge "$v" "$min"
}
# tk_tools_table [FILTER] : TSV rows tool, need, installed, minimum, status, used for, path.
tk_tools_table() {
  local filter="${1:-all}" tool need min use w b a v status path
  while IFS="$TK_TAB" read -r tool need min use w b a; do
    case "$tool" in ''|'#'*) continue ;; esac
    case "$filter" in
      all) ;;
      required) [ "$need" = optional ] && continue ;;
      *) [ "$tool" = "$filter" ] || continue ;;
    esac
    path="$(tk_tool_path "$tool")"
    if v="$(tk_tool_version "$tool")"; then
      if tk_version_ge "$v" "$min"; then status=OK; else status=TOO-OLD; fi
    else
      v=""; status=MISSING
      [ "$need" = optional ] && status=NOT-INSTALLED
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$tool" "$need" "$v" "$min" "$status" "$use" "$path"
  done < "$(tk_requirements_file)"
}
# tk_install_instructions TOOL : print the official ways to install a tool.
tk_install_instructions() {
  local tool need min use w b a
  while IFS="$TK_TAB" read -r tool need min use w b a; do
    [ "$tool" = "$1" ] || continue
    printf 'Tool      : %s (%s, minimum %s)\n' "$tool" "$need" "$min"
    printf 'Used for  : %s\n' "$use"
    printf 'Official  : %s\n' "$(tk_install_hint "$tool")"
    [ "$w" != "-" ] && printf 'Windows   : winget install --id %s --exact\n' "$w"
    [ "$b" != "-" ] && printf 'macOS     : brew install %s\n' "$b"
    [ "${a%$'\r'}" != "-" ] && printf 'Debian/Ubuntu: sudo apt-get install %s   (check that the packaged version meets the minimum)\n' "${a%$'\r'}"
    return 0
  done < "$(tk_requirements_file)"
  printf 'No installation notes for "%s". See docs/03-Tool-Installation.md.\n' "$1"
  return 1
}
# tk_install_tool TOOL : run the platform package manager (asks first).
tk_install_tool() {
  local tool="$1" need min use w b a os cmd=""
  os="$(tk_os)"
  while IFS="$TK_TAB" read -r t need min use w b a; do
    [ "$t" = "$tool" ] || continue
    a="${a%$'\r'}"
    case "$os" in
      macos) [ "$b" != "-" ] && tk_has brew && cmd="brew install $b" ;;
      linux) [ "$a" != "-" ] && tk_has apt-get && cmd="sudo apt-get install -y $a" ;;
    esac
  done < "$(tk_requirements_file)"
  if [ -z "$cmd" ]; then
    tk_install_instructions "$tool"
    tk_die "$E_UNSUPPORTED" "No supported package manager command for ${tool} on this system. Follow the official instructions above."
  fi
  tk_note "This will run: ${cmd}"
  tk_note "It changes software installed on this computer."
  tk_confirm "Install ${tool} now?"
  if tk_preview "$cmd"; then return 0; fi
  # shellcheck disable=SC2086
  $cmd || tk_die "$E_GENERAL" "The package manager reported an error."
}

# --- Operating system facts ---------------------------------------------------------
tk_os_info() {
  case "$1" in
    os) tk_os ;;
    arch) tk_arch ;;
    kernel) uname -sr 2>/dev/null ;;
    shell) printf 'bash %s\n' "$BASH_VERSION" ;;
    pretty)
      if [ -r /etc/os-release ]; then awk -F= '$1 == "PRETTY_NAME" { gsub(/"/, "", $2); print $2 }' /etc/os-release
      elif tk_has sw_vers; then printf '%s %s\n' "$(sw_vers -productName)" "$(sw_vers -productVersion)"
      else uname -s; fi ;;
    supported)
      case "$(tk_os)/$(tk_arch)" in
        linux/amd64|linux/arm64|macos/amd64|macos/arm64|windows/amd64|windows/arm64) printf '%s/%s\n' "$(tk_os)" "$(tk_arch)" ;;
        *) printf '%s/%s\n' "$(tk_os)" "$(tk_arch)"; return 1 ;;
      esac ;;
  esac
}
tk_mem_available_mb() {
  if [ -r /proc/meminfo ]; then awk '/^MemAvailable:/ { printf "%d\n", $2 / 1024; f = 1 } END { if (!f) exit 1 }' /proc/meminfo
  elif tk_has vm_stat; then
    vm_stat | awk '/page size of/ { ps = $8 } /Pages free/ { f = $3 } /Pages inactive/ { i = $3 } END { gsub(/\./, "", f); gsub(/\./, "", i); printf "%d\n", (f + i) * ps / 1048576 }'
  else return 1; fi
}
tk_mem_total_mb() {
  if [ -r /proc/meminfo ]; then awk '/^MemTotal:/ { printf "%d\n", $2 / 1024 }' /proc/meminfo
  elif tk_has sysctl; then sysctl -n hw.memsize 2>/dev/null | awk '{ printf "%d\n", $1 / 1048576 }'
  else return 1; fi
}
tk_disk_available_mb() { df -Pk "${1:-.}" 2>/dev/null | awk 'NR == 2 { printf "%d\n", $4 / 1024; f = 1 } END { if (!f) exit 1 }'; }
tk_cpu_count() { getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1; }

# --- Kubernetes version facts --------------------------------------------------------
tk_k8s_client_minor() { tk_tool_version kubectl | awk -F. '{ print $1 "." $2 }'; }
tk_k8s_server_version() {
  tk__kcmd 0 0 version -o json
  "${TK_CMD[@]}" 2>/dev/null | tr -d '\n' | sed -E 's/.*"serverVersion"[^}]*"gitVersion": *"v?([^"]+)".*/\1/' | grep -E '^[0-9]+\.[0-9]+' || return 1
}
tk_k8s_server_minor() { tk_k8s_server_version | awk -F. '{ print $1 "." $2 }'; }
# tk_k8s_skew : "client 1.36 server 1.36 skew 0"; fails when the skew exceeds 1.
tk_k8s_skew() {
  local c s d
  c="$(tk_k8s_client_minor)" || return 1
  s="$(tk_k8s_server_minor)" || { printf 'client %s server unknown\n' "$c"; return 1; }
  d=$(( ${c#*.} - ${s#*.} )); [ "$d" -lt 0 ] && d=$(( -d ))
  printf 'client %s server %s skew %s\n' "$c" "$s" "$d"
  [ "$d" -le 1 ]
}
# tk_k8s_in_tested_range : fails when the server minor is outside versions.yaml.
tk_k8s_in_tested_range() {
  local s range lo hi
  s="$(tk_k8s_server_minor)" || return 1
  range="$(tk_ver kubernetes tested_range)"
  lo="${range%% *}"; hi="${range##* }"
  printf 'server %s, tested range %s\n' "$s" "$range"
  tk_version_ge "$s" "$lo" && tk_version_ge "$hi" "$s"
}

# --- Configuration scripts -----------------------------------------------------------
tk_config_profiles() {
  local f name state
  for f in "$TK_CONFIG_DIR"/*.env.example; do
    [ -f "$f" ] || continue
    name="$(basename "$f" .env.example)"
    [ "$name" = secrets ] && continue
    state="example only"; [ -f "${TK_CONFIG_DIR}/${name}.env" ] && state="initialized"
    [ "$name" = "$TK_PROFILE_NAME" ] && state="${state}, ACTIVE"
    printf '%s\t%s\t%s\n' "$name" "$state" "$(sed -n '1s/^# *[^ ]* - *//p' "$f")"
  done
}
# tk_config_show : TSV rows key, value (masked when secret), source.
tk_config_show() {
  local k v
  for k in $TK_CFG_KEYS; do
    v="$(tk_cfg "$k")"
    if tk_is_secret_key "$k"; then v="$(tk_mask "$v")"; fi
    printf '%s\t%s\t%s\n' "$k" "$v" "$(tk_cfg_source "$k")"
  done
}
tk_config_get() {
  local k="$1" v
  v="$(tk_cfg "$k")"
  if tk_is_secret_key "$k" && [ "${OPT_SHOW_SECRET:-}" != true ]; then v="$(tk_mask "$v")"; fi
  printf '%s\n' "$v"
}
tk_config_init() {
  local f name target made=0
  for f in "$TK_CONFIG_DIR"/*.env.example; do
    name="$(basename "$f" .env.example)"
    [ "$name" = secrets ] && continue
    [ -n "${OPT_NAME:-}" ] && [ "$name" != "$OPT_NAME" ] && continue
    target="${TK_CONFIG_DIR}/${name}.env"
    if [ -f "$target" ] && [ "${OPT_FORCE:-}" != true ]; then
      tk_note "Kept existing ${target}"
      continue
    fi
    if tk_preview cp "$f" "$target"; then continue; fi
    cp "$f" "$target" && chmod 600 "$target"
    tk_note "Created ${target}"
    made=$((made + 1))
  done
  tk_note "Done: ${made} profile file(s) created. Edit them, then run validate-config --profile NAME."
}
tk_config_select() {
  local name="$1"
  if [ ! -f "${TK_CONFIG_DIR}/${name}.env" ] && [ ! -f "${TK_CONFIG_DIR}/${name}.env.example" ]; then
    tk_die "$E_CONFIG" "Profile '${name}' does not exist. Run list-config-profiles."
  fi
  if tk_preview "write ${name} to ${TK_CONFIG_DIR}/.active-profile"; then return 0; fi
  printf '%s\n' "$name" > "${TK_CONFIG_DIR}/.active-profile"
  tk_note "Active profile is now '${name}'. Scripts use it unless --profile or TK_PROFILE says otherwise."
}
# tk_config_check KEY RULE : validation helper used by validate-config.
tk_config_check() {
  local v; v="$(tk_cfg "$1")"
  printf '%s\n' "$v"
  case "$2" in
    set) [ -n "$v" ] ;;
    enum:*) case ",${2#enum:}," in *",${v},"*) return 0 ;; esac; return 1 ;;
    int) case "$v" in ''|*[!0-9]*) return 1 ;; esac ;;
    label) [[ "$v" =~ ^[a-z0-9]([-a-z0-9]*[a-z0-9])?$ ]] ;;
    host) [[ "$v" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]] ;;
    optional-host) [ -z "$v" ] || [[ "$v" =~ ^[A-Za-z0-9]([A-Za-z0-9.:-]*[A-Za-z0-9])?$ ]] ;;
  esac
}

# --- Small probes ---------------------------------------------------------------------
tk_env_value() { local v="${!1:-}"; [ -n "$v" ] || return 1; printf '%s\n' "$v"; }
tk_kubeconfig_files() {
  if [ -n "${OPT_KUBECONFIG:-}" ]; then printf '%s\n' "$OPT_KUBECONFIG"
  elif [ -n "${KUBECONFIG:-}" ]; then printf '%s\n' "$KUBECONFIG"
  else printf '%s\n' "${HOME}/.kube/config"; fi
}
tk_context_exists() {
  local c; c="$(tk_context_name)"
  [ "$c" != unknown ] || { printf 'no current context\n'; return 1; }
  kubectl ${OPT_KUBECONFIG:+"--kubeconfig=${OPT_KUBECONFIG}"} config get-contexts "$c" -o name 2>&1
}
tk_kubeconfig_private() {
  local files f bad=0
  files="$(tk_kubeconfig_files)"
  local IFS=:
  for f in $files; do
    [ -f "$f" ] || continue
    if [ -n "$(find "$f" -maxdepth 0 \( -perm -g+r -o -perm -o+r \) 2>/dev/null)" ]; then
      printf '%s is readable by group or others\n' "$f"; bad=1
    fi
  done
  return "$bad"
}

# --- Component detection ---------------------------------------------------------------
# tk_ready_summary NAMESPACE KIND SELECTOR : "name ready/desired" for each workload.
tk_ready_summary() {
  local ns="$1" kind="$2" sel="$3" tpl
  tpl='{{range .items}}{{.metadata.name}} {{if .status.numberReady}}{{.status.numberReady}}{{else}}{{or .status.readyReplicas 0}}{{end}}/{{if .status.desiredNumberScheduled}}{{.status.desiredNumberScheduled}}{{else}}{{or .spec.replicas 0}}{{end}} ready{{"\n"}}{{end}}'
  tk_tmpfile rs; printf '%s' "$tpl" > "$TK_TMPFILE"
  tk__kcmd 0 0 get "$kind" "--namespace=${ns}" "--selector=${sel}" -o "go-template-file=${TK_TMPFILE}"
  "${TK_CMD[@]}" 2>/dev/null
}
tk__exists() { tk__kcmd 0 0 get "$@" -o name; "${TK_CMD[@]}" >/dev/null 2>&1; }
# tk_component_state NAME : one line that says whether a platform component is
# installed, by whom (Helm, AKS add-on) and whether it is ready. Always exits 0
# unless the cluster cannot be read.
tk_component_state() {
  local ns out
  case "$1" in
    istio)
      ns="$(tk_cfg ISTIO_NAMESPACE istio-system)"
      if tk__exists namespace aks-istio-system; then
        out="$(tk_ready_summary aks-istio-system deployments 'app=istiod')"
        printf 'AKS-managed add-on (namespace aks-istio-system) %s\n' "$(printf '%s' "$out" | tr '\n' ' ')"
      elif out="$(tk_ready_summary "$ns" deployments 'app=istiod')" && [ -n "$out" ]; then
        printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"
      elif tk__exists crd virtualservices.networking.istio.io; then
        printf 'CRDs present but no istiod found in %s\n' "$ns"
      else printf 'not installed\n'; fi ;;
    keda)
      ns="$(tk_cfg KEDA_NAMESPACE keda)"
      if out="$(tk_ready_summary kube-system deployments 'app=keda-operator,kubernetes.azure.com/managedby=aks')" && [ -n "$out" ]; then
        printf 'AKS-managed add-on (namespace kube-system) %s\n' "$(printf '%s' "$out" | tr '\n' ' ')"
      elif out="$(tk_ready_summary "$ns" deployments 'app=keda-operator')" && [ -n "$out" ]; then
        printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"
      elif tk__exists crd scaledobjects.keda.sh; then
        printf 'CRDs present but no keda-operator found in %s\n' "$ns"
      else printf 'not installed\n'; fi ;;
    keycloak)
      ns="$(tk_cfg KEYCLOAK_NAMESPACE identity)"
      out="$(tk_ready_summary "$ns" statefulsets,deployments 'app.kubernetes.io/name=keycloak')"
      if [ -n "$out" ]; then printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"; else printf 'not installed in %s\n' "$ns"; fi ;;
    postgresql)
      ns="$(tk_cfg POSTGRES_NAMESPACE database)"
      out="$(tk_ready_summary "$ns" statefulsets 'app.kubernetes.io/name=postgresql')"
      if [ -n "$out" ]; then printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"; else printf 'not installed in %s (an external database may be in use)\n' "$ns"; fi ;;
    monitoring)
      ns="$(tk_cfg MONITORING_NAMESPACE monitoring)"
      if out="$(tk_ready_summary kube-system deployments 'rsName=ama-metrics')" && [ -n "$out" ]; then
        printf 'Azure Monitor managed Prometheus (kube-system) %s\n' "$(printf '%s' "$out" | tr '\n' ' ')"
      elif out="$(tk_ready_summary "$ns" statefulsets 'app.kubernetes.io/name=prometheus')" && [ -n "$out" ]; then
        printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"
      elif tk__exists crd prometheuses.monitoring.coreos.com; then
        printf 'Prometheus Operator CRDs present but no Prometheus found in %s\n' "$ns"
      else printf 'not installed\n'; fi ;;
    cert-manager)
      ns="$(tk_cfg CERT_MANAGER_NAMESPACE cert-manager)"
      out="$(tk_ready_summary "$ns" deployments 'app.kubernetes.io/instance=cert-manager')"
      if [ -n "$out" ]; then printf 'installed in %s: %s\n' "$ns" "$(printf '%s' "$out" | tr '\n' ' ')"; else printf 'not installed\n'; fi ;;
    metrics-server)
      if tk__exists apiservice v1beta1.metrics.k8s.io; then printf 'metrics API registered\n'; else printf 'not installed\n'; fi ;;
    gateway-api)
      if tk__exists crd gateways.gateway.networking.k8s.io; then printf 'CRDs installed\n'; else printf 'not installed\n'; fi ;;
    *) printf 'unknown component %s\n' "$1"; return 1 ;;
  esac
  return 0
}
# tk_component_installed NAME : true when tk_component_state does not say "not installed".
tk_component_installed() {
  local s; s="$(tk_component_state "$1")"
  printf '%s\n' "$s"
  case "$s" in "not installed"*|CRDs*|"Prometheus Operator CRDs"*) return 1 ;; esac
  return 0
}
# tk_component_managed NAME : true when the platform (AKS) manages the component.
tk_component_managed() {
  local s; s="$(tk_component_state "$1")"
  printf '%s\n' "$s"
  case "$s" in AKS-managed*|"Azure Monitor"*) return 0 ;; esac
  return 1
}

# tk_backup_kubeconfig DIR : copy the kubeconfig file(s) into DIR (owner-only).
tk_backup_kubeconfig() {
  local dir="$1" files f target n=0 stamp
  stamp="$(tk_stamp)"
  files="$(tk_kubeconfig_files)"
  mkdir -p "$dir" || tk_die "$E_GENERAL" "Cannot create ${dir}"
  local IFS=:
  for f in $files; do
    [ -f "$f" ] || { tk_warn "Kubeconfig not found: ${f}"; continue; }
    target="${dir}/kubeconfig-$(basename "$f")-${stamp}"
    if tk_preview cp "$f" "$target"; then continue; fi
    cp "$f" "$target" && chmod 600 "$target"
    printf '%s\n' "$target"
    n=$((n + 1))
  done
  tk_note "Backed up ${n} kubeconfig file(s). They contain credentials: keep them private."
}

# --- Cluster probes ----------------------------------------------------------------------
# tk_readyz_failures : individual API server readiness checks that are not ok.
tk_readyz_failures() {
  tk__kcmd 0 0 get '--raw=/readyz?verbose'
  "${TK_CMD[@]}" 2>&1 | grep -v -E '^\[\+\]|^readyz check passed|^$' || true
}
# tk_snapshot_support : say whether VolumeSnapshots can be used in this cluster.
tk_snapshot_support() {
  local n
  if ! tk__exists crd volumesnapshots.snapshot.storage.k8s.io; then
    printf 'not available (the VolumeSnapshot CRDs are not installed)\n'; return 1
  fi
  tk__kcmd 0 0 get volumesnapshotclasses -o name
  n="$("${TK_CMD[@]}" 2>/dev/null | grep -c .)"
  if [ "$n" -gt 0 ]; then printf 'available (%s VolumeSnapshotClass)\n' "$n"; return 0; fi
  printf 'CRDs installed but no VolumeSnapshotClass exists\n'; return 1
}
# tk_api_tcp_check : can this computer open an HTTPS connection to the API server?
# Certificate verification is skipped on purpose: this only tests reachability
# and no data is read. kubectl itself always verifies the certificate.
tk_api_tcp_check() {
  local url code
  url="$(tk_server_url)"
  [ -n "$url" ] || { printf 'no API server address in the kubeconfig\n'; return 1; }
  code="$(curl -sS -o /dev/null -m 10 --insecure -w '%{http_code}' "${url}/version" 2>&1)" || { printf '%s\n' "$code"; return 1; }
  printf 'HTTP %s from %s\n' "$code" "$url"
  [ "$code" != 000 ]
}

# tk_tcp_check HOST PORT [SECONDS] : can this computer open a TCP connection?
# Prints "open" or the reason; nothing is sent over the connection.
tk_tcp_check() {
  local host="$1" port="$2" secs="${3:-5}"
  case "$port" in ''|*[!0-9]*) printf 'invalid port: %s\n' "$port"; return 1 ;; esac
  if tk_with_timeout "$secs" bash -c 'exec 3<>"/dev/tcp/$0/$1"' "$host" "$port" 2>/dev/null; then
    printf 'open\n'
    return 0
  fi
  printf 'closed or unreachable (no connection within %ss)\n' "$secs"
  return 1
}

# tk_path_exists PATH : true when the file or folder exists on this computer.
tk_path_exists() { [ -e "$1" ]; }

# tk_image_pinned REFERENCE : true when an image reference names a fixed
# version: a digest (@sha256:...) or a tag other than "latest".
tk_image_pinned() {
  local ref="$1" last
  case "$ref" in *@sha256:*) return 0 ;; esac
  last="${ref##*/}"
  case "$last" in
    *:latest) return 1 ;;
    *:*) return 0 ;;
    *) return 1 ;;
  esac
}
