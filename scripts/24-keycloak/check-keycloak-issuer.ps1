# =============================================================================
# check-keycloak-issuer.ps1 - Check that a realm's issuer is the public https address, also when Keycloak is asked from inside the cluster.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\check-keycloak-issuer.ps1 --help   (or check-keycloak-issuer.bat /?)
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
  check-keycloak-issuer  (version 1.0.0, category 24-keycloak)

PURPOSE
  Check that a realm's issuer is the public https address, also when
  Keycloak is asked from inside the cluster.

SIMPLE EXPLANATION
  The issuer is the name of the office printed on every hall pass. Every
  door compares that name with the one it trusts. There must be exactly one
  spelling, wherever the pass is shown.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-keycloak-issuer.sh [OPTIONS]
  Windows       check-keycloak-issuer.bat [OPTIONS]
  PowerShell    .\check-keycloak-issuer.ps1 [OPTIONS]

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
    ./check-keycloak-issuer.sh
    ./check-keycloak-issuer.sh --realm demorealm --output json
  Windows
    check-keycloak-issuer.bat
    check-keycloak-issuer.bat --realm demorealm --output json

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
  The sign-in address must be the PUBLIC one (a browser goes there). Token
  and key addresses may be internal for in-cluster callers; that is
  intended.
  Spring Boot: set issuer-uri to the public issuer and, if pods cannot reach
  the public address, jwk-set-uri to the in-cluster key address (the
  toolkit's charts do this with APP_OIDC_INTERNAL_ISSUER_URI).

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
  check-keycloak-hostname, check-keycloak-discovery, check-keycloak-jwks,
  check-oidc-issuer, diagnose-jwt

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
Initialize-Tk @{ Name = 'check-keycloak-issuer'; Purpose = 'Check that a realm''s issuer is the public https address, also when Keycloak is asked from inside the cluster.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkReport @('Keycloak issuer check')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('Expected issuer', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])")
    Invoke-TkCheck @('The issuer seen from INSIDE the pod is the public address', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])", '8', 'Keycloak announces a different issuer when asked from inside the cluster. Applications that validate tokens against the internal address will reject every token (''iss claim is not valid'').', 'check-keycloak-hostname install-keycloak', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'issuer')
    Invoke-TkShow @('Key address offered to in-cluster callers (jwks_uri)', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'jwks_uri')
    Invoke-TkShow @('Token address offered to in-cluster callers', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'token_endpoint')
    Invoke-TkShow @('Sign-in address for browsers', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$($Opt['realm'])", 'authorization_endpoint')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
