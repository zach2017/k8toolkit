# =============================================================================
# verify-certificate-expiration.ps1 - Check that a certificate does not expire within a given number of days.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : .\verify-certificate-expiration.ps1 --help   (or verify-certificate-expiration.bat /?)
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
  verify-certificate-expiration  (version 1.0.0, category 23-mtls)

PURPOSE
  Check that a certificate does not expire within a given number of days.

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script proves that the mTLS settings really work as intended, using
  evidence instead of assumptions.

WHEN TO USE
  - Right after an installation or change.
  - Before you tell someone it works.

USAGE
  Linux/macOS   ./verify-certificate-expiration.sh --cert-file VALUE [OPTIONS]
  Windows       verify-certificate-expiration.bat --cert-file VALUE [OPTIONS]
  PowerShell    .\verify-certificate-expiration.ps1 --cert-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --cert-file VALUE     Certificate file (PEM)

OPTIONAL ARGUMENTS
  --min-days VALUE      Fail when fewer days than this are left [default:
                        30]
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
    ./verify-certificate-expiration.sh --cert-file ./certificates/server.crt
    ./verify-certificate-expiration.sh --cert-file ./certificates/server.crt --min-days 90
  Windows
    verify-certificate-expiration.bat --cert-file .\certificates/server.crt
    verify-certificate-expiration.bat --cert-file .\certificates/server.crt --min-days 90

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
  validate-certificate-chain, get-certificate-expiration,
  check-certificate-expiration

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
Initialize-Tk @{ Name = 'verify-certificate-expiration'; Purpose = 'Check that a certificate does not expire within a given number of days.'; Deps = 'openssl' } $TkHelp
Add-TkArg 'cert-file' 'value' '' 'file' 1 'Certificate file (PEM)'
Add-TkArg 'min-days' 'value' '30' 'int' 0 'Fail when fewer days than this are left'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Certificate expiry check')
    Invoke-TkField @('Certificate', "$($Opt['cert-file'])")
    Invoke-TkCheck @("At least $($Opt['min-days']) day(s) are left", 'ge', "$($Opt['min-days'])", '12', 'The certificate expires too soon (or has expired: a negative number). Issue a new one and roll it out before clients start to refuse it.', 'create-server-certificate rotate-certificate', 'fn', 'tk_cert_days_left', "$($Opt['cert-file'])")
    Invoke-TkEvidence @('Certificate', 'fn', 'tk_cert_info', "$($Opt['cert-file'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
