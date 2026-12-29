# =============================================================================
# check-metrics-api.ps1 - Check the metrics APIs that autoscalers read - resource metrics (CPU, memory), custom metrics and external metrics.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : .\check-metrics-api.ps1 --help   (or check-metrics-api.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  check-metrics-api  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Check the metrics APIs that autoscalers read - resource metrics (CPU,
  memory), custom metrics and external metrics.

SIMPLE EXPLANATION
  An autoscaler is only as good as its gauges. Three gauges exist: resource
  metrics (how busy are the pods - Metrics Server), external metrics (how
  long is the queue - KEDA) and custom metrics (anything else - an adapter).
  This script checks which gauges are connected.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-metrics-api.sh [OPTIONS]
  Windows       check-metrics-api.bat [OPTIONS]
  PowerShell    .\check-metrics-api.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./check-metrics-api.sh --namespace demo
    ./check-metrics-api.sh --namespace demo --output json
  Windows
    check-metrics-api.bat --namespace demo
    check-metrics-api.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get apiservice v1beta1.metrics.k8s.io -o name
  kubectl get apiservice v1beta1.metrics.k8s.io -o go-template=<fields>
  kubectl top nodes
  kubectl top pods
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>
  kubectl get apiservice v1beta1.custom.metrics.k8s.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The custom metrics API is optional and usually absent; KEDA covers the
  same need through external metrics.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list apiservice
  get pods and nodes in metrics.k8s.io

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
  install-metrics-server, check-metrics-server, get-resource-metrics,
  get-keda-status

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'check-metrics-api'; Purpose = 'Check the metrics APIs that autoscalers read - resource metrics (CPU, memory), custom metrics and external metrics.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Metrics API check')
    Invoke-TkField @('Namespace for the pod test', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Resource metrics API (metrics.k8s.io) is registered', 'ok', '', '6', 'No resource metrics API: ''kubectl top'' and CPU or memory autoscaling cannot work.', 'install-metrics-server', 'k', 'get', 'apiservice', 'v1beta1.metrics.k8s.io', '-o', 'name')
    Invoke-TkCheck @('Resource metrics API is Available', 'eq', 'True', '15', 'Registered, but its backend does not answer.', 'get-pod-logs check-metrics-server', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.metrics.k8s.io')
    Invoke-TkCheck @('Node metrics can be read', 'ok', '', '15', 'No node metrics. Right after installation this takes about a minute.', 'install-metrics-server', 'k', 'top', 'nodes')
    Invoke-TkWcheck @('Pod metrics can be read in the namespace', 'ok', '', '15', 'No pod metrics in this namespace (no running pods, or they are younger than a minute).', 'get-pods', 'kn', 'top', 'pods')
    Invoke-TkWcheck @('External metrics API (external.metrics.k8s.io) is Available - served by KEDA', 'eq', 'True', '6', 'No external metrics API: ScaledObjects with queue, Prometheus or cron triggers cannot drive an HPA.', 'get-keda-status install-keda', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkShow @('Custom metrics API (custom.metrics.k8s.io)', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}Available={{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.custom.metrics.k8s.io')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
