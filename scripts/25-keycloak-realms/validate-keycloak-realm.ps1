# =============================================================================
# validate-keycloak-realm.ps1 - Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : read-only
# Help      : .\validate-keycloak-realm.ps1 --help   (or validate-keycloak-realm.bat /?)
#
# Generated from registry/25-keycloak-realms.yaml by tools/generate.py.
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
  validate-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Verify that the demonstration realm is complete - roles, groups, clients,
  users - and free of unsafe settings.

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script checks the Keycloak realms
  against the rules before anything is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-keycloak-realm.sh [OPTIONS]
  Windows       validate-keycloak-realm.bat [OPTIONS]
  PowerShell    .\validate-keycloak-realm.ps1 [OPTIONS]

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
    ./validate-keycloak-realm.sh
    ./validate-keycloak-realm.sh --realm demorealm --output json
  Windows
    validate-keycloak-realm.bat
    validate-keycloak-realm.bat --realm demorealm --output json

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
  The built-in Keycloak clients (account, admin-cli, ...) are part of the
  lists that the safety checks read.
  This validates configuration. A real sign-in is tested by test-oidc-login
  and test-client-credentials.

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
  install-keycloak-realm, list-keycloak-clients, list-keycloak-users,
  test-client-credentials, check-keycloak-discovery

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#admin-cli
  https://www.keycloak.org/docs/latest/server_admin/#configuring-realms
  https://www.keycloak.org/server/importExport
============================================================
'@
Initialize-Tk @{ Name = 'validate-keycloak-realm'; Purpose = 'Verify that the demonstration realm is complete - roles, groups, clients, users - and free of unsafe settings.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkReport @('Keycloak realm validation')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkCheck @('The realm exists', 'ok', '', '6', 'The realm was not found.', 'install-keycloak-realm list-keycloak-realms', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', "realms/$($Opt['realm'])", '--fields', 'realm')
    Invoke-TkSection @('Roles')
    Invoke-TkCheck @('Role admin', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'admin')
    Invoke-TkCheck @('Role developer', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'developer')
    Invoke-TkCheck @('Role user', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'user')
    Invoke-TkCheck @('Role viewer', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'viewer')
    Invoke-TkCheck @('Role service-reader', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'service-reader')
    Invoke-TkCheck @('Role service-writer', 'ok', '', '6', 'Role missing.', 'create-keycloak-role upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'roles', "$($Opt['realm'])", 'service-writer')
    Invoke-TkSection @('Groups')
    Invoke-TkCheck @('Group administrators', 'ok', '', '6', 'Group missing.', 'create-keycloak-group upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", 'administrators')
    Invoke-TkCheck @('Group developers', 'ok', '', '6', 'Group missing.', 'create-keycloak-group upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", 'developers')
    Invoke-TkCheck @('Group users', 'ok', '', '6', 'Group missing.', 'create-keycloak-group upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", 'users')
    Invoke-TkCheck @('Group viewers', 'ok', '', '6', 'Group missing.', 'create-keycloak-group upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", 'viewers')
    Invoke-TkSection @('Clients')
    Invoke-TkCheck @('Client java-web-client (Authorization Code with PKCE)', 'ok', '', '6', 'Client missing.', 'create-keycloak-client upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", 'java-web-client')
    Invoke-TkCheck @('Client java-api-server (resource server)', 'ok', '', '6', 'Client missing.', 'create-keycloak-client upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", 'java-api-server')
    Invoke-TkCheck @('Client java-service-client (Client Credentials)', 'ok', '', '6', 'Client missing.', 'create-keycloak-client upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", 'java-service-client')
    Invoke-TkCheck @('Client java-admin (Authorization Code with PKCE)', 'ok', '', '6', 'Client missing.', 'create-keycloak-client upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'clients', "$($Opt['realm'])", 'java-admin')
    Invoke-TkSection @('Users')
    Invoke-TkCheck @('User admin', 'ok', '', '6', 'User missing.', 'create-keycloak-user upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", 'admin')
    Invoke-TkCheck @('User developer', 'ok', '', '6', 'User missing.', 'create-keycloak-user upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", 'developer')
    Invoke-TkCheck @('User user1', 'ok', '', '6', 'User missing.', 'create-keycloak-user upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", 'user1')
    Invoke-TkCheck @('User viewer', 'ok', '', '6', 'User missing.', 'create-keycloak-user upgrade-keycloak-realm', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", 'viewer')
    Invoke-TkSection @('Safety')
    Invoke-TkCheck @('No client allows the password grant (direct access grants)', 'empty', '', '8', 'These clients accept user names and passwords directly (Resource Owner Password Credentials). Applications then see passwords; the flow is deprecated.', 'update-keycloak-client describe-keycloak-client', 'grep', '[[:space:]]true$', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'clientId,directAccessGrantsEnabled', 'clients', '-r', "$($Opt['realm'])")
    Invoke-TkCheck @('No client allows the implicit flow', 'empty', '', '8', 'These clients receive tokens in the browser address bar (implicit flow), where they leak into history and logs.', 'update-keycloak-client', 'grep', '[[:space:]]true$', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'clientId,implicitFlowEnabled', 'clients', '-r', "$($Opt['realm'])")
    Invoke-TkWcheck @('No client has a wildcard redirect URI', 'empty', '', '20', 'A wildcard lets an attacker have login codes sent to an address of their choice below that pattern.', 'configure-keycloak-redirect-uri', 'grep', '[*]', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'clientId,redirectUris', 'clients', '-r', "$($Opt['realm'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
