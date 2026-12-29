#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-oidc-redirect.sh - Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./check-oidc-redirect.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-oidc-redirect'
TK_PURPOSE='Check that an application sends visitors to the right Keycloak address, with PKCE, and that its redirect address is the registered one.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-oidc-redirect  (version 1.0.0, category 31-sso)

PURPOSE
  Check that an application sends visitors to the right Keycloak address,
  with PKCE, and that its redirect address is the registered one.

SIMPLE EXPLANATION
  Single sign-on is like showing your badge once at the staff entrance and
  then walking into every department without being asked again. This script
  inspects the sign-on flows and tells you PASS or FAIL for each thing it
  looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-oidc-redirect.sh [OPTIONS]
  Windows       check-oidc-redirect.bat [OPTIONS]
  PowerShell    .\check-oidc-redirect.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --client VALUE        Sign-in client [default: java-web-client]
  --host VALUE          Public host name of the application (default:
                        APPLICATION_HOST, for java-admin ADMIN_HOST)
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
    ./check-oidc-redirect.sh --namespace demo
    ./check-oidc-redirect.sh --namespace demo --client java-admin
    ./check-oidc-redirect.sh --namespace demo --output json
  Windows
    check-oidc-redirect.bat --namespace demo
    check-oidc-redirect.bat --namespace demo --client java-admin
    check-oidc-redirect.bat --namespace demo --output json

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
  The application is asked directly (not through the gateway), so the
  redirect address it would send is built from the internal name. Through
  the gateway it is https://HOST/login/oauth2/code/keycloak; that needs the
  gateway on port 443.
  A redirect loop in the browser usually means a session cookie that is not
  accepted (http instead of https, or two replicas without sticky sessions).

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
  configure-oidc-client, configure-keycloak-redirect-uri, check-oidc-issuer,
  test-sso-login, diagnose-sso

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
tk_arg client value 'java-web-client' 'enum:java-web-client,java-admin' 0 'Sign-in client'
tk_arg host value '' 'host' 0 'Public host name of the application (default: APPLICATION_HOST, for java-admin ADMIN_HOST)'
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
  if [ -z "${OPT_HOST}" ]; then
    if [ "${OPT_CLIENT}" = java-admin ]; then
      OPT_HOST="$(tk_value 'CFG.ADMIN_HOST')"
    else
      OPT_HOST="$(tk_value 'CFG.APPLICATION_HOST')"
    fi
  fi
  OPT_KNS="$(tk_value 'CFG.KEYCLOAK_NAMESPACE')"
  OPT_APP="http://${OPT_CLIENT}.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080"
  OPT_AUTH="https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}/protocol/openid-connect/auth"
  tk_report "Redirect check for ${OPT_CLIENT}"
  tk_field Application "${OPT_APP}"
  tk_field Registered "https://${OPT_HOST}/login/oauth2/code/keycloak"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_check 'Keycloak has the redirect address registered exactly' match "(^|[^A-Za-z0-9*])https://${OPT_HOST}/login/oauth2/code/keycloak([^A-Za-z0-9/*]|\$)" 8 'The client in Keycloak does not list this redirect address. Keycloak then shows '\''Invalid parameter: redirect_uri'\'' instead of the login page.' 'configure-oidc-client configure-keycloak-redirect-uri describe-keycloak-client' fn tk_kc "${OPT_KNS}" get clients -r "${OPT_REALM}" -q "clientId=${OPT_CLIENT}" --fields redirectUris
  tk_wcheck 'No wildcard redirect address is registered' nomatch '[*]' 8 'A wildcard redirect address lets an attacker receive sign-in codes. Register exact addresses only.' configure-keycloak-redirect-uri fn tk_kc "${OPT_KNS}" get clients -r "${OPT_REALM}" -q "clientId=${OPT_CLIENT}" --fields redirectUris
  tk_check 'The application sends visitors to its sign-in address' match '^30[0-9] .*/oauth2/authorization/keycloak$' 15 'A protected page did not answer with a redirect to /oauth2/authorization/keycloak. 000 = the application did not answer.' 'get-java-application-status get-java-application-logs' fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_APP}/session" "${OPT_MAX_TIME}"
  tk_check 'From there the browser is sent to Keycloak'\''s PUBLIC address' match "^30[0-9] ${OPT_AUTH}[?]" 8 'The application redirects to another address than the public Keycloak address. Check APP_OIDC_ISSUER_URI of the deployment.' check-oidc-issuer fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_APP}/oauth2/authorization/keycloak" "${OPT_MAX_TIME}"
  tk_check 'The sign-in request uses the Authorization Code flow' match response_type=code 8 'The request does not ask for a code.' '' fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_APP}/oauth2/authorization/keycloak" "${OPT_MAX_TIME}"
  tk_check 'The sign-in request uses PKCE with SHA-256' match code_challenge_method=S256 8 'No PKCE challenge in the sign-in request.' '' fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_APP}/oauth2/authorization/keycloak" "${OPT_MAX_TIME}"
  tk_endreport
}

tk_run main
