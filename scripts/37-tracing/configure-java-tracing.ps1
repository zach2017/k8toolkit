# =============================================================================
# configure-java-tracing.ps1 - Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : CHANGE (modifies resources)
# Help      : .\configure-java-tracing.ps1 --help   (or configure-java-tracing.bat /?)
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
  configure-java-tracing  (version 1.0.0, category 37-tracing)

PURPOSE
  Switch tracing on (or off) for a Java Deployment by letting the
  OpenTelemetry Operator inject the Java agent.

SIMPLE EXPLANATION
  The agent is a courier who rides along inside the application: it notes
  every incoming and outgoing call and copies the tracking number (trace ID)
  onto every parcel the application sends on.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-java-tracing.sh --deployment VALUE [OPTIONS]
  Windows       configure-java-tracing.bat --deployment VALUE [OPTIONS]
  PowerShell    .\configure-java-tracing.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment of the Java application

OPTIONAL ARGUMENTS
  --endpoint VALUE      Where the agent sends spans (default: the toolkit's
                        Jaeger, OTLP over HTTP)
  --ratio VALUE         Share of new traces to record, between 0 and 1 (1 =
                        all, 0.1 = ten percent) [default: 1]
  --instrumentation VALUE
                        Name of the Instrumentation object in the namespace
                        [default: toolkit-java]
  --agent-image VALUE   Java agent image, for clusters without access to
                        ghcr.io
  --disable             Switch tracing off for the Deployment
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./configure-java-tracing.sh --namespace demo --deployment java-api-server --dry-run
    ./configure-java-tracing.sh --namespace demo --deployment java-api-server
    ./configure-java-tracing.sh --namespace demo --deployment java-api-server --ratio 0.1
    ./configure-java-tracing.sh --namespace demo --deployment java-api-server --disable
  Windows
    configure-java-tracing.bat --namespace demo --deployment java-api-server --dry-run
    configure-java-tracing.bat --namespace demo --deployment java-api-server
    configure-java-tracing.bat --namespace demo --deployment java-api-server --ratio 0.1
    configure-java-tracing.bat --namespace demo --deployment java-api-server --disable

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment <deployment> -o name
  kubectl patch deployment <deployment> --type=merge --patch-file=<tmp>/inject.json (adds
  --dry-run=server with --dry-run)
  kubectl get customresourcedefinition instrumentations.opentelemetry.io -o name
  kubectl apply -f <generated manifest: Instrumentation>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: The Deployment's pods are replaced one after another (a
  rolling restart). With one replica there is a short interruption..
  Administrator permissions: not required.
  How it works: an Instrumentation object says where spans go and how many
  to record; the annotation instrumentation.opentelemetry.io/inject-java on
  the pod template asks the operator to add the agent when a pod starts. The
  application image is not changed.
  The agent propagates W3C Trace Context ('traceparent') and baggage
  headers, so sidecar spans and application spans join into one trace.
  Only traces are exported; the agent's metrics and logs exporters are
  switched off (Prometheus already collects the metrics).
  The agent adds start-up time and some memory (plan for about 100 MiB
  more). Raise the memory limit of small pods if they restart.
  Use --ratio below 1 for busy services; the decision is made once at the
  start of a trace and inherited by every service behind it.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  patch deployment
  get, list customresourcedefinition
  get, create, patch instrumentation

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-opentelemetry, get-opentelemetry-status, enable-istio-tracing,
  check-distributed-tracing, restart-java-application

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
Initialize-Tk @{ Name = 'configure-java-tracing'; Purpose = 'Switch tracing on (or off) for a Java Deployment by letting the OpenTelemetry Operator inject the Java agent.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'deployment' 'value' '' 'k8sname' 1 'Deployment of the Java application'
Add-TkArg 'endpoint' 'value' '' 'url' 0 'Where the agent sends spans (default: the toolkit''s Jaeger, OTLP over HTTP)'
Add-TkArg 'ratio' 'value' '1' 'str' 0 'Share of new traces to record, between 0 and 1 (1 = all, 0.1 = ten percent)'
Add-TkArg 'instrumentation' 'value' 'toolkit-java' 'k8sname' 0 'Name of the Instrumentation object in the namespace'
Add-TkArg 'agent-image' 'value' '' 'image' 0 'Java agent image, for clusters without access to ghcr.io'
Add-TkArg 'disable' 'flag' '' '' 0 'Switch tracing off for the Deployment'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_inject_patch = (@'
{"spec": {"template": {"metadata": {"annotations": {"instrumentation.opentelemetry.io/inject-java": %{inject|q}}}}}}
'@) -replace "`r", ''

$Tpl_instrumentation = (@'
apiVersion: opentelemetry.io/v1alpha1
kind: Instrumentation
metadata:
  name: %{instrumentation}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  exporter:
    endpoint: %{endpoint|q}
  propagators:
    - tracecontext
    - baggage
  sampler:
    type: parentbased_traceidratio
    argument: %{ratio|q}
  java:
    image: %{agent-image} #?agent-image
    env:
      - {name: OTEL_EXPORTER_OTLP_PROTOCOL, value: http/protobuf}
      - {name: OTEL_METRICS_EXPORTER, value: none}
      - {name: OTEL_LOGS_EXPORTER, value: none}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'deployment', "$($Opt['deployment'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS').")
    }
    if ($Opt['disable']) {
        $Opt['inject'] = 'false'
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/inject.json", $Tpl_inject_patch)
        Invoke-TkMutate @("Switch the Java agent OFF for deployment/$($Opt['deployment']) (its pods restart one by one)", 'patch', 'deployment', "$($Opt['deployment'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/inject.json")
    } else {
        if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'instrumentations.opentelemetry.io', '-o', 'name'))) {
            Invoke-TkFail @('6', 'The OpenTelemetry Operator is not installed (no Instrumentation CRD). Run install-opentelemetry first.')
        }
        if (-not (Test-TkOk @('fn', 'tk_ratio_ok', "$($Opt['ratio'])"))) {
            Invoke-TkFail @('2', "--ratio must be a number between 0 and 1, for example 1, 0.5 or 0.01 (got '$($Opt['ratio'])').")
        }
        if (-not $Opt['endpoint']) { $Opt['endpoint'] = "http://jaeger.$(Get-TkVal 'CFG.MONITORING_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):4318" }
        if ($Opt['agent-image']) {
            if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['agent-image'])"))) {
                Invoke-TkFail @('8', "The image '$($Opt['agent-image'])' has no fixed tag or digest. Pin it, never 'latest'.")
            }
        }
        Invoke-TkApply @($Tpl_instrumentation)
        $Opt['inject'] = "$($Opt['instrumentation'])"
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/inject.json", $Tpl_inject_patch)
        Invoke-TkMutate @("Switch the Java agent ON for deployment/$($Opt['deployment']) (its pods restart one by one)", 'patch', 'deployment', "$($Opt['deployment'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/inject.json")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @('New pods start with the agent. Check: get-opentelemetry-status, then send requests and run check-distributed-tracing.')
        }
    }
}

Start-Tk { Invoke-Main }
