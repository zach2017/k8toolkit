#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-jwt.sh - Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-jwt.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-jwt'
TK_PURPOSE='Diagnose a rejected access token - read its claims (without printing the token) and compare them with what the mesh accepts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-jwt  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a rejected access token - read its claims (without printing the
  token) and compare them with what the mesh accepts.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-jwt.sh --token-file VALUE [OPTIONS]
  Windows       diagnose-jwt.bat --token-file VALUE [OPTIONS]
  PowerShell    .\diagnose-jwt.ps1 --token-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --token-file VALUE    File that holds the access token (JWT)

OPTIONAL ARGUMENTS
  --audience VALUE      Audience the application expects (for example
                        java-api-server)
  --realm VALUE         Realm the token should come from [default: profile
                        KEYCLOAK_REALM]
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
    ./diagnose-jwt.sh --token-file ./secrets/access-token.txt
    ./diagnose-jwt.sh --token-file ./secrets/access-token.txt --audience java-api-server
  Windows
    diagnose-jwt.bat --token-file .\secrets/access-token.txt
    diagnose-jwt.bat --token-file .\secrets/access-token.txt --audience java-api-server

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get requestauthentications.security.istio.io --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The token is read from the file and decoded on this computer; it is not
  sent anywhere and not printed. Only its claims are shown - they can
  contain a user name and e-mail address, so treat the report as internal.
  The signature is NOT verified here: the mesh does that with Keycloak's
  keys. A token can pass this script and still be refused if it was signed
  by another realm or an old key (check-keycloak-jwks).
  Never paste real tokens into web sites that 'decode JWTs'.
  The Bash version needs jq.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list requestauthentications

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

RELATED SCRIPTS
  decode-jwt, get-access-token, test-jwt-authentication, diagnose-401,
  diagnose-oidc, check-keycloak-issuer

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
tk_arg token-file value '' 'file' 1 'File that holds the access token (JWT)'
tk_arg audience value '' 'str' 0 'Audience the application expects (for example java-api-server)'
tk_arg realm value '@CFG:KEYCLOAK_REALM' 'str' 0 'Realm the token should come from'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'Token diagnostic report'
  tk_field 'Token file' "${OPT_TOKEN_FILE}"
  tk_field 'Expected issuer' "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}"
  tk_check 'The file holds a token in JWT format' ok '' 8 'Not three base64url parts separated by dots. Opaque tokens and ID tokens from other systems cannot be checked this way.' get-access-token fn tk_jwt_claim "${OPT_TOKEN_FILE}" iss
  tk_evidence 'Claims (the signature and the token itself are not shown)' fn tk_jwt_rows "${OPT_TOKEN_FILE}"
  tk_check 'The token has not expired' gt 0 10 'The token'\''s '\''exp'\'' time has passed. Access tokens live only minutes: get a new one. If fresh tokens are '\''expired'\'' too, a clock is wrong.' get-access-token fn tk_jwt_seconds_left "${OPT_TOKEN_FILE}"
  tk_check 'The issuer is the expected one' eq "https://$(tk_value 'CFG.KEYCLOAK_HOST')/realms/${OPT_REALM}" 10 'The '\''iss'\'' claim differs from the issuer the mesh and the applications are configured for (character by character: scheme, host, port, path). The token was requested through another address.' 'check-keycloak-issuer check-keycloak-hostname' fn tk_jwt_claim "${OPT_TOKEN_FILE}" iss
  if [ -n "${OPT_AUDIENCE}" ]; then
    tk_check "The audience contains ${OPT_AUDIENCE}" match "(^|[ ,])${OPT_AUDIENCE}([ ,]|\$)" 10 'The '\''aud'\'' claim does not name the application. Keycloak adds an audience only when a client scope with an audience mapper says so.' configure-keycloak-audience fn tk_jwt_claim "${OPT_TOKEN_FILE}" aud
  fi
  tk_evidence 'What the mesh accepts (RequestAuthentication: issuer, audiences)' ctpl '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .spec.jwtRules}}{{$n}}: {{.issuer}}{{with .audiences}}, audiences {{range .}}{{.}} {{end}}{{end}}{{"\n"}}{{end}}{{end}}' requestauthentications.security.istio.io --all-namespaces
  tk_endreport
}

tk_run main
