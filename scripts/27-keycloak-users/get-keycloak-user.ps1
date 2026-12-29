# =============================================================================
# get-keycloak-user.ps1 - Show one user - account state, groups and roles.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : read-only
# Help      : .\get-keycloak-user.ps1 --help   (or get-keycloak-user.bat /?)
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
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
  get-keycloak-user  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Show one user - account state, groups and roles.

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script reads the
  current Keycloak users and shows them, so you can see what exists and how
  it is doing.

WHEN TO USE
  - You want to see the current Keycloak users.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-user.sh --username VALUE [OPTIONS]
  Windows       get-keycloak-user.bat --username VALUE [OPTIONS]
  PowerShell    .\get-keycloak-user.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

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
    ./get-keycloak-user.sh --username user1
    ./get-keycloak-user.sh --realm demorealm --username admin --output json
  Windows
    get-keycloak-user.bat --username user1
    get-keycloak-user.bat --realm demorealm --username admin --output json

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
  Roles 'in effect' are what the token will contain: roles given directly
  plus roles inherited from groups and composite roles.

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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  list-keycloak-users, assign-keycloak-user-role,
  assign-keycloak-user-group, get-keycloak-sessions, decode-jwt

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
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions
============================================================
'@
Initialize-Tk @{ Name = 'get-keycloak-user'; Purpose = 'Show one user - account state, groups and roles.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'username' 'value' '' 'name' 1 'User name'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['uid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])")
    Invoke-TkReport @('Keycloak user')
    Invoke-TkField @('Realm', "$($Opt['realm'])")
    Invoke-TkField @('User name', "$($Opt['username'])")
    Invoke-TkShow @('Account (enabled, e-mail, name)', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'enabled,email,firstName,lastName', "users/$($Opt['uid'])", '-r', "$($Opt['realm'])")
    Invoke-TkShow @('Groups', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'name', "users/$($Opt['uid'])/groups", '-r', "$($Opt['realm'])")
    Invoke-TkShow @('Realm roles given directly', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get-roles', '-r', "$($Opt['realm'])", '--uusername', "$($Opt['username'])", '--fields', 'name', '--format', 'csv', '--noquotes')
    Invoke-TkShow @('Realm roles in effect (direct and through groups)', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get-roles', '-r', "$($Opt['realm'])", '--uusername', "$($Opt['username'])", '--effective', '--fields', 'name', '--format', 'csv', '--noquotes')
    Invoke-TkStat @('Active sessions', 'sessions', 'count', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'id', "users/$($Opt['uid'])/sessions", '-r', "$($Opt['realm'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
