# =============================================================================
# get-postgresql-service.ps1 - Show the PostgreSQL Service - address, port and the pod behind it.
#
# Category  : 28-postgresql (PostgreSQL (database for Keycloak))
# Operation : read-only
# Help      : .\get-postgresql-service.ps1 --help   (or get-postgresql-service.bat /?)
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
  get-postgresql-service  (version 1.0.0, category 28-postgresql)

PURPOSE
  Show the PostgreSQL Service - address, port and the pod behind it.

SIMPLE EXPLANATION
  PostgreSQL is like the store's permanent ledger: sales and stock records
  that must never be lost. This script reads the current PostgreSQL
  databases and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current PostgreSQL databases.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-postgresql-service.sh [OPTIONS]
  Windows       get-postgresql-service.bat [OPTIONS]
  PowerShell    .\get-postgresql-service.ps1 [OPTIONS]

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
    ./get-postgresql-service.sh --namespace demo
    ./get-postgresql-service.sh --namespace demo --output json
  Windows
    get-postgresql-service.bat --namespace demo
    get-postgresql-service.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get endpointslices.discovery.k8s.io --selector=kubernetes.io/service-name=postgresql -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The Service is ClusterIP: reachable only inside the cluster. Never expose
  a database with a LoadBalancer or NodePort Service.
  The port is named 'tcp-postgresql' so that Istio treats it as plain TCP
  when a caller has a sidecar.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list services
  get, list endpointslices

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
  get-postgresql-status, check-postgresql-connectivity,
  port-forward-postgresql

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
Initialize-Tk @{ Name = 'get-postgresql-service'; Purpose = 'Show the PostgreSQL Service - address, port and the pod behind it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('PostgreSQL Service')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Services (name, type, ports)', 'tpl', '{{range .items}}{{.metadata.name}} type={{.spec.type}} cluster-ip={{.spec.clusterIP}} ports={{range .spec.ports}}{{.name}}:{{.port}} {{end}}{{"\n"}}{{end}}', 'services', '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkShow @('Ready pod addresses', 'tpl', '{{range .items}}{{range .endpoints}}{{if .conditions.ready}}{{range .addresses}}{{.}} {{end}}{{end}}{{end}}{{end}}', 'endpointslices.discovery.k8s.io', '--selector=kubernetes.io/service-name=postgresql')
    Invoke-TkField @('Address for applications', "postgresql.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):5432")
    Invoke-TkField @('JDBC address for Keycloak', "jdbc:postgresql://postgresql.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):5432/$(Get-TkVal 'CFG.POSTGRES_DATABASE')")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
