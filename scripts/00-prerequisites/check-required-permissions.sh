#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-required-permissions.sh - Check whether your account has the permissions the toolkit needs for a chosen level of work.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : read-only
# Help      : ./check-required-permissions.sh --help
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-required-permissions'
TK_PURPOSE='Check whether your account has the permissions the toolkit needs for a chosen level of work.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-required-permissions  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check whether your account has the permissions the toolkit needs for a
  chosen level of work.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script inspects the
  permission rules and tells you PASS or FAIL for each thing it looked at.
  It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-required-permissions.sh [OPTIONS]
  Windows       check-required-permissions.bat [OPTIONS]
  PowerShell    .\check-required-permissions.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --level VALUE         Level of work: read (look), operate (deploy apps),
                        admin (install components) [default: read]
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
    ./check-required-permissions.sh --namespace demo
    ./check-required-permissions.sh --namespace demo --output json
    ./check-required-permissions.sh --level admin --context kind-demo-cluster
  Windows
    check-required-permissions.bat --namespace demo
    check-required-permissions.bat --namespace demo --output json
    check-required-permissions.bat --level admin --context kind-demo-cluster

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl auth whoami -o jsonpath={.status.userInfo.username}
  kubectl auth can-i list pods
  kubectl auth can-i get pods --subresource=log
  kubectl auth can-i list events
  kubectl auth can-i list deployments.apps
  kubectl auth can-i list nodes
  kubectl auth can-i create deployments.apps
  kubectl auth can-i create services
  kubectl auth can-i create configmaps
  kubectl auth can-i create secrets
  kubectl auth can-i delete pods
  kubectl auth can-i create namespaces
  kubectl auth can-i create customresourcedefinitions.apiextensions.k8s.io
  kubectl auth can-i create clusterroles.rbac.authorization.k8s.io
  ... and 1 more command(s); use --debug to see them all.

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create selfsubjectaccessreviews (allowed for every authenticated user by
  default)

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
  check-user-permission, get-effective-permissions,
  check-cluster-permissions, create-role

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
TK_HELP_EOF

tk_begin
tk_arg level value 'read' 'enum:read,operate,admin' 0 'Level of work: read (look), operate (deploy apps), admin (install components)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_report "Required permissions (${OPT_LEVEL})"
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'Signed in as' k auth whoami -o 'jsonpath={.status.userInfo.username}'
  tk_section Read
  tk_check 'list pods' eq yes 5 'Needed by almost every read script.' check-user-permission kn auth can-i list pods
  tk_check 'get pod logs' eq yes 5 'Needed by the log scripts.' check-user-permission kn auth can-i get pods --subresource=log
  tk_check 'list events' eq yes 5 'Needed by the event and diagnose scripts.' check-user-permission kn auth can-i list events
  tk_check 'list deployments' eq yes 5 'Needed by the deployment scripts.' check-user-permission kn auth can-i list deployments.apps
  tk_wcheck 'list nodes' eq yes 5 'Needed by the node and cluster scripts. Namespaced users usually lack it; those scripts will report UNKNOWN.' check-user-permission k auth can-i list nodes
  if [ "${OPT_LEVEL}" != read ]; then
    tk_section 'Operate applications'
    tk_check 'create deployments' eq yes 5 'Needed to deploy applications.' 'create-role create-role-binding' kn auth can-i create deployments.apps
    tk_check 'create services' eq yes 5 'Needed to expose applications.' 'create-role create-role-binding' kn auth can-i create services
    tk_check 'create configmaps' eq yes 5 'Needed for application configuration.' 'create-role create-role-binding' kn auth can-i create configmaps
    tk_check 'create secrets' eq yes 5 'Needed for Helm releases and credentials.' 'create-role create-role-binding' kn auth can-i create secrets
    tk_check 'delete pods' eq yes 5 'Needed to restart single pods.' 'create-role create-role-binding' kn auth can-i delete pods
  fi
  if [ "${OPT_LEVEL}" = admin ]; then
    tk_section 'Install platform components'
    tk_check 'create namespaces' eq yes 5 'Needed to create the demonstration namespaces.' check-user-permission k auth can-i create namespaces
    tk_check 'create customresourcedefinitions' eq yes 5 'Needed to install Istio, KEDA, cert-manager and the monitoring stack.' check-user-permission k auth can-i create customresourcedefinitions.apiextensions.k8s.io
    tk_check 'create clusterroles' eq yes 5 'Needed by most component charts.' check-user-permission k auth can-i create clusterroles.rbac.authorization.k8s.io
    tk_check 'create mutatingwebhookconfigurations' eq yes 5 'Needed by Istio sidecar injection and cert-manager.' check-user-permission k auth can-i create mutatingwebhookconfigurations.admissionregistration.k8s.io
  fi
  tk_endreport
}

tk_run main
