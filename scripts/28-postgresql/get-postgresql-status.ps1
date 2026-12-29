# =============================================================================
# get-postgresql-status.ps1 - Show a one-page status of PostgreSQL - workload, pod, storage, version and whether it accepts connections.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : .\get-postgresql-status.ps1 --help   (or get-postgresql-status.bat /?)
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
  get-postgresql-status  (version 1.0.0, category 28-postgresql)

PURPOSE
  Show a one-page status of PostgreSQL - workload, pod, storage, version and
  whether it accepts connections.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script reads the current PostgreSQL
  databases and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current PostgreSQL databases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-postgresql-status.sh [OPTIONS]
  Windows       get-postgresql-status.bat [OPTIONS]
  PowerShell    .\get-postgresql-status.ps1 [OPTIONS]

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
    ./get-postgresql-status.sh --namespace demo
    ./get-postgresql-status.sh --namespace demo --output json
  Windows
    get-postgresql-status.bat --namespace demo
    get-postgresql-status.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=postgresql -o name
  kubectl get statefulsets --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get persistentvolumeclaims --selector=app.kubernetes.io/name=postgresql -o
  go-template=<fields>
  kubectl get events -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Runs psql inside the database pod (kubectl exec) through the local socket.
  Needs the pods/exec permission in the database namespace.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list pods
  get, list persistentvolumeclaims
  get, list events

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
  get-postgresql-pods, check-postgresql-readiness, get-postgresql-storage,
  get-postgresql-errors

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
Initialize-Tk @{ Name = 'get-postgresql-status'; Purpose = 'Show a one-page status of PostgreSQL - workload, pod, storage, version and whether it accepts connections.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_pod_states = (@'
{{range .items}}{{.metadata.name}}: {{.status.phase}}{{range .status.containerStatuses}} [{{.name}} ready={{.ready}} restarts={{.restartCount}}{{if .state.waiting}} waiting={{.state.waiting.reason}}{{end}}{{if .state.terminated}} terminated={{.state.terminated.reason}}{{end}}]{{end}}{{"\n"}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('PostgreSQL status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The PostgreSQL StatefulSet exists', 'nonempty', '', '6', 'No StatefulSet with the label app.kubernetes.io/name=postgresql. With an external database that is expected.', 'install-postgresql', 'kn', 'get', 'statefulsets', '--selector=app.kubernetes.io/name=postgresql', '-o', 'name')
    Invoke-TkCheck @('Every replica is ready', 'empty', '', '15', 'The database pod is not ready.', 'get-postgresql-pods get-postgresql-logs', 'tpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkShow @('Image', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{if eq .name "postgresql"}}{{.image}}{{end}}{{end}}{{end}}', 'statefulsets', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkShow @('Pods', 'tpl', $Tpl_pod_states, 'pods', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkCheck @('The data volume claim is Bound', 'empty', '', '15', 'A PersistentVolumeClaim is not Bound: the pod cannot start without its disk.', 'get-postgresql-storage diagnose-pvc', 'tpl', '{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}', 'persistentvolumeclaims', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkCheck @('PostgreSQL answers a query', 'eq', '1', '15', 'The server does not answer SQL. It may still be starting, or recovering after a crash.', 'check-postgresql-readiness get-postgresql-logs', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT 1')
    Invoke-TkShow @('Server version', 'fn', 'tk_pg', "$(Get-TkVal 'NS')", 'postgres', 'SELECT version()')
    Invoke-TkWcheck @('No warning events', 'empty', '', '20', 'There are warning events in the namespace.', 'get-namespace-events', 'tpl', $Tpl_warn_events, 'events')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
