# =============================================================================
# check-certificate-chain.ps1 - Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : .\check-certificate-chain.ps1 --help   (or check-certificate-chain.bat /?)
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
  check-certificate-chain  (version 1.0.0, category 38-certificates)

PURPOSE
  Check the certificate in a TLS Secret - readable, chain complete up to its
  CA, valid for a host name, and not about to expire.

SIMPLE EXPLANATION
  A chain check is following the signatures upwards: the ID card was stamped
  by the school office, the office's stamp was issued by the ministry. If
  one link is missing, the card proves nothing.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-certificate-chain.sh --secret VALUE [OPTIONS]
  Windows       check-certificate-chain.bat --secret VALUE [OPTIONS]
  PowerShell    .\check-certificate-chain.ps1 --secret VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --secret VALUE        TLS Secret to check

OPTIONAL ARGUMENTS
  --host VALUE          Host name the certificate must be valid for
  --ca-file VALUE       CA certificate to verify against (default: ca.crt
                        from the same Secret)
  --min-days VALUE      Fail when fewer days are left [default: 14]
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
    ./check-certificate-chain.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local
    ./check-certificate-chain.sh --namespace demo --secret java-mtls-server-tls --ca-file ./certificates/java-mtls/ca.crt --output json
  Windows
    check-certificate-chain.bat --namespace istio-ingress --secret demo-tls --host shop.demo.local
    check-certificate-chain.bat --namespace demo --secret java-mtls-server-tls --ca-file .\certificates/java-mtls/ca.crt --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get secret <secret> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the public parts (tls.crt, ca.crt) are read from the Secret. The
  private key is never requested.
  Needs the right to read Secrets in the namespace.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
  get, list secret
  get on the non-resource URL /version

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl, kubectl not found on PATH.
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
  check-certificate-expiration, validate-tls-endpoint,
  validate-certificate-chain, get-certificate-expiration,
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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
'@
Initialize-Tk @{ Name = 'check-certificate-chain'; Purpose = 'Check the certificate in a TLS Secret - readable, chain complete up to its CA, valid for a host name, and not about to expire.'; Deps = 'openssl kubectl' } $TkHelp
Add-TkArg 'secret' 'value' '' 'k8sname' 1 'TLS Secret to check'
Add-TkArg 'host' 'value' '' 'str' 0 'Host name the certificate must be valid for'
Add-TkArg 'ca-file' 'value' '' 'file' 0 'CA certificate to verify against (default: ca.crt from the same Secret)'
Add-TkArg 'min-days' 'value' '14' 'posint' 0 'Fail when fewer days are left'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_secret_crt = (@'
{{with .data}}{{with index . "tls.crt"}}{{. | base64decode}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_secret_ca = (@'
{{with .data}}{{with index . "ca.crt"}}{{. | base64decode}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/tls.crt", 'tpl', $Tpl_secret_crt, 'secret', "$($Opt['secret'])")
    $Opt['ca'] = "$($Opt['ca-file'])"
    if (-not $Opt['ca-file']) {
        Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/ca.crt", 'tpl', $Tpl_secret_ca, 'secret', "$($Opt['secret'])")
        $Opt['n'] = Get-TkValue @('fn', 'tk_file_lines', "$(Get-TkVal 'TMP')/ca.crt")
        if ("$($Opt['n'])" -cne '0') {
            $Opt['ca'] = "$(Get-TkVal 'TMP')/ca.crt"
        }
    }
    Invoke-TkReport @('Certificate chain check')
    Invoke-TkField @('Secret', "$(Get-TkVal 'NS')/$($Opt['secret'])")
    Invoke-TkCheck @('The Secret holds a readable certificate (tls.crt)', 'ok', '', '12', 'tls.crt is missing or is not a PEM certificate.', 'get-secrets create-gateway-tls-secret', 'fn', 'tk_cert_days_left', "$(Get-TkVal 'TMP')/tls.crt")
    Invoke-TkEvidence @('Certificate', 'fn', 'tk_cert_info', "$(Get-TkVal 'TMP')/tls.crt")
    if ($Opt['ca']) {
        Invoke-TkCheck @('The chain is complete and valid up to the CA', 'ok', '', '12', 'The certificate does not chain up to the CA. ''unable to get local issuer certificate'': an intermediate is missing from tls.crt, or it was signed by another CA. ''certificate has expired'': outside its validity period.', 'validate-certificate-chain create-gateway-tls-secret', 'fn', 'tk_cert_verify', "$($Opt['ca'])", "$(Get-TkVal 'TMP')/tls.crt")
    } else {
        Invoke-TkSkip @('The chain is complete and valid up to the CA', 'The Secret has no ca.crt and no --ca-file was given, so there is no CA to check against. For a publicly trusted certificate use validate-tls-endpoint, which asks this computer''s trust store.')
    }
    if ($Opt['host']) {
        Invoke-TkCheck @("The certificate is valid for $($Opt['host'])", 'ok', '', '12', 'The host name is not among the certificate''s subject alternative names. Clients will refuse the connection.', 'create-certificate create-server-certificate', 'fn', 'tk_cert_has_san', "$(Get-TkVal 'TMP')/tls.crt", "$($Opt['host'])")
    }
    Invoke-TkCheck @("At least $($Opt['min-days']) day(s) are left", 'ge', "$($Opt['min-days'])", '12', 'The certificate expires soon or has expired.', 'renew-certificate create-gateway-tls-secret', 'fn', 'tk_cert_days_left', "$(Get-TkVal 'TMP')/tls.crt")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
