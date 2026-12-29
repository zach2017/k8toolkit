# =============================================================================
# import-keycloak-realm.ps1 - Import clients, roles, groups and users from a JSON file into an existing realm (partial import).
#
# Category  : 25-keycloak-realms (Keycloak realms, roles and groups)
# Operation : CHANGE (modifies resources)
# Help      : .\import-keycloak-realm.ps1 --help   (or import-keycloak-realm.bat /?)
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
  import-keycloak-realm  (version 1.0.0, category 25-keycloak-realms)

PURPOSE
  Import clients, roles, groups and users from a JSON file into an existing
  realm (partial import).

SIMPLE EXPLANATION
  A realm is like the staff register of one store chain: its own employees,
  its own roles, its own rules. This script loads saved Keycloak realms into
  the target system.

WHEN TO USE
  - Moving configuration between environments.

USAGE
  Linux/macOS   ./import-keycloak-realm.sh --file VALUE [OPTIONS]
  Windows       import-keycloak-realm.bat --file VALUE [OPTIONS]
  PowerShell    .\import-keycloak-realm.ps1 --file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --file VALUE          JSON file in Keycloak's realm format (clients,
                        roles, groups, users)

OPTIONAL ARGUMENTS
  --realm VALUE         Keycloak realm [default: profile KEYCLOAK_REALM]
  --if-exists VALUE     What to do with objects that already exist [default:
                        SKIP]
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
    ./import-keycloak-realm.sh --file ./examples/realm/extra-clients.json --dry-run
    ./import-keycloak-realm.sh --file ./examples/realm/extra-clients.json --if-exists SKIP
  Windows
    import-keycloak-realm.bat --file .\examples/realm/extra-clients.json --dry-run
    import-keycloak-realm.bat --file .\examples/realm/extra-clients.json --if-exists SKIP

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
  SKIP (default) keeps what exists - safe to repeat. FAIL stops at the first
  duplicate. OVERWRITE replaces and asks for confirmation.
  The file travels to the pod on standard input. If it contains secrets or
  passwords, protect it like a secret and delete it afterwards; never commit
  it.
  The answer lists how many objects were added, skipped and overwritten.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  export-keycloak-realm, install-keycloak-realm, validate-keycloak-realm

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
Initialize-Tk @{ Name = 'import-keycloak-realm'; Purpose = 'Import clients, roles, groups and users from a JSON file into an existing realm (partial import).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'realm' 'value' '@CFG:KEYCLOAK_REALM' 'name' 0 'Keycloak realm'
Add-TkArg 'file' 'value' '' 'file' 1 'JSON file in Keycloak''s realm format (clients, roles, groups, users)'
Add-TkArg 'if-exists' 'value' 'SKIP' 'enum:SKIP,FAIL,OVERWRITE' 0 'What to do with objects that already exist'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['if-exists'])" -ceq 'OVERWRITE') {
        Invoke-TkConfirm @("OVERWRITE replaces existing clients, roles, groups and users of realm $($Opt['realm']) with the content of the file, including their secrets and passwords.")
    }
    Invoke-TkKcFile @("$(Get-TkVal 'NS')", "$($Opt['file'])", 'create', 'partialImport', '-r', "$($Opt['realm'])", '-s', "ifResourceExists=$($Opt['if-exists'])", '-o', '-f', '-')
}

Start-Tk { Invoke-Main }
