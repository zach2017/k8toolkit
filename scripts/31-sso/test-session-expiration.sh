#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-session-expiration.sh - Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./test-session-expiration.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-session-expiration'
TK_PURPOSE='Show every clock of a sign-in (session and token lifetimes) and check that they are sensible and that old tokens are refused.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-session-expiration  (version 1.0.0, category 31-sso)

PURPOSE
  Show every clock of a sign-in (session and token lifetimes) and check that
  they are sensible and that old tokens are refused.

SIMPLE EXPLANATION
  Three clocks run after you sign in. The classroom forgets you when you sit
  still too long (application session). The hall pass has a time printed on
  it (access token). And the front office closes your file at the end of the
  day (single sign-on session). This script reads all three clocks.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-session-expiration.sh [OPTIONS]
  Windows       test-session-expiration.bat [OPTIONS]
  PowerShell    .\test-session-expiration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./test-session-expiration.sh --namespace demo
    ./test-session-expiration.sh --namespace demo --output json
  Windows
    test-session-expiration.bat --namespace demo
    test-session-expiration.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments -o go-template=<fields>
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Requests are sent with curl from a test pod inside the cluster
  (deploy-curl-test-pod). With STRICT mutual TLS use a pod with a sidecar:
  deploy-mesh-test-pod and --from-pod tk-mesh-test.
  The 'expired' token used here is the fixed text of an unsigned, outdated
  token; it is not a secret and no real token.
  Rule of thumb: access token minutes, application session tens of minutes,
  single sign-on session hours.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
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
  test-sso-logout, test-sso-login, get-keycloak-sessions,
  update-keycloak-realm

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

IFS= read -r -d '' TPL_expired_token <<'TK_BLOCK_EOF' || true
eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL2tleWNsb2FrLmRlbW8ubG9jYWwvcmVhbG1zL2RlbW9yZWFsbSIsInN1YiI6ImV4cGlyZWQtZGVtby10b2tlbiIsImF1ZCI6ImphdmEtYXBpLXNlcnZlciIsImV4cCI6MTYwMDAwMDAwMCwiaWF0IjoxNTk5OTk5NzAwfQ.
TK_BLOCK_EOF
TPL_expired_token="${TPL_expired_token%$'\n'}"

main() {
  local _i _k _v
  OPT_KNS="$(tk_value 'CFG.KEYCLOAK_NAMESPACE')"
  OPT_API="http://java-api-server.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080"
  tk_report 'Session expiration'
  tk_show 'Keycloak: access token lifetime (seconds)' fn tk_kc "${OPT_KNS}" get "realms/${OPT_REALM}" --fields accessTokenLifespan
  tk_show 'Keycloak: single sign-on session ends after idle time (seconds)' fn tk_kc "${OPT_KNS}" get "realms/${OPT_REALM}" --fields ssoSessionIdleTimeout
  tk_show 'Keycloak: single sign-on session ends at the latest after (seconds)' fn tk_kc "${OPT_KNS}" get "realms/${OPT_REALM}" --fields ssoSessionMaxLifespan
  tk_evidence 'Applications: session ends after idle time (deployment: APP_SESSION_TIMEOUT; none = the default, 30m for java-web-client and 15m for java-admin)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.template.spec.containers}}{{range .env}}{{if eq .name "APP_SESSION_TIMEOUT"}}{{$n}}: {{.value}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' deployments
  tk_wcheck 'Access tokens live 15 minutes or less' match 'accessTokenLifespan[^0-9]*([0-9]|[0-9][0-9]|[1-8][0-9][0-9]|900)([^0-9]|$)' 8 'Long-lived access tokens stay usable long after a logout or a role change. A few minutes is usual; the applications renew them with the refresh token.' update-keycloak-realm fn tk_kc "${OPT_KNS}" get "realms/${OPT_REALM}" --fields accessTokenLifespan
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_render_to "$(tk_value 'TMP')/expired.token" "${TPL_expired_token}"
  tk_check 'The API refuses a token that is not valid any more (401)' eq 401 15 'The API accepted a token it must refuse.' 'test-java-api diagnose-jwt' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_API}/api/products" "$(tk_value 'TMP')/expired.token" "${OPT_MAX_TIME}"
  tk_check 'A page of the web application without a session redirects to sign-in' match '^30[0-9] ' 15 'A protected page answered without a session.' test-protected-page fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "http://java-web-client.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080/session" "${OPT_MAX_TIME}"
  tk_infoline 'Waiting for a real session to run out takes as long as the timeout. To watch it: set APP_SESSION_TIMEOUT=2m on java-web-client, sign in with a browser and wait - a warning appears, then the next click leads to the start page with the notice '\''Your session has ended'\''.'
  tk_endreport
}

tk_run main
