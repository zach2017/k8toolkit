# =============================================================================
# test-expired-certificate.ps1 - Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\test-expired-certificate.ps1 --help   (or test-expired-certificate.bat /?)
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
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
'@
Initialize-Tk @{ Name = 'test-expired-certificate'; Purpose = 'Negative test for Java mTLS: connect to a server with an EXPIRED client certificate from the trusted certificate authority and expect to be refused.'; Deps = 'curl openssl' } $TkHelp
Add-TkArg 'server-name' 'value' 'java-mtls-server' 'host' 0 'Name of the server as written in ITS certificate'
Add-TkArg 'address' 'value' '127.0.0.1' 'str' 0 'Address to connect to (default: a local port-forward to the server)'
Add-TkArg 'port' 'value' '8443' 'port' 0 'Port to connect to'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'cacert' 'value' '' 'file' 1 'CA certificate that the SERVER certificate was issued by (PEM)'
Add-TkArg 'ca-dir' 'value' './certificates' 'dir' 0 'Folder that holds ca.crt and ca.key (see create-demo-ca)'
Add-TkArg 'max-time' 'value' '10' 'posint' 0 'Seconds to wait'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['force'] = 'true'
    $Opt['dry-run'] = ''
    $Opt['expired'] = 'true'
    Invoke-TkCertLeaf @('client', "$(Get-TkVal 'TMP')/old", 'old', 'expired-client', '1', "$($Opt['ca-dir'])")
    Invoke-TkLreport @('Java mTLS negative test (expired client certificate)')
    Invoke-TkField @('Server', "https://$($Opt['server-name']):$($Opt['port'])$($Opt['path']) at $($Opt['address'])")
    Invoke-TkCheck @('The server port is reachable', 'ok', '', '11', "Nothing listens at $($Opt['address']):$($Opt['port']). Start a port-forward first: port-forward-service --namespace demo --service java-mtls-server --local-port $($Opt['port']) --remote-port 8443", 'port-forward-service get-service-endpoints', 'fn', 'tk_tcp_check', "$($Opt['address'])", "$($Opt['port'])", "$($Opt['max-time'])")
    Invoke-TkCheck @('The server REFUSES the expired client certificate', 'fail', '', '15', 'The server ACCEPTED a certificate it must refuse. It does not require client certificates (client-auth is not ''need''), or it trusts too many CAs.', 'configure-java-mtls validate-certificate-chain', 'x', 'curl', '--silent', '--show-error', '--output', "$(Get-TkVal 'DEVNULL')", '--max-time', "$($Opt['max-time'])", '--resolve', "$($Opt['server-name']):$($Opt['port']):$($Opt['address'])", '--cacert', "$($Opt['cacert'])", '--cert', "$(Get-TkVal 'TMP')/old/old.crt", '--key', "$(Get-TkVal 'TMP')/old/old.key", "https://$($Opt['server-name']):$($Opt['port'])$($Opt['path'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
