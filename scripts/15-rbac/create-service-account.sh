#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-service-account.sh - Create or update a ServiceAccount.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : ./create-service-account.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-service-account'
TK_PURPOSE='Create or update a ServiceAccount.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-service-account  (version 1.0.0, category 15-rbac)

PURPOSE
  Create or update a ServiceAccount.

SIMPLE EXPLANATION
  RBAC is like the job descriptions of the store: a cashier may open the
  till, only the manager may open the safe. This script creates new
  permission rules from the options you give it.

WHEN TO USE
  - You need a new permission rule.

USAGE
  Linux/macOS   ./create-service-account.sh --name VALUE [OPTIONS]
  Windows       create-service-account.bat --name VALUE [OPTIONS]
  PowerShell    .\create-service-account.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          ServiceAccount name

OPTIONAL ARGUMENTS
  --no-automount        Do not mount an API token into pods that use this
                        account
  --image-pull-secret VALUE
                        Registry Secret that pods using this account may
                        pull with
  --label VALUE         Label as KEY=VALUE (repeatable)
  --annotation VALUE    Annotation as KEY=VALUE (repeatable)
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
    ./create-service-account.sh --namespace demo --name grocery-api --no-automount
    ./create-service-account.sh --namespace demo --name grocery-api --annotation azure.workload.identity/client-id=00000000-0000-0000-0000-000000000000 --dry-run
  Windows
    create-service-account.bat --namespace demo --name grocery-api --no-automount
    create-service-account.bat --namespace demo --name grocery-api --annotation azure.workload.identity/client-id=00000000-0000-0000-0000-000000000000 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: ServiceAccount>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A new ServiceAccount has no permissions until a RoleBinding names it.
  Give every application its own ServiceAccount: Istio authorization rules
  identify workloads by it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch serviceaccount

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-service-accounts, create-role-binding,
  check-service-account-permission, allow-service-account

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
tk_arg name value '' 'k8sname' 1 'ServiceAccount name'
tk_arg no-automount flag '' '' 0 'Do not mount an API token into pods that use this account'
tk_arg image-pull-secret value '' 'k8sname' 0 'Registry Secret that pods using this account may pull with'
tk_arg label multi '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
tk_arg annotation multi '' 'kv' 0 'Annotation as KEY=VALUE (repeatable)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_sa_manifest <<'TK_BLOCK_EOF' || true
apiVersion: v1
kind: ServiceAccount
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    %{k}: %{v|q}                          #*label
  annotations:                            #?annotation
    %{k}: %{v|q}                          #*annotation
automountServiceAccountToken: false       #?no-automount
imagePullSecrets:                         #?image-pull-secret
  - name: %{image-pull-secret}            #?image-pull-secret
TK_BLOCK_EOF
TPL_sa_manifest="${TPL_sa_manifest%$'\n'}"

main() {
  tk_apply "${TPL_sa_manifest}"
}

tk_run main
