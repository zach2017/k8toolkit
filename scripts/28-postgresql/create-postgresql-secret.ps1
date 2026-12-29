# =============================================================================
# create-postgresql-secret.ps1 - Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : CHANGE (modifies resources)
# Help      : .\create-postgresql-secret.ps1 --help   (or create-postgresql-secret.bat /?)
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
  create-postgresql-secret  (version 1.0.0, category 28-postgresql)

PURPOSE
  Generate the database passwords and store them as Kubernetes Secrets - for
  PostgreSQL and (the same application password) for Keycloak.

SIMPLE EXPLANATION
  The database and Keycloak must share one secret: the password of the
  database user. This script rolls it once and puts a copy into each one's
  safe, plus a separate master password for the database administrator.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-postgresql-secret.sh [OPTIONS]
  Windows       create-postgresql-secret.bat [OPTIONS]
  PowerShell    .\create-postgresql-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --username VALUE      Application database user [default: keycloak]
  --database VALUE      Application database [default: keycloak]
  --keycloak-namespace VALUE
                        Namespace where Keycloak reads its copy (Secret
                        keycloak-db) [default: profile KEYCLOAK_NAMESPACE]
  --generate VALUE      Length of each generated password [default: 32]
  --force               Replace the passwords of existing Secrets
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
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
    ./create-postgresql-secret.sh --dry-run
    ./create-postgresql-secret.sh
    ./create-postgresql-secret.sh --username keycloak --database keycloak
  Windows
    create-postgresql-secret.bat --dry-run
    create-postgresql-secret.bat
    create-postgresql-secret.bat --username keycloak --database keycloak

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <keycloak-namespace> -o name
  kubectl get secret postgresql-auth -o name
  kubectl create secret generic postgresql-auth --from-literal=username=<username>
  --from-literal=database=<database> --dry-run=client -o yaml | kubectl apply -f -
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/superuser.json (adds
  --dry-run=server with --dry-run)
  kubectl patch secret postgresql-auth --type=merge --patch-file=<tmp>/app.json (adds
  --dry-run=server with --dry-run)
  kubectl create secret generic keycloak-db --namespace=<keycloak-namespace>
  --from-literal=username=<username> --dry-run=client -o yaml | kubectl apply -f -
  kubectl patch secret keycloak-db --namespace=<keycloak-namespace> --type=merge
  --patch-file=<tmp>/app.json (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Two different random passwords are generated: one for the PostgreSQL
  superuser 'postgres', one for the application user. Nobody sees either.
  PostgreSQL reads the Secret only when it initialises an EMPTY data folder.
  Changing the Secret later does not change a password in the database: use
  rotate-postgresql-password.
  External database: skip install-postgresql; create only keycloak-db
  yourself with the user name and password your database administrator gives
  you (create-secret-from-file).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, list secret
  get, create, patch secret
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
  install-postgresql, rotate-postgresql-password,
  create-keycloak-admin-secret, install-keycloak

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
Initialize-Tk @{ Name = 'create-postgresql-secret'; Purpose = 'Generate the database passwords and store them as Kubernetes Secrets - for PostgreSQL and (the same application password) for Keycloak.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'username' 'value' 'keycloak' 'name' 0 'Application database user'
Add-TkArg 'database' 'value' 'keycloak' 'name' 0 'Application database'
Add-TkArg 'keycloak-namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace where Keycloak reads its copy (Secret keycloak-db)'
Add-TkArg 'generate' 'value' '32' 'posint' 0 'Length of each generated password'
Add-TkArg 'force' 'flag' '' '' 0 'Replace the passwords of existing Secrets'
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['value-file'] = ''
    $Opt['keep-newline'] = ''
    if (-not (Test-TkOk @('k', 'get', 'namespace', "$($Opt['keycloak-namespace'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Namespace $($Opt['keycloak-namespace']) does not exist. Create it first (create-namespace --name $($Opt['keycloak-namespace'])): Keycloak's copy of the password goes there.")
    }
    $Opt['exists'] = ''
    if ((Test-TkOk @('kn', 'get', 'secret', 'postgresql-auth', '-o', 'name'))) {
        $Opt['exists'] = 'true'
    }
    if (($Opt['exists']) -and (-not $Opt['force'])) {
        Invoke-TkNote @("Secret postgresql-auth already exists in namespace $(Get-TkVal 'NS'); its passwords are kept.")
        Invoke-TkNote @('If Keycloak''s copy (keycloak-db) is missing or differs, run rotate-postgresql-password: it writes one new password to both places and to the database.')
    } else {
        if (($Opt['dry-run']) -and (-not $Opt['exists'])) {
            Invoke-TkNote @("PREVIEW: would create secret/postgresql-auth in $(Get-TkVal 'NS') (keys postgres-password, username, password, database) and secret/keycloak-db in $($Opt['keycloak-namespace']) (keys username, password) with generated passwords.")
        } else {
            Invoke-TkEnsure @('Create or update secret/postgresql-auth (names only; passwords follow)', 'secret', 'generic', 'postgresql-auth', "--from-literal=username=$($Opt['username'])", "--from-literal=database=$($Opt['database'])")
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/superuser.json", 'postgres-password')
            Invoke-TkMutate @('Store the superuser password in secret/postgresql-auth (value hidden)', 'patch', 'secret', 'postgresql-auth', '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/superuser.json")
            Invoke-TkWriteTo @("$(Get-TkVal 'TMP')/app-password.txt", 'fn', 'tk_random_string', "$($Opt['generate'])")
            $Opt['value-file'] = "$(Get-TkVal 'TMP')/app-password.txt"
            $Opt['generate'] = ''
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/app.json", 'password')
            Invoke-TkMutate @('Store the application password in secret/postgresql-auth (value hidden)', 'patch', 'secret', 'postgresql-auth', '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/app.json")
            Invoke-TkCensure @("Create or update secret/keycloak-db in namespace $($Opt['keycloak-namespace']) (user name only; the password follows)", 'secret', 'generic', 'keycloak-db', "--namespace=$($Opt['keycloak-namespace'])", "--from-literal=username=$($Opt['username'])")
            Invoke-TkCmutate @('Store the SAME application password in secret/keycloak-db (value hidden)', 'patch', 'secret', 'keycloak-db', "--namespace=$($Opt['keycloak-namespace'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/app.json")
        }
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: install-postgresql, then create-keycloak-admin-secret and install-keycloak.')
    }
}

Start-Tk { Invoke-Main }
