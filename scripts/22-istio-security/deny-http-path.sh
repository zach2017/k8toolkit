#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# deny-http-path.sh - Create or update a DENY policy that refuses the given paths for everyone (for example administrative endpoints).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : ./deny-http-path.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='deny-http-path'
TK_PURPOSE='Create or update a DENY policy that refuses the given paths for everyone (for example administrative endpoints).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  deny-http-path  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update a DENY policy that refuses the given paths for everyone
  (for example administrative endpoints).

SIMPLE EXPLANATION
  A DENY rule is a 'staff only - no entry' sign that no guest list can
  override. Use it for the few doors that must stay shut whoever asks.

WHEN TO USE
  - A path or caller must be closed off.

USAGE
  Linux/macOS   ./deny-http-path.sh --name VALUE --app VALUE --path VALUE [OPTIONS]
  Windows       deny-http-path.bat --name VALUE --app VALUE --path VALUE [OPTIONS]
  PowerShell    .\deny-http-path.ps1 --name VALUE --app VALUE --path VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object
  --app VALUE           Workload the policy protects, by its label
                        app.kubernetes.io/name
  --path VALUE          Path to refuse; a trailing * matches a prefix
                        (repeatable)

OPTIONAL ARGUMENTS
  --method VALUE        Only refuse these methods (default: all)
                        (repeatable)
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
    ./deny-http-path.sh --namespace demo --name deny-actuator --app java-api-server --path '/actuator/*' --dry-run
    ./deny-http-path.sh --namespace demo --name deny-admin-writes --app java-admin --path '/admin/*' --method POST --method DELETE
  Windows
    deny-http-path.bat --namespace demo --name deny-actuator --app java-api-server --path '/actuator/*' --dry-run
    deny-http-path.bat --namespace demo --name deny-admin-writes --app java-admin --path '/admin/*' --method POST --method DELETE

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: AuthorizationPolicy>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Typical use: keep management endpoints (/actuator/*) and administration
  paths away from the application port.
  Evaluation order in Istio: DENY first, then ALLOW. A request that matches
  a DENY rule is refused with HTTP 403 even when an ALLOW rule matches too.
  Paths are compared as sent by the client, case-sensitive. Normalisation of
  odd paths (//, %2F) is a mesh-wide setting; test the exact paths you worry
  about.
  Test before and after: test-authorization-policy sends a request and
  compares the status code with what you expect.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the policy (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch authorizationpolicy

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
  get-authorization-policies, test-authorization-policy, allow-http-path,
  create-authorization-policy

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
  docs/17-Istio-Security.md
  https://istio.io/latest/docs/concepts/security/
  https://istio.io/latest/docs/reference/config/security/request_authentication/
  https://istio.io/latest/docs/reference/config/security/authorization-policy/
  https://istio.io/latest/docs/tasks/security/authorization/authz-jwt/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Name of the policy object'
tk_arg app value '' 'k8sname' 1 'Workload the policy protects, by its label app.kubernetes.io/name'
tk_arg path multi '' 'str' 1 'Path to refuse; a trailing * matches a prefix (repeatable)'
tk_arg method multi '' 'enum:GET,HEAD,POST,PUT,PATCH,DELETE,OPTIONS' 0 'Only refuse these methods (default: all)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_ap_op <<'TK_BLOCK_EOF' || true
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    matchLabels:
      app.kubernetes.io/name: %{app}
  action: %{action}
  rules:
    - to:
        - operation:
            methods: #?method
              - %{item|q} #*method
            paths: #?path
              - %{item|q} #*path
TK_BLOCK_EOF
TPL_ap_op="${TPL_ap_op%$'\n'}"

main() {
  OPT_ACTION=DENY
  tk_warn 'DENY policies win over every ALLOW policy. Make sure the paths are exactly the ones you mean.'
  tk_apply "${TPL_ap_op}"
}

tk_run main
