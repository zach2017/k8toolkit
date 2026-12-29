# =============================================================================
# get-postgresql-storage.ps1 - Show the storage of PostgreSQL - volume claims, their size and state, and how large each database is.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : .\get-postgresql-storage.ps1 --help   (or get-postgresql-storage.bat /?)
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
  get-postgresql-storage  (version 1.0.0, category 28-postgresql)

PURPOSE
  Show the storage of PostgreSQL - volume claims, their size and state, and
  how large each database is.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script reads the current PostgreSQL
  databases and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current PostgreSQL databases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-postgresql-storage.sh [OPTIONS]
  Windows       get-postgresql-storage.bat [OPTIONS]
  PowerShell    .\get-postgresql-storage.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./get-postgresql-storage.sh --namespace demo
    ./get-postgresql-storage.sh --namespace demo --output json
  Windows
    get-postgresql-storage.bat --namespace demo
    get-postgresql-storage.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get persistentvolumeclaims --selector=app.kubernetes.io/name=postgresql -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The data lives on a PersistentVolume. Removing the Helm release keeps the
  PersistentVolumeClaim; the data is only deleted when you delete the claim
  on purpose.
  A full volume stops the database ('No space left on device'). Growing a
  claim needs a StorageClass with allowVolumeExpansion (expand-pvc).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list persistentvolumeclaims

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
  get-persistent-volume-claims, get-storage-classes, backup-postgresql,
  get-postgresql-status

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
Initialize-Tk @{ Name = 'get-postgresql-storage'; Purpose = 'Show the storage of PostgreSQL - volume claims, their size and state, and how large each database is.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('PostgreSQL storage')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Volume claims (name, state, size, class, volume)', 'tpl', '{{range .items}}{{.metadata.name}} {{.status.phase}} {{.status.capacity.storage}} class={{.spec.storageClassName}} volume={{.spec.volumeName}}{{"\n"}}{{end}}', 'persistentvolumeclaims', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkCheck @('Every volume claim is Bound', 'empty', '', '15', 'A claim is not Bound.', 'diagnose-pvc get-storage-classes', 'tpl', '{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}', 'persistentvolumeclaims', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkEvidence @('Databases (name, owner, size)', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT d.datname, pg_catalog.pg_get_userbyid(d.datdba), pg_catalog.pg_size_pretty(pg_catalog.pg_database_size(d.datname)) FROM pg_catalog.pg_database d WHERE NOT d.datistemplate ORDER BY 1')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
