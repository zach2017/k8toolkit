# =============================================================================
# get-keycloak-sessions.ps1 - List the active sign-in sessions of a user.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : read-only
# Help      : .\get-keycloak-sessions.ps1 --help   (or get-keycloak-sessions.bat /?)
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
  get-keycloak-sessions  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  List the active sign-in sessions of a user.

SIMPLE EXPLANATION
  A session is the visitor badge Keycloak hands out at sign-in: as long as
  it is valid, the user is not asked for the password again and applications
  can fetch fresh tokens. Single sign-on works because all applications
  share this one badge.

WHEN TO USE
  - You want to see the current Keycloak users.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-sessions.sh --username VALUE [OPTIONS]
  Windows       get-keycloak-sessions.bat --username VALUE [OPTIONS]
  PowerShell    .\get-keycloak-sessions.ps1 --username VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --username VALUE      User name

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-keycloak-sessions.sh --username user1
    ./get-keycloak-sessions.sh --username user1 --output json
  Windows
    get-keycloak-sessions.bat --username user1
    get-keycloak-sessions.bat --username user1 --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Times are milliseconds since 1970 (UTC), as Keycloak stores them.
  A session ends at sign-out, after the idle timeout, after the maximum
  lifetime, or when an administrator ends it (logout-keycloak-user).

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

RELATED SCRIPTS
  logout-keycloak-user, get-keycloak-user, get-keycloak-events,
  update-keycloak-realm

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
Initialize-Tk @{ Name = 'get-keycloak-sessions'; Purpose = 'List the active sign-in sessions of a user.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'username' 'value' '' 'name' 1 'User name'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['uid'] = Get-TkValue @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'id', 'users', "$($Opt['realm'])", "$($Opt['username'])")
    Invoke-TkTable @('SESSION-ID,IP-ADDRESS,STARTED-MS,LAST-ACCESS-MS', 'fn', 'tk_kc_table', "$(Get-TkVal 'NS')", 'id,ipAddress,start,lastAccess', "users/$($Opt['uid'])/sessions", '-r', "$($Opt['realm'])")
}

Start-Tk { Invoke-Main }
