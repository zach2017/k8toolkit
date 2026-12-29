# =============================================================================
# get-opentelemetry-status.ps1 - Show the state of the OpenTelemetry Operator and list the Instrumentation objects and the workloads that use them.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : read-only
# Help      : .\get-opentelemetry-status.ps1 --help   (or get-opentelemetry-status.bat /?)
#
# Generated from registry/37-tracing.yaml by tools/generate.py.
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
  get-opentelemetry-status  (version 1.0.0, category 37-tracing)

PURPOSE
  Show the state of the OpenTelemetry Operator and list the Instrumentation
  objects and the workloads that use them.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  reads the current traces and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current traces.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-opentelemetry-status.sh [OPTIONS]
  Windows       get-opentelemetry-status.bat [OPTIONS]
  PowerShell    .\get-opentelemetry-status.ps1 [OPTIONS]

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
    ./get-opentelemetry-status.sh
    ./get-opentelemetry-status.sh --output json
  Windows
    get-opentelemetry-status.bat
    get-opentelemetry-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition instrumentations.opentelemetry.io -o name
  kubectl get deployments --selector=app.kubernetes.io/name=opentelemetry-operator -o
  go-template=<fields>
  kubectl get instrumentations.opentelemetry.io --all-namespaces -o go-template=<fields>
  kubectl get deployments --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list deployments
  get, list instrumentations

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
  install-opentelemetry, configure-java-tracing, check-distributed-tracing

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
  docs/29-Kiali-and-Tracing.md
  https://www.jaegertracing.io/docs/latest/
  https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/
  https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/
  https://www.w3.org/TR/trace-context/
============================================================
'@
Initialize-Tk @{ Name = 'get-opentelemetry-status'; Purpose = 'Show the state of the OpenTelemetry Operator and list the Instrumentation objects and the workloads that use them.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready = (@'
{{if not .items}}no Deployment found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('OpenTelemetry status')
    Invoke-TkField @('Namespace of the operator', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The Instrumentation CRD is installed', 'ok', '', '6', 'The OpenTelemetry Operator is not installed.', 'install-opentelemetry', 'k', 'get', 'customresourcedefinition', 'instrumentations.opentelemetry.io', '-o', 'name')
    Invoke-TkCheck @('The operator is installed and every replica is ready', 'empty', '', '15', 'The operator is missing or not ready: new pods start WITHOUT the agent.', 'install-opentelemetry get-pod-logs', 'tpl', $Tpl_not_ready, 'deployments', '--selector=app.kubernetes.io/name=opentelemetry-operator')
    Invoke-TkEvidence @('Instrumentation objects (namespace/name -> endpoint, sampler)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}} -> {{.spec.exporter.endpoint}}, {{.spec.sampler.type}} {{.spec.sampler.argument}}{{"\n"}}{{end}}', 'instrumentations.opentelemetry.io', '--all-namespaces')
    Invoke-TkEvidence @('Deployments that ask for the Java agent (namespace/name: annotation)', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{with .spec.template.metadata.annotations}}{{with index . "instrumentation.opentelemetry.io/inject-java"}}{{if ne . "false"}}{{$n}}: {{.}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'deployments', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
