#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-effective-permissions.sh - List everything you (or an impersonated user or service account) may do in a namespace.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : read-only
# Help      : ./get-effective-permissions.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-effective-permissions'
TK_PURPOSE='List everything you (or an impersonated user or service account) may do in a namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-effective-permissions  (version 1.0.0, category 15-rbac)

PURPOSE
  List everything you (or an impersonated user or service account) may do in
  a namespace.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script reads the current
  permission rules and shows them, so you can see what exists and how it is
  doing.

WHEN TO USE
  - You want to see the current permission rules.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-effective-permissions.sh [OPTIONS]
  Windows       get-effective-permissions.bat [OPTIONS]
  PowerShell    .\get-effective-permissions.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          List the permissions of this user instead (needs
                        impersonation rights)
  --group VALUE         Group for --user (repeatable)
  --service-account VALUE
                        List the permissions of this service account, as
                        NAMESPACE:NAME
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./get-effective-permissions.sh --namespace demo
    ./get-effective-permissions.sh --namespace demo --user jane@example.com
    ./get-effective-permissions.sh --namespace demo --service-account demo:grocery-api
  Windows
    get-effective-permissions.bat --namespace demo
    get-effective-permissions.bat --namespace demo --user jane@example.com
    get-effective-permissions.bat --namespace demo --service-account demo:grocery-api

EXPECTED OUTPUT
  The table printed by 'kubectl auth can-i --list': resources, non-resource
  URLs, resource names and verbs.

WHAT IT RUNS
  kubectl auth can-i --list --as=<as-sa>
  kubectl auth can-i --list [--as=<user>] [--as-group=<_>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The list is what RBAC grants in that namespace. Admission policies and Pod
  Security can still reject individual requests.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  check-user-permission, check-current-user, get-role-bindings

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
tk_arg user value '' 'str' 0 'List the permissions of this user instead (needs impersonation rights)'
tk_arg group multi '' 'str' 0 'Group for --user (repeatable)'
tk_arg service-account value '' 'str' 0 'List the permissions of this service account, as NAMESPACE:NAME'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  tk_conflict user service-account
  if [ -n "${OPT_SERVICE_ACCOUNT}" ]; then
    OPT_AS_SA="system:serviceaccount:${OPT_SERVICE_ACCOUNT}"
    tk_kn auth can-i --list "--as=${OPT_AS_SA}"
  else
    a=(auth can-i --list)
    [ -n "${OPT_USER}" ] && a+=("--as=${OPT_USER}")
    while IFS= read -r _i; do [ -n "$_i" ] && a+=("--as-group=${_i}"); done < <(tk_items "${OPT_GROUP}")
    tk_kn "${a[@]}"
  fi
}

tk_run main
