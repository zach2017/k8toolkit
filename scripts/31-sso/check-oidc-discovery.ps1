# =============================================================================
# check-oidc-discovery.ps1 - Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document).
#
# Category  : 31-sso (Single Sign-On)
# Operation : read-only
# Help      : .\check-oidc-discovery.ps1 --help   (or check-oidc-discovery.bat /?)
#
# Generated from registry/31-sso.yaml by tools/generate.py.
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
  check-oidc-discovery  (version 1.0.0, category 31-sso)

PURPOSE
  Check the addresses and settings Keycloak publishes for a realm (the
  OpenID Connect discovery document).

SIMPLE EXPLANATION
  The discovery document is the notice board of the front office: it lists
  where to sign in, where passes are issued and where the stamp can be
  checked. Every application reads the same board.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-oidc-discovery.sh [OPTIONS]
  Windows       check-oidc-discovery.bat [OPTIONS]
  PowerShell    .\check-oidc-discovery.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./check-oidc-discovery.sh
    ./check-oidc-discovery.sh --realm demorealm --output json
  Windows
    check-oidc-discovery.bat
    check-oidc-discovery.bat --realm demorealm --output json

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
  The document is read inside the Keycloak pod, so this works without a
  route at the gateway.
  Address: ISSUER/.well-known/openid-configuration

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
  check-oidc-issuer, check-jwks, check-keycloak-discovery, diagnose-oidc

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
  docs/22-Single-Sign-On.md
  https://www.keycloak.org/securing-apps/oidc-layers
  https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html
  https://istio.io/latest/docs/tasks/security/authorization/authz-custom/
  https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview
============================================================
'@
Initialize-Tk @{ Name = 'check-oidc-discovery'; Purpose = 'Check the addresses and settings Keycloak publishes for a realm (the OpenID Connect discovery document).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['kns'] = "$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')"
    $Opt['want'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])"
    Invoke-TkReport @('OpenID Connect discovery')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('Expected', "$($Opt['want'])")
    Invoke-TkCheck @('Keycloak answers and the realm exists', 'nonempty', '', '6', 'Keycloak did not return a discovery document for this realm. Is Keycloak running, and was the realm installed?', 'get-keycloak-status install-keycloak-realm', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkCheck @('The issuer is the public address', 'eq', "$($Opt['want'])", '8', 'Tokens will carry another issuer than applications expect. Keycloak''s hostname setting decides it.', 'check-oidc-issuer check-keycloak-hostname', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkCheck @('The sign-in address is public (the browser opens it)', 'match', "^$($Opt['want'])/protocol/openid-connect/auth`$", '8', 'The authorization address does not start with the public address.', 'check-keycloak-hostname', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'authorization_endpoint')
    Invoke-TkShow @('Token address', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'token_endpoint')
    Invoke-TkShow @('Key address (JWKS)', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'jwks_uri')
    Invoke-TkCheck @('A logout address is published (needed for single logout)', 'nonempty', '', '8', 'No end_session_endpoint: applications cannot end the Keycloak session at logout.', '', 'fn', 'tk_kc', "$($Opt['kns'])", 'oidc', "$($Opt['realm'])", 'end_session_endpoint')
    Invoke-TkCheck @('The realm publishes signing keys', 'nonempty', '', '15', 'No keys: nobody can verify tokens.', 'check-jwks', 'fn', 'tk_kc', "$($Opt['kns'])", 'jwks', "$($Opt['realm'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
