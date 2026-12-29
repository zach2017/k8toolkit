# =============================================================================
# logout-keycloak-user.ps1 - End every session of a user (single sign-out by an administrator).
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : .\logout-keycloak-user.ps1 --help   (or logout-keycloak-user.bat /?)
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
  logout-keycloak-user  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  End every session of a user (single sign-out by an administrator).

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script ends a
  sign-in session.

WHEN TO USE
  - A session must end now.

USAGE
  Linux/macOS   ./logout-keycloak-user.sh --username VALUE [OPTIONS]
  Windows       logout-keycloak-user.bat --username VALUE [OPTIONS]
  PowerShell    .\logout-keycloak-user.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./logout-keycloak-user.sh --username user1 --dry-run
    ./logout-keycloak-user.sh --username user1 --yes
  Windows
    logout-keycloak-user.bat --username user1 --dry-run
    logout-keycloak-user.bat --username user1 --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  Use it after a password reset, when a device is lost, or when roles were
  removed and must take effect now.
  An access token cannot be recalled. Short token lifetimes
  (update-keycloak-realm --set accessTokenLifespan=300) keep that window
  small.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-keycloak-sessions, reset-keycloak-password, disable-keycloak-user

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
Initialize-Tk @{ Name = 'logout-keycloak-user'; Purpose = 'End every session of a user (single sign-out by an administrator).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'username' 'value' '' 'name' 1 'User name'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['uid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])")
    Invoke-TkConfirm @("End every session of user $($Opt['username']) in realm $($Opt['realm'])? The user must sign in again in all applications.")
    Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', "users/$($Opt['uid'])/logout", '-r', "$($Opt['realm'])", '-s', "realm=$($Opt['realm'])", '-s', "user=$($Opt['uid'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Sessions of $($Opt['username']) were ended. Access tokens that were already issued stay valid until they expire (minutes); refresh tokens stop working at once.")
    }
}

Start-Tk { Invoke-Main }
