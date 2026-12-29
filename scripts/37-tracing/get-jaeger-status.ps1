# =============================================================================
# get-jaeger-status.ps1 - Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : read-only
# Help      : .\get-jaeger-status.ps1 --help   (or get-jaeger-status.bat /?)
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
  get-jaeger-status  (version 1.0.0, category 37-tracing)

PURPOSE
  Show the state of Jaeger - pods, Service ports and whether the mesh is
  configured to send traces to it.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  reads the current traces and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current traces.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-jaeger-status.sh [OPTIONS]
  Windows       get-jaeger-status.bat [OPTIONS]
  PowerShell    .\get-jaeger-status.ps1 [OPTIONS]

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
    ./get-jaeger-status.sh
    ./get-jaeger-status.sh --output json
  Windows
    get-jaeger-status.bat
    get-jaeger-status.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get services --selector=app.kubernetes.io/name=jaeger -o name
  kubectl get deployments --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>
  kubectl get services --selector=app.kubernetes.io/name=jaeger -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The demonstration Jaeger stores traces in memory: they are gone when its
  pod restarts, and old traces are dropped when memory fills up.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list services
  get on the non-resource URL /version
  get, list deployments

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
  install-jaeger, check-distributed-tracing, get-jaeger-logs,
  port-forward-jaeger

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
Initialize-Tk @{ Name = 'get-jaeger-status'; Purpose = 'Show the state of Jaeger - pods, Service ports and whether the mesh is configured to send traces to it.'; Deps = 'kubectl' } $TkHelp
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
    $Opt['svc'] = Get-TkValueTry @('kn', 'get', 'services', '--selector=app.kubernetes.io/name=jaeger', '-o', 'name')
    Invoke-TkReport @('Jaeger status')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Jaeger is installed and every replica is ready', 'empty', '', '15', 'Jaeger is missing or not ready.', 'install-jaeger get-jaeger-logs describe-pod', 'tpl', $Tpl_not_ready, 'deployments', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkShow @('Image', 'tpl', '{{range .items}}{{range .spec.template.spec.containers}}{{.image}} {{end}}{{end}}', 'deployments', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkShow @('Services (name type ports)', 'tpl', '{{range .items}}{{.metadata.name}} {{.spec.type}} {{range .spec.ports}}{{.port}} {{end}}{{"\n"}}{{end}}', 'services', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkCheck @('A Jaeger Service offers port 4317 (OTLP over gRPC, used by the sidecars)', 'match', '^4317$', '8', 'No Jaeger Service exposes port 4317, so the Istio sidecars cannot deliver spans. Add the port with the chart value ''jaeger.service.extraPorts'' in config/values/jaeger.yaml and run install-jaeger again.', 'install-jaeger', 'tpl', $Tpl_svc_ports, 'services', '--selector=app.kubernetes.io/name=jaeger')
    Invoke-TkWcheck @('A Jaeger Service offers port 4318 (OTLP over HTTP, used by the Java agent)', 'match', '^4318$', '20', 'No Jaeger Service exposes port 4318. Point configure-java-tracing at a port that exists (--endpoint), or add the port in config/values/jaeger.yaml.', 'configure-java-tracing', 'tpl', $Tpl_svc_ports, 'services', '--selector=app.kubernetes.io/name=jaeger')
    if ($Opt['svc']) {
        Invoke-TkCheck @('Jaeger is not exposed outside the cluster by its Service', 'empty', '', '8', 'A Jaeger Service is of type NodePort or LoadBalancer. Its user interface has no sign-in.', 'get-service-status', 'tpl', '{{range .items}}{{if ne .spec.type "ClusterIP"}}{{.metadata.name}} ({{.spec.type}}){{"\n"}}{{end}}{{end}}', 'services', '--selector=app.kubernetes.io/name=jaeger')
    } else {
        Invoke-TkSkip @('Jaeger is not exposed outside the cluster by its Service', 'No Jaeger Service was found (label app.kubernetes.io/name=jaeger), so there is nothing to judge.')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
