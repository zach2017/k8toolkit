#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# test-expired-certificate.sh - Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : ./test-expired-certificate.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='test-expired-certificate'
TK_PURPOSE='Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused.'
TK_DEPS='curl openssl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  test-expired-certificate  (version 1.0.0, category 23-mtls)

PURPOSE
  Negative test for Java mTLS: connect to a server with an EXPIRED client
  certificate from the trusted certificate authority and expect to be
  refused.

SIMPLE EXPLANATION
  The server must refuse it: the stamp is genuine, but the card is out of
  date. This needs the demonstration CA key (--ca-dir) to issue the test
  certificate.

WHEN TO USE
  - After configuration changes.
  - To prove both the allowed and the rejected case.

USAGE
  Linux/macOS   ./test-expired-certificate.sh --cacert VALUE [OPTIONS]
  Windows       test-expired-certificate.bat --cacert VALUE [OPTIONS]
  PowerShell    .\test-expired-certificate.ps1 --cacert VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --cacert VALUE        CA certificate that the SERVER certificate was
                        issued by (PEM)

OPTIONAL ARGUMENTS
  --server-name VALUE   Name of the server as written in ITS certificate
                        [default: java-mtls-server]
  --address VALUE       Address to connect to (default: a local port-forward
                        to the server) [default: 127.0.0.1]
  --port VALUE          Port to connect to [default: 8443]
  --path VALUE          Path to request [default: /]
  --ca-dir VALUE        Folder that holds ca.crt and ca.key (see
                        create-demo-ca) [default: ./certificates]
  --max-time VALUE      Seconds to wait [default: 10]
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./test-expired-certificate.sh --cacert ./certificates/java-mtls/ca.crt
    ./test-expired-certificate.sh --cacert ./certificates/java-mtls/ca.crt --address 127.0.0.1 --port 8443 --server-name java-mtls-server
  Windows
    test-expired-certificate.bat --cacert .\certificates/java-mtls/ca.crt
    test-expired-certificate.bat --cacert .\certificates/java-mtls/ca.crt --address 127.0.0.1 --port 8443 --server-name java-mtls-server

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  curl --silent --show-error --output <devnull> --max-time <max-time> --resolve
  <server-name>:<port>:<address> --cacert <cacert> --cert <tmp>/old/old.crt --key <tmp>/old/old.key
  https://<server-name>:<port><path>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The request is sent from THIS computer; start port-forward-service to
  java-mtls-server first (or pass the address of the server).
  The test certificate is created in a temporary folder and deleted when the
  script ends.
  The first check guards against a false pass: a server that cannot be
  reached at all would also 'refuse' the certificate.
  Run the positive counterpart too: check-https-endpoint cannot send a
  client certificate, so use the java-mtls-client application
  (test-java-mtls) to show that the VALID certificate is accepted.

REQUIRED DEPENDENCIES
  curl, openssl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): curl, openssl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  configure-java-mtls, create-client-certificate, port-forward-service,
  test-mtls-rejection, deploy-java-mtls-server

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
TK_HELP_EOF

tk_begin
tk_arg server-name value 'java-mtls-server' 'host' 0 'Name of the server as written in ITS certificate'
tk_arg address value '127.0.0.1' 'str' 0 'Address to connect to (default: a local port-forward to the server)'
tk_arg port value '8443' 'port' 0 'Port to connect to'
tk_arg path value '/' 'path-abs' 0 'Path to request'
tk_arg cacert value '' 'file' 1 'CA certificate that the SERVER certificate was issued by (PEM)'
tk_arg ca-dir value './certificates' 'dir' 0 'Folder that holds ca.crt and ca.key (see create-demo-ca)'
tk_arg max-time value '10' 'posint' 0 'Seconds to wait'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  OPT_FORCE=true
  OPT_DRY_RUN=''
  OPT_EXPIRED=true
  tk_cert_leaf client "$(tk_value 'TMP')/old" old expired-client 1 "${OPT_CA_DIR}"
  tk_lreport 'Java mTLS negative test (expired client certificate)'
  tk_field Server "https://${OPT_SERVER_NAME}:${OPT_PORT}${OPT_PATH} at ${OPT_ADDRESS}"
  tk_check 'The server port is reachable' ok '' 11 "Nothing listens at ${OPT_ADDRESS}:${OPT_PORT}. Start a port-forward first: port-forward-service --namespace demo --service java-mtls-server --local-port ${OPT_PORT} --remote-port 8443" 'port-forward-service get-service-endpoints' fn tk_tcp_check "${OPT_ADDRESS}" "${OPT_PORT}" "${OPT_MAX_TIME}"
  tk_check 'The server REFUSES the expired client certificate' fail '' 15 'The server ACCEPTED a certificate it must refuse. It does not require client certificates (client-auth is not '\''need'\''), or it trusts too many CAs.' 'configure-java-mtls validate-certificate-chain' x curl --silent --show-error --output "$(tk_value 'DEVNULL')" --max-time "${OPT_MAX_TIME}" --resolve "${OPT_SERVER_NAME}:${OPT_PORT}:${OPT_ADDRESS}" --cacert "${OPT_CACERT}" --cert "$(tk_value 'TMP')/old/old.crt" --key "$(tk_value 'TMP')/old/old.key" "https://${OPT_SERVER_NAME}:${OPT_PORT}${OPT_PATH}"
  tk_endreport
}

tk_run main
