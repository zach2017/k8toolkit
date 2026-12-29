# =============================================================================
# check-keycloak-discovery.ps1 - Check that a realm's OpenID Connect discovery document is served and complete.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-discovery.ps1 --help   (or check-keycloak-discovery.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  check-keycloak-discovery  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that a realm's OpenID Connect discovery document is served and
  complete.

SIMPLE EXPLANATION
  The discovery document is the office's information leaflet: where to sign
  in, where to exchange a code for a token, where the public keys are.
  Applications read it once at start and need nothing else to be configured
  by hand.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-discovery.sh [OPTIONS]
  Windows       check-keycloak-discovery.bat [OPTIONS]
  PowerShell    .\check-keycloak-discovery.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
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
    ./check-keycloak-discovery.sh
    ./check-keycloak-discovery.sh --realm demorealm
  Windows
    check-keycloak-discovery.bat
    check-keycloak-discovery.bat --realm demorealm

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
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  The check asks Keycloak inside its own pod, so it works before any route
  or certificate exists. check-keycloak-https tests the public address.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version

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
  check-keycloak-issuer, check-keycloak-jwks, check-keycloak-https,
  list-keycloak-realms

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'check-keycloak-discovery'; Purpose = 'Check that a realm''s OpenID Connect discovery document is served and complete.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Keycloak discovery check')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('Document', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])/.well-known/openid-configuration")
    Invoke-TkCheck @('The realm exists and serves its discovery document', 'nonempty', '', '6', 'No discovery document. The realm does not exist (install-keycloak-realm), or Keycloak is not ready.', 'list-keycloak-realms get-keycloak-status', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkCheck @('It names a sign-in address (authorization_endpoint)', 'match', '^https://', '8', 'The sign-in address is missing or not https: browsers refuse to send login cookies.', 'check-keycloak-hostname', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'authorization_endpoint')
    Invoke-TkCheck @('It names a token address (token_endpoint)', 'nonempty', '', '8', 'No token address.', 'get-keycloak-logs', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'token_endpoint')
    Invoke-TkCheck @('It names a key address (jwks_uri)', 'nonempty', '', '8', 'No key address.', 'check-keycloak-jwks', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'jwks_uri')
    Invoke-TkCheck @('It names a sign-out address (end_session_endpoint)', 'nonempty', '', '8', 'No sign-out address.', 'get-keycloak-logs', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'end_session_endpoint')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
