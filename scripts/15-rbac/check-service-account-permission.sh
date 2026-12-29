#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-service-account-permission.sh - Ask the cluster whether a service account may perform one action.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : ./check-service-account-permission.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-service-account-permission'
TK_PURPOSE='Ask the cluster whether a service account may perform one action.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-service-account-permission  (version 1.0.0, category 15-rbac)

PURPOSE
  Ask the cluster whether a service account may perform one action.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script inspects the
  permission rules and tells you PASS or FAIL for each thing it looked at.
  It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-service-account-permission.sh --service-account VALUE --verb VALUE --resource VALUE [OPTIONS]
  Windows       check-service-account-permission.bat --service-account VALUE --verb VALUE --resource VALUE [OPTIONS]
  PowerShell    .\check-service-account-permission.ps1 --service-account VALUE --verb VALUE --resource VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service-account VALUE
                        ServiceAccount name
  --verb VALUE          Action to test
  --resource VALUE      Resource, for example pods, secrets, configmaps

OPTIONAL ARGUMENTS
  --service-account-namespace VALUE
                        Namespace of the ServiceAccount (default:
                        --namespace)
  --name VALUE          Test access to one named object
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
    ./check-service-account-permission.sh --namespace demo --service-account grocery-api --verb get --resource secrets
    ./check-service-account-permission.sh --namespace demo --service-account default --verb list --resource pods --output json
  Windows
    check-service-account-permission.bat --namespace demo --service-account grocery-api --verb get --resource secrets
    check-service-account-permission.bat --namespace demo --service-account default --verb list --resource pods --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get serviceaccount <service-account> --namespace=<service-account-namespace> -o name
  kubectl auth can-i <verb> <resource> [<name>]
  --as=system:serviceaccount:<service-account-namespace>:<service-account>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Most applications never call the Kubernetes API. For them the best answer
  to every question here is 'no'.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  impersonate serviceaccounts (cluster administrators have it)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  check-user-permission, get-service-accounts, get-pod-service-account,
  get-effective-permissions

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
tk_arg service-account value '' 'k8sname' 1 'ServiceAccount name'
tk_arg service-account-namespace value '' 'label' 0 'Namespace of the ServiceAccount (default: --namespace)'
tk_arg verb value '' 'enum:get,list,watch,create,update,patch,delete,deletecollection,impersonate,bind,escalate,use,approve,sign' 1 'Action to test'
tk_arg resource value '' 'str' 1 'Resource, for example pods, secrets, configmaps'
tk_arg name value '' 'str' 0 'Test access to one named object'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  [ -z "${OPT_SERVICE_ACCOUNT_NAMESPACE}" ] && OPT_SERVICE_ACCOUNT_NAMESPACE="$(tk_value 'NS')"
  tk_report 'Service account permission check'
  tk_field ServiceAccount "${OPT_SERVICE_ACCOUNT_NAMESPACE}/${OPT_SERVICE_ACCOUNT}"
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Action "${OPT_VERB} ${OPT_RESOURCE} ${OPT_NAME}"
  tk_wcheck 'The ServiceAccount exists' ok '' 6 'No such ServiceAccount. Kubernetes still answers the permission question for the name, but no pod can use it.' 'get-service-accounts create-service-account' k get serviceaccount "${OPT_SERVICE_ACCOUNT}" "--namespace=${OPT_SERVICE_ACCOUNT_NAMESPACE}" -o name
  a=('The action is allowed by Kubernetes RBAC' eq yes 5 'RBAC does not allow this for the service account.' 'get-role-bindings create-role-binding get-effective-permissions' kn auth can-i "${OPT_VERB}" "${OPT_RESOURCE}")
  [ -n "${OPT_NAME}" ] && a+=("${OPT_NAME}")
  a+=("--as=system:serviceaccount:${OPT_SERVICE_ACCOUNT_NAMESPACE}:${OPT_SERVICE_ACCOUNT}")
  tk_check "${a[@]}"
  tk_endreport
}

tk_run main
