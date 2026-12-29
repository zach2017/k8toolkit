# =============================================================================
# list-grafana-dashboards.ps1 - List the dashboards that are provided to Grafana through ConfigMaps, with their folder.
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : read-only
# Help      : .\list-grafana-dashboards.ps1 --help   (or list-grafana-dashboards.bat /?)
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
  list-grafana-dashboards  (version 1.0.0, category 35-grafana)

PURPOSE
  List the dashboards that are provided to Grafana through ConfigMaps, with
  their folder.

SIMPLE EXPLANATION
  Grafana is like the manager's dashboard on the office wall: charts drawn
  from the activity records. This script lists the Grafana dashboards that
  exist right now.

WHEN TO USE
  - You want an overview of the Grafana dashboards.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-grafana-dashboards.sh [OPTIONS]
  Windows       list-grafana-dashboards.bat [OPTIONS]
  PowerShell    .\list-grafana-dashboards.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --watch               Refresh until stopped with Ctrl+C or --timeout
  --interval VALUE      Seconds between refreshes [default: 5]
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./list-grafana-dashboards.sh
    ./list-grafana-dashboards.sh --output json
  Windows
    list-grafana-dashboards.bat
    list-grafana-dashboards.bat --output json

EXPECTED OUTPUT
  A table with one row per item. Columns: NAMESPACE, NAME, FOLDER, FILES,
  CREATED.
  With --output json, yaml, csv, markdown or html the same rows are printed
  in that format.

WHAT IT RUNS
  kubectl get configmaps --all-namespaces --selector=grafana_dashboard -o go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The monitoring stack brings about 25 dashboards of its own (Kubernetes
  resources, nodes, pods). The toolkit adds: Kubernetes overview, Java
  applications, Istio mesh, KEDA scaling and Keycloak.
  Dashboards created by hand in the Grafana user interface are not listed
  here.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list configmaps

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
  import-grafana-dashboard, install-monitoring-config, get-grafana-status,
  port-forward-grafana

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
Initialize-Tk @{ Name = 'list-grafana-dashboards'; Purpose = 'List the dashboards that are provided to Grafana through ConfigMaps, with their folder.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'watch' 'flag' '' '' 0 'Refresh until stopped with Ctrl+C or --timeout'
Add-TkArg 'interval' 'value' '5' 'posint' 0 'Seconds between refreshes'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{with .metadata.annotations}}{{with index . "grafana_folder"}}{{.}}{{end}}{{end}}{{"\t"}}{{range $k, $v := .data}}{{$k}} {{end}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkClist @('NAMESPACE,NAME,FOLDER,FILES,CREATED', $Tpl_rows, 'configmaps', '--all-namespaces', '--selector=grafana_dashboard')
}

Start-Tk { Invoke-Main }
