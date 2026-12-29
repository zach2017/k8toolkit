# =============================================================================
# delete-keycloak-realm.ps1 - Delete a realm with everything in it - users, clients, roles, groups and sessions.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-keycloak-realm.ps1 --help   (or delete-keycloak-realm.bat /?)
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
  delete-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Delete a realm with everything in it - users, clients, roles, groups and
  sessions.

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script removes Keycloak realms after
  asking for confirmation.

WHEN TO USE
  - The Keycloak realm is no longer needed.

USAGE
  Linux/macOS   ./delete-keycloak-realm.sh --realm VALUE [OPTIONS]
  Windows       delete-keycloak-realm.bat --realm VALUE [OPTIONS]
  PowerShell    .\delete-keycloak-realm.ps1 --realm VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --realm VALUE         Realm to delete [default: profile KEYCLOAK_REALM]

OPTIONAL ARGUMENTS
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
    ./delete-keycloak-realm.sh --realm shop --dry-run
    ./delete-keycloak-realm.sh --realm shop --yes
  Windows
    delete-keycloak-realm.bat --realm shop --dry-run
    delete-keycloak-realm.bat --realm shop --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Every application of the realm loses sign-in at once;
  tokens that were already issued stop validating as soon as the
  applications refresh the realm's keys..
  Administrator permissions: not required.
  Runs the helper kc-admin.sh inside the Keycloak pod (kubectl exec). Needs
  the pods/exec permission in the Keycloak namespace.
  Keycloak has no dry run: --dry-run prints the command that WOULD run and
  changes nothing.
  You are asked to type the realm name (or pass --yes in automation).
  Take a backup first: backup-keycloak. Removing a Helm release never
  deletes a realm; only this script does.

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
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  backup-keycloak, list-keycloak-realms, uninstall-keycloak-realm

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
Initialize-Tk @{ Name = 'delete-keycloak-realm'; Purpose = 'Delete a realm with everything in it - users, clients, roles, groups and sessions.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 1 'Realm to delete'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['realm'])" -ceq 'master') {
        Invoke-TkFail @('16', 'The realm ''master'' administers Keycloak itself and cannot be deleted.')
    }
    if (-not (Test-TkOk @('fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', "realms/$($Opt['realm'])", '--fields', 'realm'))) {
        Invoke-TkNote @("Realm $($Opt['realm']) does not exist. Nothing to do.")
    } else {
        Invoke-TkConfirmName @("$($Opt['realm'])", "Deleting realm $($Opt['realm']) removes ALL its users, clients, roles, groups and sessions. This cannot be undone.")
        $Opt['yes'] = 'true'
        Invoke-TkKcRun @("$(Get-TkVal 'NS')", 'delete', "realms/$($Opt['realm'])")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @("Realm $($Opt['realm']) was deleted. Applications that use it can no longer sign users in.")
        }
    }
}

Start-Tk { Invoke-Main }
