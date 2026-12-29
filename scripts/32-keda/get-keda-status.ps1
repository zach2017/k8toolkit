# =============================================================================
# get-keda-status.ps1 - Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : read-only
# Help      : .\get-keda-status.ps1 --help   (or get-keda-status.bat /?)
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
  get-keda-status  (version 1.0.0, category 32-keda)

PURPOSE
  Show a one-page health summary of KEDA - its three components, the
  external metrics API and the scaling rules.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  reads the current KEDA components and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current KEDA components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keda-status.sh [OPTIONS]
  Windows       get-keda-status.bat [OPTIONS]
  PowerShell    .\get-keda-status.ps1 [OPTIONS]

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
    ./get-keda-status.sh
    ./get-keda-status.sh --output json
  Windows
    get-keda-status.bat
    get-keda-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app=keda-operator -o go-template=<fields>
  kubectl get deployments --all-namespaces --selector=app=keda-operator-metrics-apiserver -o
  go-template=<fields>
  kubectl get deployments --all-namespaces --selector=app=keda-admission-webhooks -o
  go-template=<fields>
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>
  kubectl get scaledobjects.keda.sh --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list apiservice
  get, list scaledobjects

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
  detect-keda-installation, get-keda-errors, get-scaled-objects,
  check-keda-scaler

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
Initialize-Tk @{ Name = 'get-keda-status'; Purpose = 'Show a one-page health summary of KEDA - its three components, the external metrics API and the scaling rules.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('KEDA status')
    Invoke-TkShow @('Installation', 'fn', 'tk_component_state', 'keda')
    Invoke-TkCheck @('The operator is ready', 'empty', '', '15', 'The KEDA operator is not ready: nothing is scaled.', 'get-keda-operator-status get-keda-logs', 'ctpl', '{{if not .items}}no keda-operator Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator')
    Invoke-TkCheck @('The metrics API server is ready', 'empty', '', '15', 'KEDA''s metrics server is not ready: HPAs created by KEDA cannot read their metrics.', 'get-keda-metrics-server', 'ctpl', '{{if not .items}}no keda-operator-metrics-apiserver Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator-metrics-apiserver')
    Invoke-TkWcheck @('The admission webhooks are ready', 'empty', '', '15', 'The webhooks are not ready: mistakes in ScaledObjects are no longer refused at creation.', 'get-keda-webhook-status', 'ctpl', '{{range .items}}{{if ne .status.readyReplicas .spec.replicas}}{{.metadata.namespace}}/{{.metadata.name}} {{.status.readyReplicas}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-admission-webhooks')
    Invoke-TkCheck @('The external metrics API is Available', 'eq', 'True', '15', 'The API external.metrics.k8s.io is not available: every KEDA-made HPA shows ''unknown'' metrics.', 'get-keda-metrics-server check-metrics-api', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkStat @('ScaledObjects', 'scaledObjects', 'count', 'k', 'get', 'scaledobjects.keda.sh', '--all-namespaces', '-o', 'name')
    Invoke-TkWcheck @('Every ScaledObject is Ready', 'empty', '', '20', 'These ScaledObjects are not Ready (a trigger cannot be read, or the target is missing).', 'check-keda-scaler get-scaled-objects', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
