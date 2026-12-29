# =============================================================================
# check-distributed-tracing.ps1 - Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : read-only
# Help      : .\check-distributed-tracing.ps1 --help   (or check-distributed-tracing.bat /?)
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
  check-distributed-tracing  (version 1.0.0, category 37-tracing)

PURPOSE
  Check the whole tracing chain - backend, mesh configuration, application
  agents - and show which services have delivered traces.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  inspects the traces and tells you PASS or FAIL for each thing it looked
  at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-distributed-tracing.sh [OPTIONS]
  Windows       check-distributed-tracing.bat [OPTIONS]
  PowerShell    .\check-distributed-tracing.ps1 [OPTIONS]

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
    ./check-distributed-tracing.sh
    ./check-distributed-tracing.sh --output markdown
  Windows
    check-distributed-tracing.bat
    check-distributed-tracing.bat --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>
  kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>
  kubectl get services --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>
  kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>
  kubectl get telemetries.telemetry.istio.io --all-namespaces -o go-template=<fields>
  kubectl get customresourcedefinition instrumentations.opentelemetry.io -o name
  kubectl get deployments --all-namespaces -o go-template=<fields>
  kubectl get --raw=/api/v1/namespaces/<ns>/pods/<pod>:16686/proxy/api/services

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Read the last line like this:
  {"data":["java-api-server","istio-ingressgateway.istio-ingress", ...]}
  lists every service Jaeger has spans from. An empty list ("data":null or
  []) after you sent requests means spans do not arrive - check the steps
  above it.
  To follow ONE request: send it with a known ID, for example curl -H
  'traceparent: 00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01'
  URL, then search that trace ID (the 32 characters after '00-') in the
  Jaeger user interface. The last two digits '01' ask for the trace to be
  recorded regardless of sampling.
  The Jaeger API is read through the API server's pod proxy; needs the
  permission 'get pods/proxy' in the monitoring namespace.
  The demonstration Jaeger stores traces in memory: they are gone when its
  pod restarts, and old traces are dropped when memory fills up.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list services
  get, list telemetries
  get, list customresourcedefinition
  get, list --raw=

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
  get-jaeger-status, enable-istio-tracing, configure-java-tracing,
  get-opentelemetry-status, port-forward-jaeger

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
Initialize-Tk @{ Name = 'check-distributed-tracing'; Purpose = 'Check the whole tracing chain - backend, mesh configuration, application agents - and show which services have delivered traces.'; Deps = 'kubectl' } $TkHelp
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

$Tpl_svc_ports = (@'
{{range .items}}{{range .spec.ports}}{{.port}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['pod'] = Get-TkValueTry @('first', '1', 'tpl', '{{range .items}}{{if eq .status.phase "Running"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}', 'pods', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkReport @('Distributed tracing check')
    Invoke-TkField @('Namespace of the tracing backend', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Jaeger is installed and ready', 'empty', '', '15', 'Jaeger is missing or not ready: nobody receives the spans.', 'install-jaeger get-jaeger-status', 'tpl', $Tpl_not_ready, 'deployments', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkCheck @('A Jaeger Service offers the OTLP port 4317', 'match', '^4317$', '8', 'The sidecars send spans to port 4317 of the Jaeger Service, which does not offer it.', 'get-jaeger-status', 'tpl', $Tpl_svc_ports, 'services', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkCheck @('Istio knows a tracing provider (mesh configuration)', 'nonempty', '', '6', 'Istio''s mesh configuration defines no OpenTelemetry tracing provider. See config/values/istiod.yaml and run upgrade-istiod.', 'upgrade-istiod enable-istio-tracing', 'grep', 'opentelemetry:', 'ctpl', '{{.data.mesh}}', 'configmap', 'istio', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    Invoke-TkCheck @('At least one Telemetry object switches tracing on', 'nonempty', '', '6', 'No Istio Telemetry object enables tracing: the sidecars record nothing.', 'enable-istio-tracing', 'ctpl', '{{range .items}}{{if .spec.tracing}}{{.metadata.namespace}}/{{.metadata.name}} sampling={{range .spec.tracing}}{{.randomSamplingPercentage}}%{{end}}{{"\n"}}{{end}}{{end}}', 'telemetries.telemetry.istio.io', '--all-namespaces')
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'instrumentations.opentelemetry.io', '-o', 'name'))) {
        Invoke-TkWcheck @('At least one Deployment asks for the Java agent', 'nonempty', '', '20', 'No Deployment carries the injection annotation. Sidecar spans exist, but each hop is its own short trace: the applications do not pass the trace headers on.', 'configure-java-tracing', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{with .spec.template.metadata.annotations}}{{with index . "instrumentation.opentelemetry.io/inject-java"}}{{if ne . "false"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}', 'deployments', '--all-namespaces')
    } else {
        Invoke-TkSkip @('At least one Deployment asks for the Java agent', 'The OpenTelemetry Operator is not installed (install-opentelemetry). Sidecar spans still work; they are not joined across services.')
    }
    if ($Opt['pod']) {
        Invoke-TkEvidence @('Services that have delivered traces to Jaeger (answer of its API)', 'k', 'get', "--raw=/api/v1/namespaces/$(Get-TkVal 'NS')/pods/$($Opt['pod']):16686/proxy/api/services")
    } else {
        Invoke-TkSkip @('Services that have delivered traces to Jaeger', 'No running Jaeger pod to ask.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
