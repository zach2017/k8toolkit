#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# enable-mtls-permissive.sh - Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : CHANGE (modifies resources)
# Help      : ./enable-mtls-permissive.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='enable-mtls-permissive'
TK_PURPOSE='Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual TLS and plain text).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  enable-mtls-permissive  (version 1.0.0, category 23-mtls)

PURPOSE
  Set the mutual TLS mode of a namespace to PERMISSIVE (accept both mutual
  TLS and plain text).

SIMPLE EXPLANATION
  PERMISSIVE is the migration setting: the door accepts visitors with and
  without a badge, so that nothing breaks while workloads are still getting
  their sidecars.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-mtls-permissive.sh [OPTIONS]
  Windows       enable-mtls-permissive.bat [OPTIONS]
  PowerShell    .\enable-mtls-permissive.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the PeerAuthentication [default: default]
  --force               Go on although some running pods have no sidecar
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./enable-mtls-permissive.sh --namespace demo --dry-run
    ./enable-mtls-permissive.sh --namespace demo
  Windows
    enable-mtls-permissive.bat --namespace demo --dry-run
    enable-mtls-permissive.bat --namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl apply -f <generated manifest: PeerAuthentication>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Do not stay here. PERMISSIVE gives no protection against plain-text
  callers; move to STRICT once verify-mtls shows no plain-text traffic.
  Staged roll-out: enable-mtls-permissive, inject and restart workloads,
  verify-mtls, enable-mtls-strict, test-mtls-rejection.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get, create, patch peerauthentication

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  enable-namespace-mtls, get-mtls-status, verify-mtls, test-mtls-success,
  test-mtls-rejection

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'default' 'k8sname' 0 'Name of the PeerAuthentication'
tk_arg force flag '' '' 0 'Go on although some running pods have no sidecar'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_no_sidecar_pods <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_sidecar_pods="${TPL_no_sidecar_pods%$'\n'}"

IFS= read -r -d '' TPL_pa_ns <<'TK_BLOCK_EOF' || true
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  mtls:
    mode: %{mode}
TK_BLOCK_EOF
TPL_pa_ns="${TPL_pa_ns%$'\n'}"

main() {
  tk_guard_namespace "$(tk_value 'NS')"
  OPT_MODE=PERMISSIVE
  if [ "${OPT_MODE}" = STRICT ]; then
    OPT_BARE="$(tk_get_try tpl "${TPL_no_sidecar_pods}" pods)"
    if [ -n "${OPT_BARE}" ]; then
      if [ -z "${OPT_FORCE}" ]; then
        tk_fail 17 "These running pods have no sidecar and would be cut off: ${OPT_BARE}. Inject them first (restart-injected-deployment), or pass --force."
      fi
      tk_warn "Pods without a sidecar will be refused by workloads in $(tk_value 'NS'): ${OPT_BARE}"
    fi
  fi
  tk_apply "${TPL_pa_ns}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Namespace $(tk_value 'NS') is now PERMISSIVE. Verify: verify-mtls --namespace $(tk_value 'NS')"
  fi
}

tk_run main
