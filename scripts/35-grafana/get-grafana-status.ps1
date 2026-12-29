# =============================================================================
# get-grafana-status.ps1 - Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards.
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : read-only
# Help      : .\get-grafana-status.ps1 --help   (or get-grafana-status.bat /?)
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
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
  get-grafana-status  (version 1.0.0, category 35-grafana)

PURPOSE
  Show the state of Grafana - pods, Service, administrator secret, data
  sources and dashboards.

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script reads the current Grafana
  dashboards and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Grafana dashboards.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-grafana-status.sh [OPTIONS]
  Windows       get-grafana-status.bat [OPTIONS]
  PowerShell    .\get-grafana-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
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
    ./get-grafana-status.sh
    ./get-grafana-status.sh --output json
  Windows
    get-grafana-status.bat
    get-grafana-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services --selector=app.kubernetes.io/name=grafana -o name
  kubectl get deployments --selector=app.kubernetes.io/name=grafana -o go-template=<fields>
  kubectl get services --selector=app.kubernetes.io/name=grafana -o go-template=<fields>
  kubectl get secret grafana-admin -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The administrator password is never read or shown by this script; only the
  existence of the Secret is checked.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list services
  get on the non-resource URL /version
  get, list deployments
  get, list secret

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
  list-grafana-dashboards, get-grafana-datasources, get-grafana-logs,
  port-forward-grafana, create-grafana-admin-secret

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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
'@
Initialize-Tk @{ Name = 'get-grafana-status'; Purpose = 'Show the state of Grafana - pods, Service, administrator secret, data sources and dashboards.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready = (@'
{{if not .items}}no Grafana Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['svc'] = Get-TkValueTry @('kn', 'get', 'services', '--selector=app.kubernetes.io/name=grafana', '-o', 'name')
    Invoke-TkReport @('Grafana status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Grafana is installed and every replica is ready', 'empty', '', '15', 'Grafana is missing or not ready.', 'install-prometheus get-grafana-logs describe-pod', 'tpl', $Tpl_not_ready, 'deployments', '--selector=app.kubernetes.io/name=grafana')
    Invoke-TkShow @('Image', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}', 'deployments', '--selector=app.kubernetes.io/name=grafana')
    Invoke-TkShow @('Service (name type ports)', 'tpl', '{{range .items}}{{.metadata.name}} {{.spec.type}} {{range .spec.ports}}{{.port}} {{end}}{{end}}', 'services', '--selector=app.kubernetes.io/name=grafana')
    if ($Opt['svc']) {
        Invoke-TkCheck @('Grafana is not exposed outside the cluster by its Service', 'empty', '', '8', 'The Grafana Service is of type NodePort or LoadBalancer: its sign-in page is reachable from outside the cluster.', 'get-service-status', 'tpl', '{{range .items}}{{if ne .spec.type "ClusterIP"}}{{.metadata.name}} ({{.spec.type}}){{"\n"}}{{end}}{{end}}', 'services', '--selector=app.kubernetes.io/name=grafana')
    } else {
        Invoke-TkSkip @('Grafana is not exposed outside the cluster by its Service', 'No Grafana Service was found (label app.kubernetes.io/name=grafana), so there is nothing to judge.')
    }
    Invoke-TkCheck @('The administrator Secret exists', 'ok', '', '6', 'Secret grafana-admin is missing.', 'create-grafana-admin-secret', 'kn', 'get', 'secret', 'grafana-admin', '-o', 'name')
    Invoke-TkStat @('Dashboard ConfigMaps (all namespaces)', 'dashboards', 'count', 'k', 'get', 'configmaps', '--all-namespaces', '--selector=grafana_dashboard', '-o', 'name')
    Invoke-TkStat @('Data source ConfigMaps (all namespaces)', 'datasources', 'count', 'k', 'get', 'configmaps', '--all-namespaces', '--selector=grafana_datasource', '-o', 'name')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
