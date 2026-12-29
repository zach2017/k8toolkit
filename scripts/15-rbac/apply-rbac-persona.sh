#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# apply-rbac-persona.sh - Install one of the toolkit's ready-made least-privilege Roles into a namespace.
#
# Category  : 15-rbac (Kubernetes RBAC)
# Operation : CHANGE (modifies resources)
# Help      : ./apply-rbac-persona.sh --help
#
# Generated from registry/15-rbac.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='apply-rbac-persona'
TK_PURPOSE='Install one of the toolkit'\''s ready-made least-privilege Roles into a namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  apply-rbac-persona  (version 1.0.0, category 15-rbac)

PURPOSE
  Install one of the toolkit's ready-made least-privilege Roles into a
  namespace.

SIMPLE EXPLANATION
  Instead of writing a job description from scratch, pick one from the
  folder of standard ones: 'may look but not touch', 'may restart and
  scale', 'runs the backups'. Each is written to allow only what that job
  needs.

WHEN TO USE
  - You have a manifest file to roll out.

USAGE
  Linux/macOS   ./apply-rbac-persona.sh --persona VALUE [OPTIONS]
  Windows       apply-rbac-persona.bat --persona VALUE [OPTIONS]
  PowerShell    .\apply-rbac-persona.ps1 --persona VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --persona VALUE       Which role to install

OPTIONAL ARGUMENTS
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
    ./apply-rbac-persona.sh --namespace demo --persona read-only-developer
    ./apply-rbac-persona.sh --namespace demo --persona deployment-automation --dry-run
  Windows
    apply-rbac-persona.bat --namespace demo --persona read-only-developer
    apply-rbac-persona.bat --namespace demo --persona deployment-automation --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <root>/manifests/rbac/<persona>.yaml --field-manager=k8s-platform-toolkit (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The manifests are plain YAML in manifests/rbac; read them before use and
  adjust them to your needs.
  monitoring-service-account is a ClusterRole and needs cluster
  administrator permissions to install.
  These roles control the Kubernetes API only. Application roles are defined
  in Keycloak.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch roles (clusterroles for monitoring-service-account)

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
  create-role-binding, get-roles, check-user-permission,
  check-user-permission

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
tk_arg persona value '' 'enum:read-only-developer,application-operator,namespace-administrator,monitoring-service-account,deployment-automation,keycloak-configuration-job,diagnostic-workload,backup-operator' 1 'Which role to install'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  tk_mutate "Apply the '${OPT_PERSONA}' role from manifests/rbac" apply -f "$(tk_value 'ROOT')/manifests/rbac/${OPT_PERSONA}.yaml" --field-manager=k8s-platform-toolkit
  tk_note 'The role is installed but nobody has it yet. Grant it with create-role-binding (monitoring-service-account: create-cluster-role-binding).'
}

tk_run main
