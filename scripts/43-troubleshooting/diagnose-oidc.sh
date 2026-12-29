#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-oidc.sh - Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-oidc.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-oidc'
TK_PURPOSE='Diagnose the OpenID Connect set-up between Keycloak, the mesh and the applications - issuer, keys, policies and client secrets.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-oidc  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose the OpenID Connect set-up between Keycloak, the mesh and the
  applications - issuer, keys, policies and client secrets.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-oidc.sh [OPTIONS]
  Windows       diagnose-oidc.bat [OPTIONS]
  PowerShell    .\diagnose-oidc.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Realm [default: profile KEYCLOAK_REALM]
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
    ./diagnose-oidc.sh
    ./diagnose-oidc.sh --realm demorealm --app-namespace demo
  Windows
    diagnose-oidc.bat
    diagnose-oidc.bat --realm demorealm --app-namespace demo

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get requestauthentications.security.istio.io --all-namespaces -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get secrets -o go-template=<fields>
  kubectl get secrets --namespace=<app-namespace> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The two Secret lists should show the same client names: a client secret
  must be known to Keycloak AND to the application
  (sync-keycloak-client-secret).
  Secret VALUES are never read here.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list requestauthentications
  get, list peerauthentications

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
  check-keycloak-issuer, check-keycloak-jwks, check-keycloak-discovery,
  get-request-authentication, diagnose-jwt, diagnose-401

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
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'str' 0 'Realm'
tk_arg app-namespace value '@CFG:DEMO_NAMESPACE' 'k8sname' 0 'Namespace of the applications'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

main() {
  tk_report 'OpenID Connect diagnostic report'
  tk_field 'Keycloak namespace' "$(tk_value 'NS')"
  tk_field Realm "${OPT_REALM}"
  tk_field 'Expected issuer' "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}"
  tk_check 'Keycloak publishes the realm'\''s discovery document with the expected issuer' eq "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}" 8 'The issuer in /.well-known/openid-configuration differs from the expected public address, or the realm does not exist. Every token then fails validation.' 'check-keycloak-discovery check-keycloak-hostname list-keycloak-realms' fn tk_kc "$(tk_value 'NS')" oidc "${OPT_REALM}" issuer
  tk_check 'The realm publishes signing keys' nonempty '' 15 'No keys at the JWKS address: nobody can verify tokens.' check-keycloak-jwks fn tk_kc "$(tk_value 'NS')" jwks "${OPT_REALM}"
  tk_evidence 'Issuers that the mesh accepts (RequestAuthentication: issuer -> jwksUri)' ctpl '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{.issuer}} -> {{.jwksUri}}{{"\n"}}{{end}}{{end}}' requestauthentications.security.istio.io --all-namespaces
  tk_check 'At least one RequestAuthentication accepts the expected issuer' nonempty '' 8 'No RequestAuthentication names exactly this issuer. The comparison is character by character: http versus https, a trailing slash or another host name all count as different.' 'install-istio-security create-request-authentication' grep "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM} " ctpl '{{range .items}}{{range .spec.jwtRules}}{{.issuer}} {{"\n"}}{{end}}{{end}}' requestauthentications.security.istio.io --all-namespaces
  tk_wcheck 'istiod may fetch the keys from Keycloak (port-level exception exists)' nonempty '' 20 'No PeerAuthentication with a port-level rule in Keycloak'\''s namespace. Under STRICT mutual TLS istiod (which has no sidecar) cannot download the keys, and every token is refused with '\''Jwks doesn'\''t have key'\''.' allow-keycloak-jwks tpl '{{range .items}}{{if .spec.portLevelMtls}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}' peerauthentications.security.istio.io
  tk_evidence 'Client secret Secrets in Keycloak'\''s namespace' grep oidc tpl "${TPL_names}" secrets
  tk_evidence 'Client secret Secrets in the application namespace' grep oidc ctpl "${TPL_names}" secrets "--namespace=${OPT_APP_NAMESPACE}"
  tk_endreport
}

tk_run main
