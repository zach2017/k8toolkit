#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-https-endpoint.sh - Check that an HTTPS URL completes a TLS handshake with a trusted certificate and answers.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : read-only
# Help      : ./check-https-endpoint.sh --help
#
# Generated from registry/11-networking.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-https-endpoint'
TK_PURPOSE='Check that an HTTPS URL completes a TLS handshake with a trusted certificate and answers.'
TK_DEPS='curl kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-https-endpoint  (version 1.0.0, category 11-networking)

PURPOSE
  Check that an HTTPS URL completes a TLS handshake with a trusted
  certificate and answers.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script inspects the certificates
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-https-endpoint.sh --url VALUE [OPTIONS]
  Windows       check-https-endpoint.bat --url VALUE [OPTIONS]
  PowerShell    .\check-https-endpoint.ps1 --url VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --url VALUE           Full URL to call

OPTIONAL ARGUMENTS
  --cacert VALUE        CA certificate used to verify HTTPS (PEM)
  --resolve VALUE       Pretend DNS: HOST:PORT:ADDRESS, for example
                        app.demo.local:443:127.0.0.1
  --max-time VALUE      Seconds to wait for an answer [default: 10]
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
    ./check-https-endpoint.sh --url https://keycloak.demo.local/realms/demorealm/.well-known/openid-configuration --cacert ./certificates/ca.crt
    ./check-https-endpoint.sh --url https://app.demo.local/ --resolve app.demo.local:443:127.0.0.1 --cacert ./certificates/ca.crt --output json
  Windows
    check-https-endpoint.bat --url https://keycloak.demo.local/realms/demorealm/.well-known/openid-configuration --cacert .\certificates/ca.crt
    check-https-endpoint.bat --url https://app.demo.local/ --resolve app.demo.local:443:127.0.0.1 --cacert .\certificates/ca.crt --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl -sS -o <devnull> -m <max-time> [--cacert] [<cacert>] [--resolve] [<resolve>] -w HTTP
  %{http_code}, HTTP version %{http_version}, verify result %{ssl_verify_result} (0 = trusted) <url>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Certificate verification is always on in this script; there is no
  --insecure option on purpose.
  Any HTTP status (even 401 or 404) counts as success here: this script
  checks the TLS layer, not the application.

REQUIRED DEPENDENCIES
  curl, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): curl, kubectl not found on PATH.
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
  check-http-endpoint, validate-tls-endpoint, check-certificate-chain,
  check-keycloak-certificate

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
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
TK_HELP_EOF

tk_begin
tk_arg url value '' 'url' 1 'Full URL to call'
tk_arg cacert value '' 'file' 0 'CA certificate used to verify HTTPS (PEM)'
tk_arg resolve value '' 'str' 0 'Pretend DNS: HOST:PORT:ADDRESS, for example app.demo.local:443:127.0.0.1'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait for an answer'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a
  tk_report 'HTTPS endpoint check'
  tk_field URL "${OPT_URL}"
  if [ -n "${OPT_CACERT}" ]; then
    tk_field 'Trusted CA file' "${OPT_CACERT}"
  else
    tk_field 'Trusted CA file' '(the system trust store)'
  fi
  a=('TLS handshake succeeds and the certificate is trusted for this host name' ok '' 12 'The secure connection could not be set up. curl exit 60 means the certificate is not trusted (pass the CA with --cacert); exit 35 means a handshake problem; exit 51 means the certificate is for another name; exit 6 or 7 means the host was not reached at all.' 'validate-tls-endpoint check-certificate-chain check-certificate-expiration diagnose-certificate' x curl -sS -o "$(tk_value 'DEVNULL')" -m "${OPT_MAX_TIME}")
  [ -n "${OPT_CACERT}" ] && a+=(--cacert)
  [ -n "${OPT_CACERT}" ] && a+=("${OPT_CACERT}")
  [ -n "${OPT_RESOLVE}" ] && a+=(--resolve)
  [ -n "${OPT_RESOLVE}" ] && a+=("${OPT_RESOLVE}")
  a+=(-w)
  a+=('HTTP %{http_code}, HTTP version %{http_version}, verify result %{ssl_verify_result} (0 = trusted)')
  a+=("${OPT_URL}")
  tk_check "${a[@]}"
  tk_endreport
}

tk_run main
