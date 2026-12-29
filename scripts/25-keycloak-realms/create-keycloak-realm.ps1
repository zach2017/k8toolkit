# =============================================================================
# create-keycloak-realm.ps1 - Create an empty realm.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\create-keycloak-realm.ps1 --help   (or create-keycloak-realm.bat /?)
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
  create-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Create an empty realm.

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script creates new Keycloak realms from
  the options you give it.

WHEN TO USE
  - You need a new Keycloak realm.

USAGE
  Linux/macOS   ./create-keycloak-realm.sh --realm VALUE [OPTIONS]
  Windows       create-keycloak-realm.bat --realm VALUE [OPTIONS]
  PowerShell    .\create-keycloak-realm.ps1 --realm VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --realm VALUE         Name of the new realm (lower-case letters, digits,
                        hyphens) [default: profile KEYCLOAK_REALM]

OPTIONAL ARGUMENTS
  --display-name VALUE  Name shown on the sign-in page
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
    ./create-keycloak-realm.sh --realm shop --display-name 'Shop Demo' --dry-run
    ./create-keycloak-realm.sh --realm shop --display-name 'Shop Demo'
  Windows
    create-keycloak-realm.bat --realm shop --display-name 'Shop Demo' --dry-run
    create-keycloak-realm.bat --realm shop --display-name 'Shop Demo'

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
  For the complete demonstration realm use install-keycloak-realm instead.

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
  list-keycloak-realms, update-keycloak-realm, create-keycloak-client,
  create-keycloak-user, delete-keycloak-realm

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
Initialize-Tk @{ Name = 'create-keycloak-realm'; Purpose = 'Create an empty realm.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 1 'Name of the new realm (lower-case letters, digits, hyphens)'
Add-TkArg 'display-name' 'value' '' 'str' 0 'Name shown on the sign-in page'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', "realms/$($Opt['realm'])", '--fields', 'realm'))) {
        Invoke-TkNote @("Realm $($Opt['realm']) already exists. Nothing was changed.")
    } else {
        if ($Opt['display-name']) {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'realms', '-s', "realm=$($Opt['realm'])", '-s', 'enabled=true', '-s', "displayName=$($Opt['display-name'])")
        } else {
            Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'create', 'realms', '-s', "realm=$($Opt['realm'])", '-s', 'enabled=true')
        }
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("Realm $($Opt['realm']) was created (empty). Issuer: https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$($Opt['realm'])")
        }
    }
}

Start-Tk { Invoke-Main }
