# =============================================================================
# export-keycloak-realm.ps1 - Export a realm's configuration to files - settings, clients (without secrets), roles and groups.
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : read-only
# Help      : .\export-keycloak-realm.ps1 --help   (or export-keycloak-realm.bat /?)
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
  export-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Export a realm's configuration to files - settings, clients (without
  secrets), roles and groups.

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script saves a copy of the Keycloak
  realms to a file.

WHEN TO USE
  - You want to keep, compare or share the current state.

USAGE
  Linux/macOS   ./export-keycloak-realm.sh [OPTIONS]
  Windows       export-keycloak-realm.bat [OPTIONS]
  PowerShell    .\export-keycloak-realm.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --output-dir VALUE    Folder for the export files [default:
                        ./backups/keycloak]
  --include-users       Also export the user list (names and attributes;
                        never passwords)
  --force               Overwrite an existing file
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./export-keycloak-realm.sh
    ./export-keycloak-realm.sh --realm demorealm --output-dir ./backups/keycloak-review --include-users
  Windows
    export-keycloak-realm.bat
    export-keycloak-realm.bat --realm demorealm --output-dir .\backups/keycloak-review --include-users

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
  The client list is fetched WITHOUT the secret field. Keycloak never
  returns user passwords.
  This is a readable inventory for reviews and for rebuilding a test realm.
  A complete backup (with credentials) is the database dump:
  backup-keycloak.
  Existing files are not overwritten unless --force is given.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  import-keycloak-realm, backup-keycloak, describe-keycloak-realm,
  list-keycloak-clients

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
Initialize-Tk @{ Name = 'export-keycloak-realm'; Purpose = 'Export a realm''s configuration to files - settings, clients (without secrets), roles and groups.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'output-dir' 'value' './backups/keycloak' 'path' 0 'Folder for the export files'
Add-TkArg 'include-users' 'flag' '' '' 0 'Also export the user list (names and attributes; never passwords)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkSaveTo @("$($Opt['output-dir'])/$($Opt['realm'])-realm.json", 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', "realms/$($Opt['realm'])")
    Invoke-TkSaveTo @("$($Opt['output-dir'])/$($Opt['realm'])-clients.json", 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', 'clients', '-r', "$($Opt['realm'])", '--fields', 'id,clientId,name,description,enabled,publicClient,bearerOnly,protocol,standardFlowEnabled,implicitFlowEnabled,directAccessGrantsEnabled,serviceAccountsEnabled,rootUrl,baseUrl,redirectUris,webOrigins,attributes,protocolMappers,defaultClientScopes,optionalClientScopes')
    Invoke-TkSaveTo @("$($Opt['output-dir'])/$($Opt['realm'])-roles.json", 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', 'roles', '-r', "$($Opt['realm'])")
    Invoke-TkSaveTo @("$($Opt['output-dir'])/$($Opt['realm'])-groups.json", 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', 'groups', '-r', "$($Opt['realm'])")
    if ($Opt['include-users']) {
        Invoke-TkSaveTo @("$($Opt['output-dir'])/$($Opt['realm'])-users.json", 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'get', 'users', '-r', "$($Opt['realm'])", '--offset', '0', '--limit', '1000')
        Invoke-TkWarn @('The user list contains personal data (names, e-mail addresses). Store and share it accordingly.')
    }
    Invoke-TkNote @("Exported realm $($Opt['realm']) to $($Opt['output-dir']). No client secret and no password is in these files.")
}

Start-Tk { Invoke-Main }
