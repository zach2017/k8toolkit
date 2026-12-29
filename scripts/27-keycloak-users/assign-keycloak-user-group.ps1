# =============================================================================
# assign-keycloak-user-group.ps1 - Add a user to groups.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : .\assign-keycloak-user-group.ps1 --help   (or assign-keycloak-user-group.bat /?)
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
  assign-keycloak-user-group  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Add a user to groups.

SIMPLE EXPLANATION
  A Keycloak user is like one entry in the staff register: a name, a way to
  prove identity, and the roles that person holds. This script gives a role
  or membership to a user or group.

WHEN TO USE
  - Someone needs more access.

USAGE
  Linux/macOS   ./assign-keycloak-user-group.sh --username VALUE --group VALUE [OPTIONS]
  Windows       assign-keycloak-user-group.bat --username VALUE --group VALUE [OPTIONS]
  PowerShell    .\assign-keycloak-user-group.ps1 --username VALUE --group VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name
  --group VALUE         Group to join (repeatable)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --dry-run             Preview the change without applying it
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
    ./assign-keycloak-user-group.sh --username user1 --group developers --dry-run
    ./assign-keycloak-user-group.sh --username user1 --group developers
  Windows
    assign-keycloak-user-group.bat --username user1 --group developers --dry-run
    assign-keycloak-user-group.bat --username user1 --group developers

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
  Changes to roles and groups show up in the user's NEXT token: after
  signing in again, or when the application refreshes the token.
  The member gets every role of the group and, with the groups mapper, the
  group name in the token's 'groups' claim.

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
  get-keycloak-user, list-keycloak-groups, assign-keycloak-group-role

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
Initialize-Tk @{ Name = 'assign-keycloak-user-group'; Purpose = 'Add a user to groups.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'username' 'value' '' 'name' 1 'User name'
Add-TkArg 'group' 'multi' '' 'name' 1 'Group to join (repeatable)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['uid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])")
    foreach ($i in (Get-TkItems $Opt['group'])) {
        $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
        $Opt['gid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", "$($i)")
        Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'update', "users/$($Opt['uid'])/groups/$($Opt['gid'])", '-r', "$($Opt['realm'])", '-s', "realm=$($Opt['realm'])", '-s', "userId=$($Opt['uid'])", '-s', "groupId=$($Opt['gid'])", '-n')
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("User $($Opt['username']) is now a member of the group(s).")
    }
}

Start-Tk { Invoke-Main }
