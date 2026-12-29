# =============================================================================
# create-keycloak-role.ps1 - Create a realm role.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-role.ps1 --help   (or create-keycloak-role.bat /?)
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
  create-keycloak-role  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Create a realm role.

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script creates new Keycloak realms from
  the options you give it.

WHEN TO USE
  - You need a new Keycloak realm.

USAGE
  Linux/macOS   ./create-keycloak-role.sh --role VALUE [OPTIONS]
  Windows       create-keycloak-role.bat --role VALUE [OPTIONS]
  PowerShell    .\create-keycloak-role.ps1 --role VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --role VALUE          Name of the role

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --description VALUE   What the role is for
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
    ./create-keycloak-role.sh --role auditor --description 'May read audit reports' --dry-run
    ./create-keycloak-role.sh --role auditor --description 'May read audit reports'
  Windows
    create-keycloak-role.bat --role auditor --description 'May read audit reports' --dry-run
    create-keycloak-role.bat --role auditor --description 'May read audit reports'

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
  Safe to run again: when the object already exists the script says so and
  changes nothing.
  Give roles to groups (assign-keycloak-group-role) rather than to single
  users: membership is then the only thing to maintain.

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
  list-keycloak-roles, assign-keycloak-group-role, assign-keycloak-user-role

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
Initialize-Tk @{ Name = 'create-keycloak-role'; Purpose = 'Create a realm role.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'role' 'value' '' 'name' 1 'Name of the role'
Add-TkArg 'description' 'value' '' 'str' 0 'What the role is for'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', "roles/$($Opt['role'])", '-r', "$($Opt['realm'])", '--fields', 'name'))) {
        Invoke-TkNote @("Role $($Opt['role']) already exists in realm $($Opt['realm']). Nothing was changed.")
    } else {
        if ($Opt['description']) {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'roles', '-r', "$($Opt['realm'])", '-s', "name=$($Opt['role'])", '-s', "description=$($Opt['description'])")
        } else {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'roles', '-r', "$($Opt['realm'])", '-s', "name=$($Opt['role'])")
        }
    }
}

Start-Tk { Invoke-Main }
