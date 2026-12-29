# =============================================================================
# check-certificate-expiration.ps1 - Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : .\check-certificate-expiration.ps1 --help   (or check-certificate-expiration.bat /?)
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
  check-certificate-expiration  (version 1.0.0, category 38-certificates)

PURPOSE
  Check every TLS certificate of a namespace for expiry - TLS Secrets and
  cert-manager Certificates.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script inspects the certificates
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-certificate-expiration.sh [OPTIONS]
  Windows       check-certificate-expiration.bat [OPTIONS]
  PowerShell    .\check-certificate-expiration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --min-days VALUE      Fail for certificates with fewer days left [default:
                        30]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-certificate-expiration.sh --namespace istio-ingress
    ./check-certificate-expiration.sh --namespace demo --min-days 60 --output json
  Windows
    check-certificate-expiration.bat --namespace istio-ingress
    check-certificate-expiration.bat --namespace demo --min-days 60 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get certificates.cert-manager.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Run it regularly (a CI job or a CronJob on a schedule): an expired gateway
  certificate takes every HTTPS address down at once.
  The mesh's own workload certificates are not in Secrets; istiod renews
  them daily (get-proxy-certificates).
  Only tls.crt (public) is read from each Secret.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list certificates

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl, kubectl not found on PATH.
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
  get-certificate-expiration, check-certificate-chain, get-certificates,
  renew-certificate, get-proxy-certificates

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
Initialize-Tk @{ Name = 'check-certificate-expiration'; Purpose = 'Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.'; Deps = 'openssl kubectl' } $TkHelp
Add-TkArg 'min-days' 'value' '30' 'posint' 0 'Fail for certificates with fewer days left'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_certs = (@'
{{range .items}}{{$n := .metadata.name}}{{$r := "Unknown"}}{{$m := "no status yet"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{$m = .message}}{{end}}{{end}}{{if ne $r "True"}}{{$n}}: {{$m}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Certificate expiration check')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Limit', "$($Opt['min-days']) day(s)")
    Invoke-TkEvidence @('TLS Secrets (secret, days left, valid until, subject, names)', 'fn', 'tk_tls_secret_rows', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @("No TLS Secret expires within $($Opt['min-days']) day(s)", 'empty', '', '12', 'These certificates expire soon, have expired, or cannot be read (secret, days left, valid until).', 'renew-certificate create-gateway-tls-secret check-certificate-chain', 'fn', 'tk_tls_secrets_expiring', "$(Get-TkVal 'NS')", "$($Opt['min-days'])")
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'certificates.cert-manager.io', '-o', 'name'))) {
        Invoke-TkCheck @('Every cert-manager Certificate in the namespace is ready', 'empty', '', '15', 'cert-manager could not issue or renew these.', 'describe-certificate get-certificate-requests', 'tpl', $Tpl_not_ready_certs, 'certificates.cert-manager.io')
    } else {
        Invoke-TkSkip @('Every cert-manager Certificate in the namespace is ready', 'cert-manager is not installed; only TLS Secrets were checked.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
