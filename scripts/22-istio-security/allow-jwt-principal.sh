#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# allow-jwt-principal.sh - Create or update an ALLOW policy for requests that carry a valid token (optionally of one user, optionally only for some paths).
#
# Category  : 22-istio-security (Istio JWT validation and authorization policies)
# Operation : CHANGE (modifies resources)
# Help      : ./allow-jwt-principal.sh --help
#
# Generated from registry/22-istio-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='allow-jwt-principal'
TK_PURPOSE='Create or update an ALLOW policy for requests that carry a valid token (optionally of one user, optionally only for some paths).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  allow-jwt-principal  (version 1.0.0, category 22-istio-security)

PURPOSE
  Create or update an ALLOW policy for requests that carry a valid token
  (optionally of one user, optionally only for some paths).

SIMPLE EXPLANATION
  This is the rule 'nobody passes this door without a genuine hall pass'.
  RequestAuthentication only recognises forged passes; THIS rule is what
  sends students without any pass away.

WHEN TO USE
  - A legitimate caller is being refused.

USAGE
  Linux/macOS   ./allow-jwt-principal.sh --name VALUE --app VALUE [OPTIONS]
  Windows       allow-jwt-principal.bat --name VALUE --app VALUE [OPTIONS]
  PowerShell    .\allow-jwt-principal.ps1 --name VALUE --app VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the policy object
  --app VALUE           Workload the policy protects, by its label
                        app.kubernetes.io/name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm (used to build the default issuer)
  --issuer VALUE        Token issuer exactly as in the token's iss claim
                        (default: https://KEYCLOAK_HOST/realms/REALM)
  --subject VALUE       Only this user: the token's sub claim (default: any
                        user of the issuer)
  --path VALUE          Only these paths (repeatable; default: every path)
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
    ./allow-jwt-principal.sh --namespace demo --name allow-jwt-principal --app java-api-server --path '/api/products/*' --dry-run
    ./allow-jwt-principal.sh --namespace demo --name allow-jwt-principal --app java-api-server --path '/api/products/*'
  Windows
    allow-jwt-principal.bat --namespace demo --name allow-jwt-principal --app java-api-server --path '/api/products/*' --dry-run
    allow-jwt-principal.bat --namespace demo --name allow-jwt-principal --app java-api-server --path '/api/products/*'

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
  The token identity is ISSUER/SUBJECT. It only exists when a
  RequestAuthentication validated the token: create that first
  (create-request-authentication).
  ALLOW policies add up: a request is allowed when ANY of them matches. As
  soon as one ALLOW policy selects a workload, everything that no ALLOW
  policy matches is refused for that workload.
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
  get-authorization-policies, test-authorization-policy,
  check-authorization-policies, create-authorization-policy,
  create-default-deny-policy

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
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm (used to build the default issuer)'
tk_arg issuer value '' 'url' 0 'Token issuer exactly as in the token'\''s iss claim (default: https://KEYCLOAK_HOST/realms/REALM)'
tk_arg subject value '' 'str' 0 'Only this user: the token'\''s sub claim (default: any user of the issuer)'
tk_arg path multi '' 'str' 0 'Only these paths (repeatable; default: every path)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_ap_jwt <<'TK_BLOCK_EOF' || true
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
  action: ALLOW
  rules:
    - from:
        - source:
            requestPrincipals:
              - %{request-principal|q}
      to: #?path
        - operation: #?path
            paths: #?path
              - %{item|q} #*path
TK_BLOCK_EOF
TPL_ap_jwt="${TPL_ap_jwt%$'\n'}"

main() {
  [ -z "${OPT_ISSUER}" ] && OPT_ISSUER="https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}"
  if [ -n "${OPT_SUBJECT}" ]; then
    OPT_REQUEST_PRINCIPAL="${OPT_ISSUER}/${OPT_SUBJECT}"
  else
    OPT_REQUEST_PRINCIPAL="${OPT_ISSUER}/*"
  fi
  tk_apply "${TPL_ap_jwt}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "From now on the workload '${OPT_APP}' refuses every request that NO ALLOW policy matches. Test: test-authorization-policy --namespace $(tk_value 'NS') --service ${OPT_APP} ..."
  fi
}

tk_run main
