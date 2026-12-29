# =============================================================================
# rotate-postgresql-password.ps1 - Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : .\rotate-postgresql-password.ps1 --help   (or rotate-postgresql-password.bat /?)
#
# Generated from registry/28-postgresql.yaml by tools/generate.py.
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
  rotate-postgresql-password  (version 1.0.0, category 28-postgresql)

PURPOSE
  Give the application database user a new random password - in both
  Kubernetes Secrets and in PostgreSQL itself.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script replaces a credential or certificate
  with a fresh one.

WHEN TO USE
  - On a schedule, or after a suspected leak.

USAGE
  Linux/macOS   ./rotate-postgresql-password.sh [OPTIONS]
  Windows       rotate-postgresql-password.bat [OPTIONS]
  PowerShell    .\rotate-postgresql-password.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --username VALUE      Application database user [default: keycloak]
  --keycloak-namespace VALUE
                        Namespace of Keycloak's copy (Secret keycloak-db)
                        [default: profile KEYCLOAK_NAMESPACE]
  --generate VALUE      Length of the new password [default: 32]
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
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
    ./rotate-postgresql-password.sh --dry-run
    ./rotate-postgresql-password.sh --yes
  Windows
    rotate-postgresql-password.bat --dry-run
    rotate-postgresql-password.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret postgresql-auth -o name
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/app.json (adds
  --dry-run=server with --dry-run)
  kubectl patch secret keycloak-db --namespace=<keycloak-namespace> --type=merge
  --patch-file=<tmp>/app.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: Keycloak's open database connections keep working, but
  new ones fail until Keycloak has been restarted with the new password..
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.
  The new password goes to PostgreSQL on standard input (ALTER ROLE), never
  on a command line.
  If a step fails halfway, run the script again: the Kubernetes Secret is
  the source of truth and the database is set from it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  patch secret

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
  create-postgresql-secret, restart-keycloak, check-keycloak-database,
  check-postgresql-connectivity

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
  docs/19-Keycloak-Installation.md
  https://www.postgresql.org/docs/18/index.html
  https://hub.docker.com/_/postgres
  https://www.keycloak.org/server/db
============================================================
'@
Initialize-Tk @{ Name = 'rotate-postgresql-password'; Purpose = 'Give the application database user a new random password - in both Kubernetes Secrets and in PostgreSQL itself.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'username' 'value' 'keycloak' 'name' 0 'Application database user'
Add-TkArg 'keycloak-namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of Keycloak''s copy (Secret keycloak-db)'
Add-TkArg 'generate' 'value' '32' 'posint' 0 'Length of the new password'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['keep-newline'] = ''
    if (-not (Test-TkOk @('kn', 'get', 'secret', 'postgresql-auth', '-o', 'name'))) {
        Invoke-TkFail @('6', "Secret postgresql-auth was not found in namespace $(Get-TkVal 'NS'). Run create-postgresql-secret.")
    }
    Invoke-TkConfirm @("Changing the password of database user $($Opt['username']): Keycloak must be restarted afterwards and cannot reach the database until then.")
    if ($Opt['dry-run']) {
        Invoke-TkNote @("PREVIEW: would generate a new password, store it in secret/postgresql-auth ($(Get-TkVal 'NS')) and secret/keycloak-db ($($Opt['keycloak-namespace'])), and run ALTER ROLE $($Opt['username']) in PostgreSQL.")
    } else {
        Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/app-password.txt", 'fn', 'tk_random_string', "$($Opt['generate'])")
        $Opt['value-file'] = "$(Get-TkVal 'TMP')/app-password.txt"
        $Opt['generate'] = ''
        Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/app.json", 'password')
        Invoke-TkMutate @('Store the new application password in secret/postgresql-auth (value hidden)', 'patch', 'secret', 'postgresql-auth', '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/app.json")
        Invoke-TkCmutate @('Store the same password in secret/keycloak-db (value hidden)', 'patch', 'secret', 'keycloak-db', "--namespace=$($Opt['keycloak-namespace'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/app.json")
        Invoke-TkPgPassword @("$(Get-TkVal 'NS')", "$($Opt['username'])", '', "$(Get-TkVal 'NS')/postgresql-auth", 'password')
        Invoke-TkNote @('Rotated. Restart Keycloak so that it reads the new password: restart-keycloak')
    }
}

Start-Tk { Invoke-Main }
