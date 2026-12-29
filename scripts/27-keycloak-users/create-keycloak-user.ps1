# =============================================================================
# create-keycloak-user.ps1 - Create a user, set the password, and optionally add groups and roles.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-user.ps1 --help   (or create-keycloak-user.bat /?)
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
  create-keycloak-user  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Create a user, set the password, and optionally add groups and roles.

SIMPLE EXPLANATION
  Creating a user is issuing a new ID card: a name, a secret only that
  person knows (the password), and the departments (groups) whose badges the
  person gets.

WHEN TO USE
  - You need a new Keycloak user.

USAGE
  Linux/macOS   ./create-keycloak-user.sh --username VALUE [OPTIONS]
  Windows       create-keycloak-user.bat --username VALUE [OPTIONS]
  PowerShell    .\create-keycloak-user.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --email VALUE         E-mail address
  --first-name VALUE    First name
  --last-name VALUE     Last name
  --group VALUE         Group to join (repeatable)
  --role VALUE          Realm role to give directly (repeatable; groups are
                        usually better)
  --password-file VALUE File that holds the password (first line). Without
                        it, and without --from-secret, you are asked at a
                        hidden prompt
  --from-secret VALUE   Take the password from this Kubernetes Secret in the
                        Keycloak namespace (key: the user name, or
                        --secret-key)
  --secret-key VALUE    Key inside that Secret (default: the user name)
  --temporary           The user must choose a new password at the next
                        sign-in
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
    ./create-keycloak-user.sh --username maria --email maria@demo.local --first-name Maria --last-name Meyer --group developers --password-file ./secrets/maria-password.txt --dry-run
    ./create-keycloak-user.sh --username maria --email maria@demo.local --group developers --temporary
    ./create-keycloak-user.sh --username user1 --group users --from-secret keycloak-demo-users
  Windows
    create-keycloak-user.bat --username maria --email maria@demo.local --first-name Maria --last-name Meyer --group developers --password-file .\secrets/maria-password.txt --dry-run
    create-keycloak-user.bat --username maria --email maria@demo.local --group developers --temporary
    create-keycloak-user.bat --username user1 --group users --from-secret keycloak-demo-users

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
  The password is read from the file, the Secret or the hidden prompt and
  sent to the pod on standard input. It never appears in output, in logs or
  on a command line.
  An existing user is left exactly as it is - running the script twice never
  resets a password.
  --temporary makes Keycloak ask for a new password at the first sign-in:
  use it whenever YOU chose the password for someone else.
  Keycloak may refuse a password that breaks the realm's password policy;
  the user then exists without a password (reset-keycloak-password).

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
  list-keycloak-users, get-keycloak-user, reset-keycloak-password,
  assign-keycloak-user-group, create-keycloak-demo-users-secret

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
Initialize-Tk @{ Name = 'create-keycloak-user'; Purpose = 'Create a user, set the password, and optionally add groups and roles.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'username' 'value' '' 'name' 1 'User name'
Add-TkArg 'email' 'value' '' 'str' 0 'E-mail address'
Add-TkArg 'first-name' 'value' '' 'str' 0 'First name'
Add-TkArg 'last-name' 'value' '' 'str' 0 'Last name'
Add-TkArg 'group' 'multi' '' 'name' 0 'Group to join (repeatable)'
Add-TkArg 'role' 'multi' '' 'name' 0 'Realm role to give directly (repeatable; groups are usually better)'
Add-TkArg 'password-file' 'value' '' 'file' 0 'File that holds the password (first line). Without it, and without --from-secret, you are asked at a hidden prompt'
Add-TkArg 'from-secret' 'value' '' 'k8sname' 0 'Take the password from this Kubernetes Secret in the Keycloak namespace (key: the user name, or --secret-key)'
Add-TkArg 'secret-key' 'value' '' 'str' 0 'Key inside that Secret (default: the user name)'
Add-TkArg 'temporary' 'flag' '' '' 0 'The user must choose a new password at the next sign-in'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['secret-key']) { $Opt['secret-key'] = "$($Opt['username'])" }
    $Opt['ref'] = ''
    if ($Opt['from-secret']) {
        $Opt['ref'] = "$(Get-TkVal 'NS')/$($Opt['from-secret'])"
    }
    if ((Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])"))) {
        Invoke-TkNote @("User $($Opt['username']) already exists in realm $($Opt['realm']). Nothing was changed; the password was NOT reset (use reset-keycloak-password).")
    } else {
        $a = @("$(Get-TkVal 'NS')", 'create', 'users', '-r', "$($Opt['realm'])", '-s', "username=$($Opt['username'])", '-s', 'enabled=true', '-s', 'emailVerified=true')
        if ($Opt['email']) { $a += '-s' }
        if ($Opt['email']) { $a += "email=$($Opt['email'])" }
        if ($Opt['first-name']) { $a += '-s' }
        if ($Opt['first-name']) { $a += "firstName=$($Opt['first-name'])" }
        if ($Opt['last-name']) { $a += '-s' }
        if ($Opt['last-name']) { $a += "lastName=$($Opt['last-name'])" }
        Invoke-TkKcRun $a
        $a = @("$(Get-TkVal 'NS')", "$($Opt['password-file'])", "$($Opt['ref'])", "$($Opt['secret-key'])", 'set-password', "$($Opt['realm'])", "$($Opt['username'])")
        if ($Opt['temporary']) { $a += 'temporary' }
        Invoke-TkKcSecret $a
        if (-not $Opt['dry-run']) {
            $Opt['uid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])")
            foreach ($i in (Get-TkItems $Opt['group'])) {
                $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
                $Opt['gid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'groups', "$($Opt['realm'])", "$($i)")
                Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'update', "users/$($Opt['uid'])/groups/$($Opt['gid'])", '-r', "$($Opt['realm'])", '-s', "realm=$($Opt['realm'])", '-s', "userId=$($Opt['uid'])", '-s', "groupId=$($Opt['gid'])", '-n')
            }
            foreach ($i in (Get-TkItems $Opt['role'])) {
                $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
                Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'add-roles', '-r', "$($Opt['realm'])", '--uusername', "$($Opt['username'])", '--rolename', "$($i)")
            }
            Invoke-TkNote @("User $($Opt['username']) was created in realm $($Opt['realm']).")
        }
    }
}

Start-Tk { Invoke-Main }
