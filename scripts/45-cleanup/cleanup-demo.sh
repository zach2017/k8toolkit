#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# cleanup-demo.sh - Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.
#
# Category  : 45-cleanup (Cleanup)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : ./cleanup-demo.sh --help
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='cleanup-demo'
TK_PURPOSE='Remove what one demonstration created - its Helm releases, the objects the toolkit made in its namespace, test pods and load tests.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  cleanup-demo  (version 1.0.0, category 45-cleanup)

PURPOSE
  Remove what one demonstration created - its Helm releases, the objects the
  toolkit made in its namespace, test pods and load tests.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-demo.sh --demo VALUE [OPTIONS]
  Windows       cleanup-demo.bat --demo VALUE [OPTIONS]
  PowerShell    .\cleanup-demo.ps1 --demo VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --demo VALUE          Name of the demonstration as shown by
                        get-deployment-inventory (basic, istio, keycloak,
                        sso, mtls, keda, monitoring, complete ...)

OPTIONAL ARGUMENTS
  --include-platform    Also remove the demonstration's releases OUTSIDE its
                        namespace (Istio, KEDA, Keycloak, PostgreSQL,
                        monitoring) - only those this demonstration
                        installed
  --delete-namespace    Also delete the namespace, if it carries the
                        toolkit's label
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --help, -h, /?        Show this help and exit
  --version             Show the script version and exit
  --examples            Show usage examples and exit
  --explain             Explain what the script does and exit
  --profile VALUE       Configuration profile (kind, aks, generic, ...)
  --verbose             Show additional details
  --debug               Show diagnostic information (commands that run)
  --no-color            Disable terminal colors
  --non-interactive     Never prompt; fail instead of asking

EXAMPLES
  Linux/macOS
    ./cleanup-demo.sh --namespace demo --demo complete --dry-run
    ./cleanup-demo.sh --namespace demo --demo keda
    ./cleanup-demo.sh --namespace demo --demo complete --include-platform --delete-namespace
  Windows
    cleanup-demo.bat --namespace demo --demo complete --dry-run
    cleanup-demo.bat --namespace demo --demo keda
    cleanup-demo.bat --namespace demo --demo complete --include-platform --delete-namespace

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: stop-load-test --namespace <ns> [--context=<ctx>] [--dry-run]
  toolkit script: cleanup-load-tests --namespace <ns> --yes [--context=<ctx>] [--dry-run]
  toolkit script: cleanup-test-pods --namespace <ns> --yes [--context=<ctx>] [--dry-run]
  helm status <_v> --namespace=<_k>
  helm uninstall <_v> --namespace <_k> --wait
  kubectl delete
  deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found --wait=false (adds
  --dry-run=server with --dry-run)
  kubectl get customresourcedefinition virtualservices.networking.istio.io -o name
  kubectl delete
  virtualservices.networking.istio.io,destinationrules.networking.istio.io,serviceentries.networking.istio.io,peerauthentications.security.istio.io,requestauthentications.security.istio.io,authorizationpolicies.security.istio.io,telemetries.telemetry.istio.io
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found (adds
  --dry-run=server with --dry-run)
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  kubectl delete scaledobjects.keda.sh,scaledjobs.keda.sh,triggerauthentications.keda.sh
  --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found (adds
  --dry-run=server with --dry-run)
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl delete namespace <ns> --wait=false (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Everything the demonstration installed stops. With
  --include-platform the service mesh, the identity provider and monitoring
  installed by the demonstration are removed too..
  Administrator permissions: not required.
  Releases in the demonstration's namespace are removed after ONE
  confirmation. With --include-platform every shared component asks again,
  one by one, unless you passed --yes.
  Releases and objects that existed before the demonstration, or were
  created by something else, are not touched: only inventory entries of this
  demonstration and objects with the toolkit's label count.
  System namespaces are refused.
  --dry-run asks the API server what would be deleted and changes nothing.
  Secrets are kept so that passwords you may still need are not lost; delete
  them with delete-secret.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)
  delete
  deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies
  get, list customresourcedefinition
  delete virtualservices
  delete scaledobjects
  get, list namespace
  delete namespace

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-deployment-inventory, cleanup-test-pods, cleanup-load-tests,
  cleanup-demo-hosts, cleanup-complete-demo, uninstall-helm-release

EXIT CODES
  0   Success
  1   General error
  2   Invalid arguments
  3   Missing prerequisite
  4   Cluster unavailable
  5   Permission denied
  6   Resource missing
  7   Timeout
  8   Validation failure
  9   Deployment failure
  10  Authentication failure
  11  Network failure
  12  TLS or certificate failure
  13  Helm failure
  14  Configuration failure
  15  Health check failure
  16  Unsupported operation
  17  Resource conflict
  18  User cancellation
  19  Partial success
  20  Warning promoted to failure
  130 Interrupted with Ctrl+C

DOCUMENTATION
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
TK_HELP_EOF

