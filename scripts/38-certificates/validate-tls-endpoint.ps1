# =============================================================================
# validate-tls-endpoint.ps1 - Connect to a TLS address, look at the certificate it presents and check name, expiry and trust.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : .\validate-tls-endpoint.ps1 --help   (or validate-tls-endpoint.bat /?)
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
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
  validate-tls-endpoint  (version 1.0.0, category 38-certificates)

PURPOSE
  Connect to a TLS address, look at the certificate it presents and check
  name, expiry and trust.

SIMPLE EXPLANATION
  This is the ID check at the door: ask the server for its card, read the
  name on it, check the date, and check that the office which stamped it is
  one you trust.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-tls-endpoint.sh --host VALUE [OPTIONS]
  Windows       validate-tls-endpoint.bat --host VALUE [OPTIONS]
  PowerShell    .\validate-tls-endpoint.ps1 --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Host name to check (it is also sent as the TLS
                        server name)

OPTIONAL ARGUMENTS
  --port VALUE          Port [default: 443]
  --address VALUE       Connect to this address instead of looking the host
                        name up, for example 127.0.0.1 or the gateway's IP
  --ca-file VALUE       CA certificate the chain must lead to (default: this
                        computer's trust store)
  --min-days VALUE      Fail when fewer days are left [default: 14]
  --connect-timeout VALUE
                        Seconds to wait for the server [default: 10]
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
    ./validate-tls-endpoint.sh --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file ./certificates/ca.crt
    ./validate-tls-endpoint.sh --host keycloak.demo.local --port 8443 --address 127.0.0.1 --ca-file ./certificates/ca.crt --output json
    ./validate-tls-endpoint.sh --host kubernetes.io
  Windows
    validate-tls-endpoint.bat --host shop.demo.local --port 443 --address 127.0.0.1 --ca-file .\certificates/ca.crt
    validate-tls-endpoint.bat --host keycloak.demo.local --port 8443 --address 127.0.0.1 --ca-file .\certificates/ca.crt --output json
    validate-tls-endpoint.bat --host kubernetes.io

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Step one only COLLECTS the certificates the server presents; it accepts
  anything on purpose, so that even a broken certificate can be examined.
  The checks that follow decide - and they refuse what a browser would
  refuse.
  --address tests a gateway before DNS exists: the name is still sent as
  server name (SNI), so the gateway picks the right certificate.
  Without --ca-file the answer depends on this computer's OpenSSL trust
  store, which may differ from your browser's. That check is therefore a
  warning, not a failure.
  The script reads the certificate only. To test a complete HTTPS request
  use check-https-endpoint.

REQUIRED DEPENDENCIES
  openssl

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  check-https-endpoint, check-certificate-chain, check-gateway-listeners,
  test-gateway-route, create-gateway-certificate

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
'@
Initialize-Tk @{ Name = 'validate-tls-endpoint'; Purpose = 'Connect to a TLS address, look at the certificate it presents and check name, expiry and trust.'; Deps = 'openssl' } $TkHelp
Add-TkArg 'host' 'value' '' 'str' 1 'Host name to check (it is also sent as the TLS server name)'
Add-TkArg 'port' 'value' '443' 'port' 0 'Port'
Add-TkArg 'address' 'value' '' 'str' 0 'Connect to this address instead of looking the host name up, for example 127.0.0.1 or the gateway''s IP'
Add-TkArg 'ca-file' 'value' '' 'file' 0 'CA certificate the chain must lead to (default: this computer''s trust store)'
Add-TkArg 'min-days' 'value' '14' 'posint' 0 'Fail when fewer days are left'
Add-TkArg 'connect-timeout' 'value' '10' 'posint' 0 'Seconds to wait for the server'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLimit @("$($Opt['connect-timeout'])", '--connect-timeout', '120', '1')
    $Opt['got'] = Get-TkValue @('fn', 'tk_tls_fetch', "$($Opt['host'])", "$($Opt['port'])", "$(Get-TkVal 'TMP')/presented.pem", "$($Opt['address'])", "$($Opt['connect-timeout'])")
    Invoke-TkLreport @('TLS endpoint validation')
    Invoke-TkField @('Host name', "$($Opt['host'])")
    Invoke-TkField @('Port', "$($Opt['port'])")
    Invoke-TkField @('Connected to', "$($Opt['address'])")
    Invoke-TkField @('Server answer', "$($Opt['got'])")
    Invoke-TkEvidence @('Server certificate', 'fn', 'tk_cert_info', "$(Get-TkVal 'TMP')/presented.pem")
    Invoke-TkCheck @("The certificate is valid for $($Opt['host'])", 'ok', '', '12', 'The host name is not among the certificate''s subject alternative names. Browsers and applications refuse such a connection.', 'check-certificate-chain create-gateway-certificate', 'fn', 'tk_cert_has_san', "$(Get-TkVal 'TMP')/presented.pem", "$($Opt['host'])")
    Invoke-TkCheck @("At least $($Opt['min-days']) day(s) are left", 'ge', "$($Opt['min-days'])", '12', 'The certificate expires soon or has expired.', 'renew-certificate check-certificate-expiration', 'fn', 'tk_cert_days_left', "$(Get-TkVal 'TMP')/presented.pem")
    if ($Opt['ca-file']) {
        Invoke-TkCheck @('The presented chain leads to the given CA', 'ok', '', '12', "The server's certificates do not chain up to $($Opt['ca-file']): signed by another CA, an intermediate is not sent, or a certificate has expired.", 'check-certificate-chain', 'fn', 'tk_cert_verify', "$($Opt['ca-file'])", "$(Get-TkVal 'TMP')/presented.pem")
    } else {
        Invoke-TkWcheck @('The presented chain is trusted by this computer''s default trust store', 'ok', '', '20', 'OpenSSL''s default trust store on this computer does not accept the chain. For a demonstration or company CA that is expected: pass --ca-file with that CA. For a public certificate it means an intermediate is not sent or the certificate has expired.', 'check-certificate-chain', 'fn', 'tk_cert_verify', '', "$(Get-TkVal 'TMP')/presented.pem")
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
