#!/usr/bin/env bash
# =============================================================================
# tk-tools.sh - wrappers for Helm, Azure CLI, istioctl, and for calling other
# toolkit scripts (orchestration with resume support).
# =============================================================================
# shellcheck disable=SC2034

# --- Helm --------------------------------------------------------------------------
TK_HELM_MAJOR=""
tk_helm_major() {
  if [ -z "$TK_HELM_MAJOR" ]; then
    TK_HELM_MAJOR="$(helm version --template '{{.Version}}' 2>/dev/null | sed -e 's/^v//' -e 's/\..*//')"
    case "$TK_HELM_MAJOR" in ''|*[!0-9]*) TK_HELM_MAJOR=3 ;; esac
  fi
  printf '%s' "$TK_HELM_MAJOR"
}
tk__helm_cmd() {
  TK_CMD=(helm)
  [ -n "${OPT_KUBECONFIG:-}" ] && TK_CMD[${#TK_CMD[@]}]="--kubeconfig=${OPT_KUBECONFIG}"
  [ -n "${OPT_CONTEXT:-}" ] && TK_CMD[${#TK_CMD[@]}]="--kube-context=${OPT_CONTEXT}"
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
}
tk__helm_exec() { # ABORT ARGS...
  local abort="$1" errf
  shift
  tk__helm_cmd "$@"
  tk_debug "run: ${TK_CMD[*]}"
  tk_tmpfile herr; errf="$TK_TMPFILE"
  "${TK_CMD[@]}" 2>"$errf"; TK_RC=$?
  TK_ERR="$(cat "$errf")"
  if [ "$TK_RC" -ne 0 ]; then
    TK_CLASS="$(tk_kube_classify "$TK_ERR" "$TK_RC")"
    [ "$TK_CLASS" = "$E_GENERAL" ] && TK_CLASS="$E_HELM"
    case "$TK_ERR" in *"release: not found"*|*"not found"*) TK_CLASS="$E_NOTFOUND" ;; esac
    if [ "$abort" = 1 ]; then
      [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
      case "$TK_CLASS" in
        "$E_HELM") tk_note "HINT: Helm reported a failure. Run check-helm-errors and get-helm-release-history." ;;
        *) tk_kube_hint "$TK_CLASS" ;;
      esac
      exit "$TK_CLASS"
    fi
    return "$TK_RC"
  fi
  [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
  return 0
}
tk_helm()     { tk__helm_exec 1 "$@"; }
tk_helm_try() { tk__helm_exec 0 "$@"; return 0; }
tk_helm_ok()  { tk__helm_exec 0 "$@" >/dev/null; }

# tk_chart_source COMPONENT : decide where the chart comes from and print the
# chart reference for "helm install". A chart of the toolkit itself is the
# folder helm/<chart>. For every other chart the air-gapped settings count:
#   AIRGAP_CHART_DIR       folder with <chart>-<version>.tgz files
#   INTERNAL_HELM_OCI      oci://registry.example.com/charts
#   INTERNAL_HELM_REPO_URL classic chart repository mirror
tk_chart_source() {
  local comp="$1" chart version repo_name repo_url dir oci mirror
  chart="$(tk_ver "$comp" chart)" || exit $?
  # The toolkit's own charts (no repository in versions.yaml) are installed
  # straight from the helm/ folder - in every network, also an air-gapped one.
  repo_url="$(tk_yaml2 "${TK_CONFIG_DIR}/versions.yaml" "$comp" repo_url)"
  if [ -z "$repo_url" ] && [ -f "${TK_ROOT}/helm/${chart}/Chart.yaml" ]; then
    printf '%s' "${TK_ROOT}/helm/${chart}"; return 0
  fi
  version="${OPT_CHART_VERSION:-$(tk_ver "$comp" chart_version)}" || exit $?
  dir="$(tk_cfg AIRGAP_CHART_DIR)"; oci="$(tk_cfg INTERNAL_HELM_OCI)"; mirror="$(tk_cfg INTERNAL_HELM_REPO_URL)"
  if [ -n "$dir" ]; then
    [ -f "${dir}/${chart}-${version}.tgz" ] || tk_die "$E_NOTFOUND" "Offline chart not found: ${dir}/${chart}-${version}.tgz (run download-required-charts on a connected machine)."
    printf '%s' "${dir}/${chart}-${version}.tgz"; return 0
  fi
  if [ -n "$oci" ]; then printf '%s/%s' "${oci%/}" "$chart"; return 0; fi
  repo_name="$(tk_ver "$comp" repo_name)" || exit $?
  repo_url="$(tk_ver "$comp" repo_url)" || exit $?
  [ -n "$mirror" ] && repo_url="$mirror"
  case "$repo_url" in
    oci://*) printf '%s/%s' "${repo_url%/}" "$chart"; return 0 ;;
  esac
  if [ "${OPT_DRY_RUN:-}" != true ] || ! helm repo list 2>/dev/null | awk '{print $1}' | grep -x -- "$repo_name" > /dev/null; then
    tk_debug "helm repo add ${repo_name} ${repo_url}"
    helm repo add "$repo_name" "$repo_url" --force-update >/dev/null 2>&1 \
      || tk_die "$E_NETWORK" "Cannot add Helm repository ${repo_url}. In restricted networks set INTERNAL_HELM_REPO_URL, INTERNAL_HELM_OCI or AIRGAP_CHART_DIR (see docs/35-Air-Gapped-Installation.md)."
    helm repo update "$repo_name" >/dev/null 2>&1 || tk_warn "Could not refresh Helm repository ${repo_name}; using the cached index."
  fi
  printf '%s/%s' "$repo_name" "$chart"
}

# tk_helm_install RELEASE CHART-REF NAMESPACE VERSION [EXTRA HELM ARGS...]
# Idempotent: installs or upgrades. Supports --dry-run (server), --values,
# --timeout. Never uses "latest": a version is always passed when known.
tk_helm_install() {
  local release="$1" chart="$2" ns="$3" version="$4" f secs
  shift 4
  tk__helm_cmd upgrade --install "$release" "$chart" "--namespace=${ns}" --create-namespace
  [ -n "$version" ] && TK_CMD[${#TK_CMD[@]}]="--version=${version}"
  if [ -n "${OPT_VALUES:-}" ]; then
    while IFS= read -r f; do [ -n "$f" ] && TK_CMD[${#TK_CMD[@]}]="--values=${f}"; done <<TK_VALUES
${OPT_VALUES}
TK_VALUES
  fi
  secs="${OPT_TIMEOUT:-300}"
  if [ "${OPT_NO_WAIT:-}" != true ]; then
    TK_CMD[${#TK_CMD[@]}]="--wait"; TK_CMD[${#TK_CMD[@]}]="--timeout=${secs}s"
  fi
  if [ "${OPT_ROLLBACK_ON_FAILURE:-}" = true ]; then
    if [ "$(tk_helm_major)" -ge 4 ]; then TK_CMD[${#TK_CMD[@]}]="--rollback-on-failure"
    else TK_CMD[${#TK_CMD[@]}]="--atomic"; fi
  fi
  [ "${OPT_DRY_RUN:-}" = true ] && TK_CMD[${#TK_CMD[@]}]="--dry-run=server"
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
  OPT_NAMESPACE_SAVED="${OPT_NAMESPACE:-}"; OPT_NAMESPACE="$ns"
  tk_banner "Install or upgrade Helm release '${release}' (chart ${chart}${version:+ ${version}})" 1 0
  OPT_NAMESPACE="$OPT_NAMESPACE_SAVED"
  tk_debug "run: ${TK_CMD[*]}"
  tk_tmpfile herr; f="$TK_TMPFILE"
  "${TK_CMD[@]}" 2>"$f"; TK_RC=$?
  TK_ERR="$(cat "$f")"
  [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
  if [ "$TK_RC" -ne 0 ]; then
    TK_CLASS="$(tk_kube_classify "$TK_ERR" "$TK_RC")"
    case "$TK_ERR" in
      *"timed out"*|*"context deadline exceeded"*) TK_CLASS="$E_TIMEOUT" ;;
      *"cluster unreachable"*) TK_CLASS="$E_CLUSTER" ;;
      *"invalid ownership metadata"*|*"cannot be imported into the current release"*|*"exists and cannot be imported"*) TK_CLASS="$E_CONFLICT" ;;
    esac
    [ "$TK_CLASS" = "$E_GENERAL" ] && TK_CLASS="$E_HELM"
    tk_note "HINT: the release may be in a failed state. Run get-helm-release-status --release ${release} --namespace ${ns}, then check-helm-errors."
    exit "$TK_CLASS"
  fi
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_note "DRY RUN: Helm rendered the chart and the API server checked it. Nothing was changed."
  else
    tk_inventory_add helm-release "$ns" "$release"
    tk_note "Done: release '${release}' is deployed in namespace '${ns}'."
  fi
}
# tk_helm_component COMPONENT [EXTRA HELM ARGS...] : install a pinned component
# described in config/versions.yaml (release, namespace_key, chart, chart_version).
tk_helm_component() {
  local comp="$1" release ns_key ns chart version values
  shift
  release="${OPT_RELEASE:-$(tk_ver "$comp" release)}" || exit $?
  ns="${OPT_NAMESPACE:-}"
  if [ -z "$ns" ] || ! tk_was_set namespace; then
    ns_key="$(tk_yaml2 "${TK_CONFIG_DIR}/versions.yaml" "$comp" namespace_key)"
    if [ -n "$ns_key" ]; then ns="$(tk_cfg "$ns_key" "$(tk_ver "$comp" namespace)")"
    else ns="$(tk_ver "$comp" namespace)" || exit $?; fi
  fi
  chart="$(tk_chart_source "$comp")" || exit $?
  version="${OPT_CHART_VERSION:-$(tk_ver "$comp" chart_version)}" || exit $?
  values="${TK_ROOT}/config/values/${comp}.yaml"
  if [ -f "$values" ]; then set -- "--values=${values}" "$@"; fi
  values="${TK_ROOT}/config/values/${comp}.$(tk_cfg PLATFORM generic).yaml"
  if [ -f "$values" ]; then set -- "$@" "--values=${values}"; fi
  tk_helm_install "$release" "$chart" "$ns" "$version" "$@"
}
# tk_helm_uninstall RELEASE NAMESPACE : remove a release after confirmation.
tk_helm_uninstall() {
  local release="$1" ns="$2"
  OPT_NAMESPACE_SAVED="${OPT_NAMESPACE:-}"; OPT_NAMESPACE="$ns"
  tk_banner "Uninstall Helm release '${release}'" 1 1
  OPT_NAMESPACE="$OPT_NAMESPACE_SAVED"
  if ! tk_helm_ok status "$release" "--namespace=${ns}"; then
    tk_note "Release '${release}' is not installed in namespace '${ns}'. Nothing to do."
    return 0
  fi
  tk_confirm "About to uninstall Helm release '${release}' from namespace '${ns}'."
  if [ "${OPT_DRY_RUN:-}" = true ]; then
    tk_helm uninstall "$release" "--namespace=${ns}" --dry-run
    tk_note "DRY RUN: nothing was removed."
    return 0
  fi
  tk_helm uninstall "$release" "--namespace=${ns}" --wait "--timeout=${OPT_TIMEOUT:-300}s"
  tk_note "Done: release '${release}' was removed. CRDs and PersistentVolumeClaims are kept unless you remove them yourself."
}

# tk_helm_repo_add NAME URL : add (or refresh) a chart repository. A password
# is read from --password-file or a hidden prompt and handed to Helm on
# standard input, never on the command line.
tk_helm_repo_add() {
  local name="$1" url="$2" pw
  case "$url" in
    oci://*) tk_die "$E_ARGS" "OCI registries are not added as repositories. Use the oci:// address directly as the chart, and sign in with: helm registry login" ;;
    http://*) tk_warn "The repository address uses plain http: charts and credentials travel unencrypted." ;;
  esac
  if [ -n "${OPT_USERNAME:-}" ]; then
    pw="$(tk_secret_value "${OPT_PASSWORD_FILE:-}" "Password for ${OPT_USERNAME} at ${url}")" || exit $?
    printf '%s' "$pw" | helm repo add "$name" "$url" --force-update --username "$OPT_USERNAME" --password-stdin
    TK_RC=$?
    pw=""
  else
    helm repo add "$name" "$url" --force-update
    TK_RC=$?
  fi
  if [ "$TK_RC" -ne 0 ]; then
    tk_note "HINT: check the address and your network. In restricted networks use an internal mirror (INTERNAL_HELM_REPO_URL) or offline charts (AIRGAP_CHART_DIR)."
    exit "$E_NETWORK"
  fi
}

# tk_kdiff FILE : show what "kubectl apply -f FILE" would change (server-side
# diff). kubectl hides Secret values in the diff by itself.
tk_kdiff() {
  local file="$1" out
  tk_tmpfile diff; out="$TK_TMPFILE"
  tk__kcmd 1 2 diff -f "$file"
  tk_debug "run: ${TK_CMD[*]}"
  "${TK_CMD[@]}" > "$out" 2> "${out}.err"; TK_RC=$?
  case "$TK_RC" in
    0) tk_say "No differences: the cluster already matches." ;;
    1) cat "$out"
       tk_note ""
       tk_note "Differences found (lines starting with - are removed, + are added). Nothing was changed." ;;
    *) cat "${out}.err" >&2
       TK_ERR="$(cat "${out}.err")"
       TK_CLASS="$(tk_kube_classify "$TK_ERR" "$TK_RC")"
       tk_kube_hint "$TK_CLASS"
       exit "$TK_CLASS" ;;
  esac
  return 0
}

# --- Azure CLI ------------------------------------------------------------------------
# tk_az ARGS... : run az with the selected subscription and output format.
tk_az() {
  local errf fmt
  TK_CMD=(az)
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
  [ -n "${OPT_SUBSCRIPTION:-}" ] && { TK_CMD[${#TK_CMD[@]}]="--subscription"; TK_CMD[${#TK_CMD[@]}]="$OPT_SUBSCRIPTION"; }
  case "${OPT_OUTPUT:-table}" in
    json) fmt=json ;; yaml) fmt=yaml ;; csv) fmt=tsv ;; none) fmt=none ;; *) fmt=table ;;
  esac
  case " ${TK_CMD[*]} " in *" -o "*|*" --output "*|*" --query-examples "*) ;; *) TK_CMD[${#TK_CMD[@]}]="--output"; TK_CMD[${#TK_CMD[@]}]="$fmt" ;; esac
  TK_CMD[${#TK_CMD[@]}]="--only-show-errors"
  tk_debug "run: ${TK_CMD[*]}"
  tk_tmpfile azerr; errf="$TK_TMPFILE"
  "${TK_CMD[@]}" 2>"$errf"; TK_RC=$?
  TK_ERR="$(cat "$errf")"
  if [ "$TK_RC" -ne 0 ]; then
    [ -n "$TK_ERR" ] && printf '%s\n' "$TK_ERR" >&2
    case "$TK_ERR" in
      *"az login"*|*"AADSTS"*|*"not logged in"*|*"No subscription found"*|*"expired"*) tk_note "HINT: sign in first with azure-login."; exit "$E_AUTH" ;;
      *"AuthorizationFailed"*|*"does not have authorization"*|*"Forbidden"*) tk_note "HINT: your Azure account lacks the required role. Ask for Reader on the resource group at minimum."; exit "$E_PERM" ;;
      *"ResourceNotFound"*|*"ResourceGroupNotFound"*|*"was not found"*|*"could not be found"*) exit "$E_NOTFOUND" ;;
      *"Failed to resolve"*|*"Max retries exceeded"*|*"Connection aborted"*|*"timed out"*) exit "$E_NETWORK" ;;
    esac
    exit "$E_GENERAL"
  fi
  return 0
}
# tk_az_try ARGS... : like tk_az with a fixed TSV query; never aborts.
tk_az_try() {
  local errf
  TK_CMD=(az)
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
  [ -n "${OPT_SUBSCRIPTION:-}" ] && { TK_CMD[${#TK_CMD[@]}]="--subscription"; TK_CMD[${#TK_CMD[@]}]="$OPT_SUBSCRIPTION"; }
  TK_CMD[${#TK_CMD[@]}]="--only-show-errors"
  tk_tmpfile azerr; errf="$TK_TMPFILE"
  "${TK_CMD[@]}" 2>"$errf"; TK_RC=$?
  TK_ERR="$(cat "$errf")"
  return 0
}

# --- istioctl -----------------------------------------------------------------------
tk_istioctl() {
  TK_CMD=(istioctl)
  [ -n "${OPT_KUBECONFIG:-}" ] && TK_CMD[${#TK_CMD[@]}]="--kubeconfig=${OPT_KUBECONFIG}"
  [ -n "${OPT_CONTEXT:-}" ] && TK_CMD[${#TK_CMD[@]}]="--context=${OPT_CONTEXT}"
  TK_CMD[${#TK_CMD[@]}]="--istioNamespace=$(tk_cfg ISTIO_NAMESPACE istio-system)"
  while [ $# -gt 0 ]; do TK_CMD[${#TK_CMD[@]}]="$1"; shift; done
  tk_debug "run: ${TK_CMD[*]}"
  "${TK_CMD[@]}"
  TK_RC=$?
  [ "$TK_RC" -ne 0 ] && tk_die "$E_GENERAL" "istioctl failed (exit ${TK_RC})."
  return 0
}

# --- Calling other toolkit scripts ------------------------------------------------
# tk_script_path NAME : full path of another task script (same platform).
tk_script_path() {
  local name="$1" dir
  dir="$(awk -F '\t' -v n="$name" '$1 == n { print $2; exit }' "${TK_COMMON_DIR}/script-map.tsv" 2>/dev/null)"
  [ -n "$dir" ] || tk_die "$E_GENERAL" "Unknown toolkit script: ${name}"
  printf '%s/%s/%s.sh' "$TK_ROOT" "$dir" "$name"
}
tk__call_env() {
  [ -n "${TK_PROFILE_NAME:-}" ] && export TK_PROFILE="$TK_PROFILE_NAME"
  [ -n "${OPT_CONTEXT:-}" ] && export KUBE_CONTEXT="$OPT_CONTEXT"
  [ -n "${OPT_KUBECONFIG:-}" ] && export KUBECONFIG="$OPT_KUBECONFIG"
  [ "${OPT_YES:-}" = true ] && export TK_ASSUME_YES=1
  [ "${OPT_DRY_RUN:-}" = true ] && export TK_DRY_RUN=1
  [ "${OPT_NON_INTERACTIVE:-}" = true ] && export TK_NON_INTERACTIVE=1
  [ "${OPT_DEBUG:-}" = true ] && export TK_DEBUG=1
  [ "${OPT_NO_COLOR:-}" = true ] && export NO_COLOR=1
  return 0
}
# tk_call NAME ARGS... : run another script; stop when it fails.
tk_call() {
  local name="$1" path
  shift
  path="$(tk_script_path "$name")" || exit $?
  tk__call_env
  tk_debug "call: ${name} $*"
  ( TK_LIB_LOADED="" TK_NO_TRAPS="" bash "$path" "$@" )
  TK_RC=$?
  [ "$TK_RC" -ne 0 ] && tk_die "$TK_RC" "Step failed: ${name} (exit ${TK_RC})."
  return 0
}
# tk_trycall NAME ARGS... : run another script; exit code stays in TK_RC.
tk_trycall() {
  local name="$1" path
  shift
  path="$(tk_script_path "$name")" || exit $?
  tk__call_env
  tk_debug "call: ${name} $*"
  ( TK_LIB_LOADED="" bash "$path" "$@" )
  TK_RC=$?
  return 0
}

# --- Orchestration with resume ------------------------------------------------------
TK_STEPS_STATE=""; TK_STEPS_STARTED=""; TK_STEPS_STOPPED=""; TK_STEPS_DONE=0; TK_STEPS_SKIPPED=0
# tk_steps_begin NAME : prepare the state file used by --resume.
tk_steps_begin() {
  local ctx
  ctx="$(tk_context_name | tr -c 'A-Za-z0-9._-' '_')"
  mkdir -p "${TK_ROOT}/output/state" || tk_die "$E_GENERAL" "Cannot create ${TK_ROOT}/output/state"
  TK_STEPS_STATE="${TK_ROOT}/output/state/$1.${ctx}.state"
  export TK_DEMO="$1"
  if [ "${OPT_RESUME:-}" != true ] && [ "${OPT_DRY_RUN:-}" != true ]; then : > "$TK_STEPS_STATE"; fi
  [ -z "${OPT_START_AT:-}" ] && TK_STEPS_STARTED=1
  tk_note "Target context: $(tk_context_name)   Cluster: $(tk_server_url)"
}
# tk_step ID TITLE SCRIPT ARGS... : run one step unless it is skipped.
tk_step() {
  local id="$1" title="$2" s
  shift 2
  if [ -z "$TK_STEPS_STARTED" ]; then
    if [ "$id" = "$OPT_START_AT" ]; then TK_STEPS_STARTED=1
    else tk_note "[step ${id}] skipped (before --start-at ${OPT_START_AT}): ${title}"; TK_STEPS_SKIPPED=$((TK_STEPS_SKIPPED + 1)); return 0; fi
  fi
  if [ -n "$TK_STEPS_STOPPED" ]; then
    tk_note "[step ${id}] skipped (after --stop-after ${OPT_STOP_AFTER}): ${title}"; TK_STEPS_SKIPPED=$((TK_STEPS_SKIPPED + 1)); return 0
  fi
  case ",${OPT_SKIP:-}," in
    *",${id},"*) tk_note "[step ${id}] skipped (--skip): ${title}"; TK_STEPS_SKIPPED=$((TK_STEPS_SKIPPED + 1)); return 0 ;;
  esac
  if [ "${OPT_RESUME:-}" = true ] && [ -f "$TK_STEPS_STATE" ] && grep -qx "$id" "$TK_STEPS_STATE"; then
    tk_note "[step ${id}] already done (--resume): ${title}"; TK_STEPS_SKIPPED=$((TK_STEPS_SKIPPED + 1)); return 0
  fi
  printf '\n%s[step %s] %s%s\n' "$TK_C_BLU" "$id" "$title" "$TK_C_OFF" >&2
  tk_trycall "$@"
  if [ "$TK_RC" -ne 0 ]; then
    tk_error "Step ${id} failed: $1 (exit ${TK_RC})."
    tk_note "Fix the problem, then continue with: --resume   (or --start-at ${id})"
    tk_note "Steps completed before the failure are recorded in ${TK_STEPS_STATE}"
    exit "$E_PARTIAL"
  fi
  [ "${OPT_DRY_RUN:-}" = true ] || printf '%s\n' "$id" >> "$TK_STEPS_STATE"
  TK_STEPS_DONE=$((TK_STEPS_DONE + 1))
  [ "$id" = "${OPT_STOP_AFTER:-}" ] && TK_STEPS_STOPPED=1
  s=0
  return "$s"
}
tk_steps_end() {
  if [ -z "$TK_STEPS_STARTED" ]; then
    tk_die "$E_ARGS" "--start-at ${OPT_START_AT} does not match any step id."
  fi
  tk_note ""
  tk_note "Finished: ${TK_STEPS_DONE} step(s) run, ${TK_STEPS_SKIPPED} skipped."
}
