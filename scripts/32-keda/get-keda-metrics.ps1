# =============================================================================
# get-keda-metrics.ps1 - Show what the autoscaler of one ScaledObject currently measures - metric, current value and target.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\get-keda-metrics.ps1 --help   (or get-keda-metrics.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  get-keda-metrics  (version 1.0.0, category 32-keda)

PURPOSE
  Show what the autoscaler of one ScaledObject currently measures - metric,
  current value and target.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  reads the current KEDA components and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current KEDA components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keda-metrics.sh --name VALUE [OPTIONS]
  Windows       get-keda-metrics.bat --name VALUE [OPTIONS]
  PowerShell    .\get-keda-metrics.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject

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
    ./get-keda-metrics.sh --namespace demo --name java-api-server
  Windows
    get-keda-metrics.bat --namespace demo --name java-api-server

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>
  kubectl get scaledobjects.keda.sh <name> -o go-template=<fields>
  kubectl get horizontalpodautoscalers --selector=scaledobject.keda.sh/name=<name> -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  While a workload is at ZERO replicas there is no HPA activity: KEDA itself
  watches the trigger and the HPA shows no current value.
  'unknown' current values mean the trigger cannot be read:
  check-keda-scaler.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list apiservice
  get, list scaledobjects
  get, list horizontalpodautoscalers

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  check-keda-scaler, get-hpa, check-keda-metrics, query-prometheus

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
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'get-keda-metrics'; Purpose = 'Show what the autoscaler of one ScaledObject currently measures - metric, current value and target.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledObject'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('KEDA metrics')
    Invoke-TkField @('ScaledObject', "$($Opt['name'])")
    Invoke-TkCheck @('The external metrics API is Available', 'eq', 'True', '15', 'external.metrics.k8s.io is not available.', 'get-keda-status', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkShow @('Metric names KEDA serves for it', 'tpl', '{{range .status.externalMetricNames}}{{.}} {{end}}{{range .status.resourceMetricNames}}{{.}} {{end}}', 'scaledobjects.keda.sh', "$($Opt['name'])")
    Invoke-TkShow @('HPA: replicas (current / desired / min / max)', 'tpl', '{{range .items}}{{.status.currentReplicas}} / {{.status.desiredReplicas}} / {{.spec.minReplicas}} / {{.spec.maxReplicas}}{{end}}', 'horizontalpodautoscalers', "--selector=scaledobject.keda.sh/name=$($Opt['name'])")
    Invoke-TkEvidence @('HPA: current value and target per metric', 'tpl', '{{range .items}}{{range .status.currentMetrics}}{{with .external}}{{.metric.name}}: current={{with .current.averageValue}}{{.}} (average){{end}}{{with .current.value}}{{.}}{{end}}{{end}}{{with .resource}}{{.name}}: current={{with .current.averageUtilization}}{{.}}%{{end}}{{end}}{{"\n"}}{{end}}{{range .spec.metrics}}{{with .external}}{{.metric.name}}: target={{with .target.averageValue}}{{.}} (average){{end}}{{with .target.value}}{{.}}{{end}}{{end}}{{with .resource}}{{.name}}: target={{with .target.averageUtilization}}{{.}}%{{end}}{{end}}{{"\n"}}{{end}}{{end}}', 'horizontalpodautoscalers', "--selector=scaledobject.keda.sh/name=$($Opt['name'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
