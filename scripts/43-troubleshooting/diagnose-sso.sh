#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-sso.sh - Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh's token rules and the login proxy.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-sso.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-sso'
TK_PURPOSE='Diagnose single sign-on end to end - Keycloak, its public address and certificate, the mesh'\''s token rules and the login proxy.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-sso  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose single sign-on end to end - Keycloak, its public address and
  certificate, the mesh's token rules and the login proxy.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-sso.sh [OPTIONS]
  Windows       diagnose-sso.bat [OPTIONS]
  PowerShell    .\diagnose-sso.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --app-namespace VALUE Namespace of the applications [default: profile
                        DEMO_NAMESPACE]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./diagnose-sso.sh
    ./diagnose-sso.sh --app-namespace demo --output markdown
  Windows
    diagnose-sso.bat
    diagnose-sso.bat --app-namespace demo --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl get secrets --namespace=<istio_gateway_namespace> -o go-template=<fields>
  kubectl get requestauthentications.security.istio.io --all-namespaces -o name
  kubectl get secrets --namespace=<app-namespace> -o go-template=<fields>
  kubectl get deployments --selector=app.kubernetes.io/name=oauth2-proxy -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A token rule alone is not a login: RequestAuthentication only CHECKS
  tokens that are already there. The browser sign-in is done by the web
  application (Authorization Code with PKCE) or by oauth2-proxy at the
  gateway.
  Typical browser symptoms: 'Invalid parameter: redirect_uri' - the client's
  redirect URIs do not include the address in the browser
  (check-oidc-redirect). An endless redirect loop - cookies are not stored
  (plain HTTP) or the issuer differs. HTTP 401 on an API after login -
  audience or issuer (diagnose-jwt).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list secrets
  get, list requestauthentications
  get, list deployments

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
  diagnose-keycloak, diagnose-oidc, diagnose-jwt, test-sso-login,
  check-oidc-redirect, diagnose-certificate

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
TK_HELP_EOF

tk_begin
tk_arg app-namespace value '@CFG:DEMO_NAMESPACE' 'k8sname' 0 'Namespace of the applications'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_sts_not_ready <<'TK_BLOCK_EOF' || true
{{if not .items}}none found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_sts_not_ready="${TPL_sts_not_ready%$'\n'}"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

main() {
  tk_report 'Single sign-on diagnostic report'
  tk_field 'Keycloak namespace' "$(tk_value 'NS')"
  tk_field 'Public address' "https://$(tk_value 'CFG.KEYCLOAK_HOST')"
  tk_check 'Keycloak is ready' empty '' 15 'Without Keycloak nobody can sign in; users who are already signed in keep working until their tokens expire.' diagnose-keycloak tpl "${TPL_sts_not_ready}" statefulsets --selector=app.kubernetes.io/name=keycloak
  tk_check 'Keycloak announces the public issuer' eq "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/$(tk_value 'CFG.KEYCLOAK_REALM')" 8 'Keycloak'\''s issuer is not the public address.' 'check-keycloak-hostname diagnose-oidc' fn tk_kc "$(tk_value 'NS')" oidc "$(tk_value 'CFG.KEYCLOAK_REALM')" issuer
  tk_check 'The gateway routes Keycloak'\''s host name' nonempty '' 8 "No VirtualService carries the host $(tk_value 'CFG.KEYCLOAK_HOST'): browsers cannot reach the sign-in page." 'install-istio-routing get-virtual-services' grep "$(tk_value 'CFG.KEYCLOAK_HOST')" ctpl '{{range .items}}{{range .spec.hosts}}{{.}}{{"\n"}}{{end}}{{end}}' virtualservices.networking.istio.io --all-namespaces
  tk_check 'The gateway has a TLS Secret' nonempty '' 12 'No TLS Secret in the gateway'\''s namespace: HTTPS cannot work, and sign-in needs HTTPS.' 'create-gateway-tls-secret create-gateway-certificate' ctpl '{{range .items}}{{if eq .type "kubernetes.io/tls"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' secrets "--namespace=$(tk_value 'CFG.ISTIO_GATEWAY_NAMESPACE')"
  tk_check 'The mesh has a token rule (RequestAuthentication)' nonempty '' 8 'No RequestAuthentication: the mesh does not check tokens at all.' install-istio-security k get requestauthentications.security.istio.io --all-namespaces -o name
  tk_check 'The applications'\'' client secrets exist' nonempty '' 6 'No NAME-oidc Secret in the application namespace: the web client cannot complete the sign-in.' 'sync-keycloak-client-secret create-keycloak-client-secret' grep oidc ctpl "${TPL_names}" secrets "--namespace=${OPT_APP_NAMESPACE}"
  tk_wcheck 'The login proxy (oauth2-proxy) is ready, if it is installed' empty '' 15 'oauth2-proxy is installed but not ready: pages protected at the gateway cannot start a sign-in.' 'get-pod-logs install-oauth2-proxy' tpl '{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}' deployments --selector=app.kubernetes.io/name=oauth2-proxy
  tk_endreport
}

tk_run main