tk_begin
tk_arg demo value '' 'name' 1 'Name of the demonstration as shown by get-deployment-inventory (basic, istio, keycloak, sso, mtls, keda, monitoring, complete ...)'
tk_arg include-platform flag '' '' 0 'Also remove the demonstration'\''s releases OUTSIDE its namespace (Istio, KEDA, Keycloak, PostgreSQL, monitoring) - only those this demonstration installed'
tk_arg delete-namespace flag '' '' 0 'Also delete the namespace, if it carries the toolkit'\''s label'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  tk_guard_namespace "$(tk_value 'NS')"
  OPT_OWN="$(tk_get_try fn tk_inventory_rows "${OPT_DEMO}" "$(tk_value 'NS')")"
  OPT_ALL="$(tk_get_try fn tk_inventory_rows "${OPT_DEMO}")"
  tk_note "Demonstration '${OPT_DEMO}', namespace $(tk_value 'NS'). Only resources this toolkit created are removed."
  if [ -z "${OPT_ALL}" ]; then
    tk_note "The inventory on this computer lists no Helm release for demonstration '${OPT_DEMO}' in this cluster (get-deployment-inventory)."
  fi
  OPT_WASYES="${OPT_YES}"
  tk_confirm "Remove the resources of demonstration '${OPT_DEMO}' from namespace $(tk_value 'NS')."
  OPT_YES=true
  a=(stop-load-test --namespace "$(tk_value 'NS')")
  true && a+=("--context=$(tk_value 'CTX')")
  [ -n "${OPT_DRY_RUN}" ] && a+=(--dry-run)
  tk_trycall "${a[@]}"
  a=(cleanup-load-tests --namespace "$(tk_value 'NS')" --yes)
  true && a+=("--context=$(tk_value 'CTX')")
  [ -n "${OPT_DRY_RUN}" ] && a+=(--dry-run)
  tk_trycall "${a[@]}"
  a=(cleanup-test-pods --namespace "$(tk_value 'NS')" --yes)
  true && a+=("--context=$(tk_value 'CTX')")
  [ -n "${OPT_DRY_RUN}" ] && a+=(--dry-run)
  tk_trycall "${a[@]}"
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    if tk_ok h status "${_v}" "--namespace=${_k}"; then
      tk_helm_uninstall "${_v}" "${_k}"
    else
      tk_note "Release ${_v} is already gone from namespace ${_k}."
    fi
    tk_inventory_forget "${OPT_DEMO}" "${_k}" "${_v}"
  done < <(tk_items "${OPT_OWN}")
  tk_mutate "Delete the objects the toolkit created directly in namespace $(tk_value 'NS') (label app.kubernetes.io/managed-by=k8s-platform-toolkit)" delete 'deployments,statefulsets,jobs,cronjobs,services,configmaps,serviceaccounts,roles,rolebindings,horizontalpodautoscalers,poddisruptionbudgets,networkpolicies' --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found --wait=false
  if tk_ok k get customresourcedefinition virtualservices.networking.istio.io -o name; then
    tk_mutate "Delete the Istio objects the toolkit created directly in namespace $(tk_value 'NS')" delete 'virtualservices.networking.istio.io,destinationrules.networking.istio.io,serviceentries.networking.istio.io,peerauthentications.security.istio.io,requestauthentications.security.istio.io,authorizationpolicies.security.istio.io,telemetries.telemetry.istio.io' --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found
  fi
  if tk_ok k get customresourcedefinition scaledobjects.keda.sh -o name; then
    tk_mutate "Delete the KEDA objects the toolkit created directly in namespace $(tk_value 'NS')" delete 'scaledobjects.keda.sh,scaledjobs.keda.sh,triggerauthentications.keda.sh' --selector=app.kubernetes.io/managed-by=k8s-platform-toolkit --ignore-not-found
  fi
  if [ -n "${OPT_INCLUDE_PLATFORM}" ]; then
    while IFS= read -r _i; do
      [ -z "$_i" ] && continue
      _k="${_i%%=*}"; _v="${_i#*=}"
      if [ "${_k}" != "$(tk_value 'NS')" ]; then
        if tk_ok h status "${_v}" "--namespace=${_k}"; then
          OPT_YES="${OPT_WASYES}"
          tk_helm_uninstall "${_v}" "${_k}"
          OPT_YES=true
        else
          tk_note "Release ${_v} is already gone from namespace ${_k}."
        fi
        tk_inventory_forget "${OPT_DEMO}" "${_k}" "${_v}"
      fi
    done < <(tk_items "${OPT_ALL}")
  else
    while IFS= read -r _i; do
      [ -z "$_i" ] && continue
      _k="${_i%%=*}"; _v="${_i#*=}"
      if [ "${_k}" != "$(tk_value 'NS')" ]; then
        tk_note "Kept (shared platform, installed by this demonstration): release ${_v} in namespace ${_k}. Remove it with --include-platform or its own uninstall script."
      fi
    done < <(tk_items "${OPT_ALL}")
  fi
  if [ -n "${OPT_DELETE_NAMESPACE}" ]; then
    OPT_NSOWN="$(tk_get_try ctpl '{{with .metadata.labels}}{{index . "app.kubernetes.io/managed-by"}}{{end}}' namespace "$(tk_value 'NS')")"
    if [ "${OPT_NSOWN}" = k8s-platform-toolkit ]; then
      tk_cmutate "Delete namespace $(tk_value 'NS')" delete namespace "$(tk_value 'NS')" --wait=false
    else
      tk_warn "Namespace $(tk_value 'NS') does not carry the toolkit's label, so it is NOT deleted. Delete it yourself if you are sure (delete-namespace)."
    fi
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Kept on purpose: Secrets and PersistentVolumeClaims in namespace $(tk_value 'NS') (your data). List them with get-secrets and get-persistent-volume-claims."
    tk_note 'Local files: hosts entries (cleanup-demo-hosts), ./certificates, ./secrets and ./backups are yours to remove.'
  fi
}

tk_run main
