#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-api-authorization.sh - Test that the API gives one user exactly the rights of the user's roles - reading, stock, and administration data.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./test-api-authorization.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-api-authorization'
TK_PURPOSE='Test that the API gives one user exactly the rights of the user'\''s roles - reading, stock, and administration data.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-api-authorization  (version 1.0.0, category 31-sso)

PURPOSE
  Test that the API gives one user exactly the rights of the user's roles -
  reading, stock, and administration data.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  runs a controlled experiment against the sign-on flows and reports whether
  the result matches what is expected.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-api-authorization.sh [OPTIONS]
  Windows       test-api-authorization.bat [OPTIONS]
  PowerShell    .\test-api-authorization.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --user VALUE          Demonstration user to sign in [default: user1]
  --expect-products VALUE
                        Expected status of GET /api/products [default: 200]
  --expect-inventory VALUE
                        Expected status of GET /api/inventory [default: 200]
  --expect-admin VALUE  Expected status of GET /api/admin/status [default:
                        403]
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --from-pod VALUE      Test pod that sends the requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --max-time VALUE      Seconds to wait for an answer [default: 10]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./test-api-authorization.sh --namespace demo
    ./test-api-authorization.sh --namespace demo --user viewer --expect-inventory 403
    ./test-api-authorization.sh --namespace demo --user admin --expect-admin 200
  Windows
    test-api-authorization.bat --namespace demo
    test-api-authorization.bat --namespace demo --user viewer --expect-inventory 403
    test-api-authorization.bat --namespace demo --user admin --expect-admin 200

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  Passwords and client secrets are read from Kubernetes Secrets and sent on
  standard input; they never appear on a command line, in a log or in the
  output.
  Users are signed in with the Authorization Code flow with PKCE, exactly
  like a browser does. The password grant ('direct access grants') stays
  switched off.
  Only read requests are sent: the test changes no data.
  test-role-access runs this comparison for all four demonstration users at
  once.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod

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
  test-role-access, test-api-authentication, test-authorization-policy,
  get-keycloak-user, diagnose-403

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
TK_HELP_EOF

tk_begin
tk_arg user value 'user1' 'name' 0 'Demonstration user to sign in'
tk_arg expect-products value '200' 'enum:200,403' 0 'Expected status of GET /api/products'
tk_arg expect-inventory value '200' 'enum:200,403' 0 'Expected status of GET /api/inventory'
tk_arg expect-admin value '403' 'enum:200,403' 0 'Expected status of GET /api/admin/status'
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait for an answer'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_API="http://java-api-server.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080"
  tk_report 'API authorization test'
  tk_field User "${OPT_USER}"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_check 'The user signs in and receives an access token' ok '' 10 'The sign-in did not complete; the message above names the step.' 'test-oidc-login diagnose-sso' fn tk_token_user_to "$(tk_value 'TMP')/authz.token" "${OPT_REALM}" java-web-client "$(tk_value 'NS')" "${OPT_USER}" "$(tk_value 'NS')" "${OPT_FROM_POD}" access
  if tk_ok fn tk_jwt_claim "$(tk_value 'TMP')/authz.token" iss; then
    tk_show 'Roles in the token' fn tk_jwt_claim "$(tk_value 'TMP')/authz.token" roles
    tk_check "GET /api/products answers ${OPT_EXPECT_PRODUCTS} (roles viewer, user, developer, admin may read)" eq "${OPT_EXPECT_PRODUCTS}" 15 'Unexpected status. 401 = the token is not accepted at all.' 'decode-jwt get-keycloak-user' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_API}/api/products" "$(tk_value 'TMP')/authz.token" "${OPT_MAX_TIME}"
    tk_check "GET /api/inventory answers ${OPT_EXPECT_INVENTORY} (roles user, developer, admin)" eq "${OPT_EXPECT_INVENTORY}" 15 'Unexpected status.' 'decode-jwt get-keycloak-user' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_API}/api/inventory" "$(tk_value 'TMP')/authz.token" "${OPT_MAX_TIME}"
    tk_check "GET /api/admin/status answers ${OPT_EXPECT_ADMIN} (role admin only)" eq "${OPT_EXPECT_ADMIN}" 15 'Unexpected status.' 'decode-jwt get-keycloak-user' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_API}/api/admin/status" "$(tk_value 'TMP')/authz.token" "${OPT_MAX_TIME}"
  else
    tk_skip 'API calls' 'the sign-in did not return a token'
  fi
  tk_endreport
}

tk_run main
