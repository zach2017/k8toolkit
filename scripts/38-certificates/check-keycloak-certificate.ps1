# =============================================================================
# check-keycloak-certificate.ps1 - Check that the gateway's certificate covers Keycloak's public host name and is valid.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : .\check-keycloak-certificate.ps1 --help   (or check-keycloak-certificate.bat /?)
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
  check-keycloak-certificate  (version 1.0.0, category 38-certificates)

PURPOSE
  Check that the gateway's certificate covers Keycloak's public host name
  and is valid.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script inspects the certificates
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-certificate.sh [OPTIONS]
  Windows       check-keycloak-certificate.bat [OPTIONS]
  PowerShell    .\check-keycloak-certificate.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --secret VALUE        TLS Secret of the gateway [default: demo-tls]
  --min-days VALUE      Fail when fewer days are left [default: 14]
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_GATEWAY_NAMESPACE)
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
    ./check-keycloak-certificate.sh
    ./check-keycloak-certificate.sh --output json
  Windows
    check-keycloak-certificate.bat
    check-keycloak-certificate.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: check-certificate-chain --namespace <ns> --secret <secret> --host <keycloak_host>
  --min-days <min-days> --output <output> [--context=<ctx>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Keycloak's host name comes from KEYCLOAK_HOST in your profile. Browsers
  and the Java applications reach Keycloak through the gateway under this
  name, so the gateway's certificate must list it.
  A token issuer address (https://HOST/realms/...) only works when this
  certificate is trusted by the applications: create a truststore with
  create-java-truststore and read docs/30-Certificate-Management.md.

REQUIRED DEPENDENCIES
  kubectl, openssl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, openssl not found on PATH.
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
  check-certificate-chain, check-keycloak-https, check-keycloak-hostname,
  validate-tls-endpoint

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
Initialize-Tk @{ Name = 'check-keycloak-certificate'; Purpose = 'Check that the gateway''s certificate covers Keycloak''s public host name and is valid.'; Deps = 'kubectl openssl' } $TkHelp
Add-TkArg 'secret' 'value' 'demo-tls' 'k8sname' 0 'TLS Secret of the gateway'
Add-TkArg 'min-days' 'value' '14' 'posint' 0 'Fail when fewer days are left'
Add-TkArg 'namespace' 'value' '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('check-certificate-chain', '--namespace', "$(Get-TkVal 'NS')", '--secret', "$($Opt['secret'])", '--host', "$(Get-TkVal 'CFG.KEYCLOAK_HOST')", '--min-days', "$($Opt['min-days'])", '--output', "$($Opt['output'])")
    if ($true) { $a += "--context=$(Get-TkVal 'CTX')" }
    Invoke-TkCall $a
}

Start-Tk { Invoke-Main }
