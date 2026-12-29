#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-self-signed-issuer.sh - Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : ./create-self-signed-issuer.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-self-signed-issuer'
TK_PURPOSE='Create a self-signed issuer - certificates that sign themselves, for bootstrapping a CA or quick tests.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-self-signed-issuer  (version 1.0.0, category 38-certificates)

PURPOSE
  Create a self-signed issuer - certificates that sign themselves, for
  bootstrapping a CA or quick tests.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-self-signed-issuer.sh [OPTIONS]
  Windows       create-self-signed-issuer.bat [OPTIONS]
  PowerShell    .\create-self-signed-issuer.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the issuer [default: selfsigned]
  --cluster             Create a ClusterIssuer (usable from every namespace)
                        instead of an Issuer in one namespace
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
    ./create-self-signed-issuer.sh --namespace demo --dry-run
    ./create-self-signed-issuer.sh --namespace demo
    ./create-self-signed-issuer.sh --cluster
  Windows
    create-self-signed-issuer.bat --namespace demo --dry-run
    create-self-signed-issuer.bat --namespace demo
    create-self-signed-issuer.bat --cluster

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition issuers.cert-manager.io -o name
  kubectl apply -f <generated manifest: %{kind}>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A self-signed certificate is trusted by nobody: every client must be told
  to trust exactly that certificate. Use this issuer to create a CA
  certificate, then issue everything else from a CA issuer
  (create-ca-issuer).
  Needs cert-manager (install-cert-manager).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch %{kind}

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
  create-ca-issuer, create-certificate, get-issuers, get-cluster-issuers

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'selfsigned' 'k8sname' 0 'Name of the issuer'
tk_arg cluster flag '' '' 0 'Create a ClusterIssuer (usable from every namespace) instead of an Issuer in one namespace'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_issuer_selfsigned <<'TK_BLOCK_EOF' || true
apiVersion: cert-manager.io/v1
kind: %{kind}
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selfSigned: {}
TK_BLOCK_EOF
TPL_issuer_selfsigned="${TPL_issuer_selfsigned%$'\n'}"

main() {
  local _i _k _v
  if ! tk_ok k get customresourcedefinition issuers.cert-manager.io -o name; then
    tk_fail 6 'cert-manager is not installed (no Issuer CRD). Run install-cert-manager first.'
  fi
  if [ -n "${OPT_CLUSTER}" ]; then
    OPT_KIND=ClusterIssuer
    tk_capply "${TPL_issuer_selfsigned}"
  else
    OPT_KIND=Issuer
    tk_apply "${TPL_issuer_selfsigned}"
  fi
}

tk_run main
