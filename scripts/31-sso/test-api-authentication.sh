#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-api-authentication.sh - Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : ./test-api-authentication.sh --help
#
# Generated from registry/31-sso.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-api-authentication'
TK_PURPOSE='Test that the API tells callers apart - no token, a forged token, an outdated token and a real token.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-api-authentication  (version 1.0.0, category 31-sso)

PURPOSE
  Test that the API tells callers apart - no token, a forged token, an
  outdated token and a real token.

SIMPLE EXPLANATION
  Authentication answers one question: who are you? The guard is tested with
  four visitors: one with no badge, one with a badge drawn by hand, one with
  last year's badge, and one with a real badge. Only the last may be let in
  - what he may do inside is the next question (authorization).

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-api-authentication.sh [OPTIONS]
  Windows       test-api-authentication.bat [OPTIONS]
  PowerShell    .\test-api-authentication.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --api VALUE           Service of the API [default: java-api-server]
  --path VALUE          Protected path to call [default: /api/products]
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
    ./test-api-authentication.sh --namespace demo
    ./test-api-authentication.sh --namespace demo --path /api/inventory
    ./test-api-authentication.sh --namespace demo --from-pod tk-mesh-test --output json
  Windows
    test-api-authentication.bat --namespace demo
    test-api-authentication.bat --namespace demo --path /api/inventory
    test-api-authentication.bat --namespace demo --from-pod tk-mesh-test --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pod <from-pod> -o go-template=<fields>
  kubectl get secret java-service-client-oidc -o name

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
  401 = 'I do not know who you are' (no or invalid token). 403 = 'I know
  you, but you may not do this'.
  The forged and the outdated token are fixed texts, not secrets.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pod
  get, list secret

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
  test-api-authorization, test-java-api, test-jwt-authentication,
  check-jwks, diagnose-401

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
tk_arg api value 'java-api-server' 'k8sname' 0 'Service of the API'
tk_arg path value '/api/products' 'path-abs' 0 'Protected path to call'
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

IFS= read -r -d '' TPL_forged_token <<'TK_BLOCK_EOF' || true
this.is-not.a-valid-token
TK_BLOCK_EOF
TPL_forged_token="${TPL_forged_token%$'\n'}"

IFS= read -r -d '' TPL_expired_token <<'TK_BLOCK_EOF' || true
eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJpc3MiOiJodHRwczovL2tleWNsb2FrLmRlbW8ubG9jYWwvcmVhbG1zL2RlbW9yZWFsbSIsInN1YiI6ImV4cGlyZWQtZGVtby10b2tlbiIsImF1ZCI6ImphdmEtYXBpLXNlcnZlciIsImV4cCI6MTYwMDAwMDAwMCwiaWF0IjoxNTk5OTk5NzAwfQ.
TK_BLOCK_EOF
TPL_expired_token="${TPL_expired_token%$'\n'}"

main() {
  OPT_URL="http://${OPT_API}.$(tk_value 'NS').svc.$(tk_value 'DOMAIN'):8080${OPT_PATH}"
  tk_report 'API authentication test'
  tk_field Request "GET ${OPT_URL}"
  tk_check 'The test pod is Ready' eq True 6 'The test pod is missing or not Ready. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test).' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
  tk_render_to "$(tk_value 'TMP')/forged.token" "${TPL_forged_token}"
  tk_render_to "$(tk_value 'TMP')/expired.token" "${TPL_expired_token}"
  tk_check 'Without a token: refused (401, or 403 from a mesh policy)' match '^(401|403)$' 15 'The API answered without a token. 000 = no answer at all.' 'get-java-application-status get-authorization-policies' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_URL}" '' "${OPT_MAX_TIME}"
  tk_check 'The answer without a token is not a redirect to a login page' nomatch '^30[0-9]' 15 'An API must answer 401 or 403. A redirect to an HTML login page breaks API clients; the API is probably behind a browser sign-in (Option B) by mistake.' 'get-authorization-policies get-virtual-services' fn tk_pod_location "$(tk_value 'NS')" "${OPT_FROM_POD}" "${OPT_URL}" "${OPT_MAX_TIME}"
  tk_check 'With a forged token: refused (401)' eq 401 15 'A made-up token was not refused with 401.' 'check-jwks diagnose-jwt' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_URL}" "$(tk_value 'TMP')/forged.token" "${OPT_MAX_TIME}"
  tk_check 'With an outdated, unsigned token: refused (401)' eq 401 15 'An invalid token was not refused with 401.' diagnose-jwt fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_URL}" "$(tk_value 'TMP')/expired.token" "${OPT_MAX_TIME}"
  if tk_ok kn get secret java-service-client-oidc -o name; then
    tk_check 'Keycloak issues a real token (client java-service-client)' ok '' 10 'No token. Run test-client-credentials for the details.' test-client-credentials fn tk_token_client_to "$(tk_value 'TMP')/real.token" "${OPT_REALM}" java-service-client "$(tk_value 'NS')" "$(tk_value 'NS')" "${OPT_FROM_POD}"
    if tk_ok fn tk_jwt_claim "$(tk_value 'TMP')/real.token" iss; then
      tk_check 'With the real token: accepted (not 401)' nomatch '^(401|000)$' 15 'The API refused a genuine token: issuer, audience or keys do not match.' 'check-oidc-issuer check-oidc-audience check-jwks diagnose-401' fn tk_pod_http "$(tk_value 'NS')" "${OPT_FROM_POD}" GET "${OPT_URL}" "$(tk_value 'TMP')/real.token" "${OPT_MAX_TIME}"
    fi
  else
    tk_skip 'With a real token' 'Secret java-service-client-oidc is missing (configure-sso)'
  fi
  tk_endreport
}

tk_run main
