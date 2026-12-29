#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-current-user.sh - Show who the cluster thinks you are and what you may do.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : ./check-current-user.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-current-user'
TK_PURPOSE='Show who the cluster thinks you are and what you may do.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-current-user  (version 1.0.0, category 15-rbac)

PURPOSE
  Show who the cluster thinks you are and what you may do.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script inspects the
  permission rules and tells you PASS or FAIL for each thing it looked at.
  It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-current-user.sh [OPTIONS]
  Windows       check-current-user.bat [OPTIONS]
  PowerShell    .\check-current-user.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
  --output-file VALUE   Save the result to this file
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
    ./check-current-user.sh --namespace demo
    ./check-current-user.sh --namespace demo --output json
  Windows
    check-current-user.bat --namespace demo
    check-current-user.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl auth whoami -o go-template=<fields>
  kubectl auth can-i list pods
  kubectl auth can-i get pods/log
  kubectl auth can-i create pods/exec
  kubectl auth can-i create deployments.apps
  kubectl auth can-i get secrets
  kubectl auth can-i create rolebindings.rbac.authorization.k8s.io
  kubectl auth can-i list nodes --all-namespaces
  kubectl auth can-i create namespaces --all-namespaces
  kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io --all-namespaces
  kubectl auth can-i create clusterrolebindings.rbac.authorization.k8s.io --all-namespaces

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  'no' answers are information, not failures. Many toolkit scripts work with
  read-only access.
  'kubectl auth whoami' needs Kubernetes 1.28 or newer; on older clusters
  the name is shown as UNKNOWN.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  create selfsubjectaccessreviews / selfsubjectrulesreviews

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

RELATED SCRIPTS
  check-cluster-permissions, get-effective-permissions,
  check-required-permissions, get-current-context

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/reference/access-authn-authz/rbac/
  https://kubernetes.io/docs/reference/access-authn-authz/authorization/
  https://kubernetes.io/docs/concepts/security/rbac-good-practices/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_whoami_user <<'TK_BLOCK_EOF' || true
{{.status.userInfo.username}}
TK_BLOCK_EOF
TPL_whoami_user="${TPL_whoami_user%$'\n'}"

IFS= read -r -d '' TPL_whoami_groups <<'TK_BLOCK_EOF' || true
{{range .status.userInfo.groups}}{{.}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_whoami_groups="${TPL_whoami_groups%$'\n'}"

main() {
  tk_report 'Current user'
  tk_field Context "$(tk_value 'CTX')"
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'User name' ktpl "${TPL_whoami_user}" auth whoami
  tk_evidence Groups ktpl "${TPL_whoami_groups}" auth whoami
  tk_section "What you may do in namespace $(tk_value 'NS')"
  tk_show 'List pods' kn auth can-i list pods
  tk_show 'Read pod logs' kn auth can-i get pods/log
  tk_show 'Run commands in pods (exec)' kn auth can-i create pods/exec
  tk_show 'Create deployments' kn auth can-i create deployments.apps
  tk_show 'Read Secrets' kn auth can-i get secrets
  tk_show 'Create role bindings' kn auth can-i create rolebindings.rbac.authorization.k8s.io
  tk_section 'What you may do in the whole cluster'
  tk_show 'List nodes' k auth can-i list nodes --all-namespaces
  tk_show 'Create namespaces' k auth can-i create namespaces --all-namespaces
  tk_show 'Install CRDs' k auth can-i create customresourcedefinitions.apiextensions.k8s.io --all-namespaces
  tk_show 'Create cluster role bindings' k auth can-i create clusterrolebindings.rbac.authorization.k8s.io --all-namespaces
  tk_endreport
}

tk_run main
