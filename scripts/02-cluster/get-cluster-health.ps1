# =============================================================================
# get-cluster-health.ps1 - Check the health endpoints of the API server, the nodes and the core add-ons.
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : .\get-cluster-health.ps1 --help   (or get-cluster-health.bat /?)
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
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
  get-cluster-health  (version 1.0.0, category 02-cluster)

PURPOSE
  Check the health endpoints of the API server, the nodes and the core
  add-ons.

SIMPLE EXPLANATION
  A cluster is like the whole grocery store: many departments working
  together under one roof. This script reads the current cluster parts and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current cluster parts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-cluster-health.sh [OPTIONS]
  Windows       get-cluster-health.bat [OPTIONS]
  PowerShell    .\get-cluster-health.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-cluster-health.sh
    ./get-cluster-health.sh --output json
  Windows
    get-cluster-health.bat
    get-cluster-health.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl get --raw=/livez
  kubectl get nodes -o go-template=<fields>
  kubectl get apiservices -o go-template=<fields>
  kubectl get deployments --all-namespaces -o go-template=<fields>
  kubectl get pods --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get on the non-resource URL /livez
  get, list nodes
  get, list apiservices
  get, list deployments
  get, list pods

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
  get-cluster-status, get-control-plane-status, watch-cluster-health,
  diagnose-cluster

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
'@
Initialize-Tk @{ Name = 'get-cluster-health'; Purpose = 'Check the health endpoints of the API server, the nodes and the core add-ons.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_notready_nodes = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_apiservices_bad = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Available") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_deploy_unavailable = (@'
{{range .items}}{{if ne (or .status.availableReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.availableReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarting = (@'
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$p.metadata.namespace}}/{{$p.metadata.name}} ({{.name}}: {{.restartCount}} restarts){{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Cluster health')
    Invoke-TkCheck @('API server is ready (/readyz)', 'ok', '', '15', 'The API server reports that it is not ready.', 'check-api-server', 'k', 'get', '--raw=/readyz')
    Invoke-TkCheck @('API server is alive (/livez)', 'ok', '', '15', 'The API server liveness check failed.', 'check-api-server', 'k', 'get', '--raw=/livez')
    Invoke-TkEvidence @('API server checks that are not ok', 'fn', 'tk_readyz_failures')
    Invoke-TkCheck @('All nodes are Ready', 'empty', '', '15', 'At least one node is not Ready.', 'get-not-ready-nodes diagnose-node', 'ctpl', $Tpl_notready_nodes, 'nodes')
    Invoke-TkWcheck @('All aggregated APIs are available', 'empty', '', '15', 'An aggregated API (for example metrics.k8s.io) is registered but not answering. kubectl may be slow and some lists fail.', 'check-metrics-server get-cluster-api-resources', 'ctpl', $Tpl_apiservices_bad, 'apiservices')
    Invoke-TkWcheck @('CoreDNS deployment is available', 'nomatch', ' 0/', '15', 'Cluster DNS is down or not found by its usual label; pods cannot resolve service names.', 'check-core-dns diagnose-dns', 'fn', 'tk_ready_summary', 'kube-system', 'deployments', 'k8s-app=kube-dns')
    Invoke-TkWcheck @('No deployments are missing replicas', 'empty', '', '15', 'Some deployments have fewer available replicas than requested.', 'get-deployments diagnose-deployment', 'ctpl', $Tpl_deploy_unavailable, 'deployments', '--all-namespaces')
    Invoke-TkWcheck @('No containers restart frequently', 'empty', '', '15', 'Containers with more than 3 restarts are usually crashing or being killed.', 'get-pod-restarts get-crashloop-pods', 'ctpl', $Tpl_restarting, 'pods', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
