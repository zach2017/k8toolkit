# =============================================================================
# enable-istio-tracing.ps1 - Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : CHANGE (modifies resources)
# Help      : .\enable-istio-tracing.ps1 --help   (or enable-istio-tracing.bat /?)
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
  enable-istio-tracing  (version 1.0.0, category 37-tracing)

PURPOSE
  Tell the Istio sidecars (of one namespace, or the whole mesh) to record
  traces and send them to the tracing backend.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  switches a feature on for the traces.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-istio-tracing.sh [OPTIONS]
  Windows       enable-istio-tracing.bat [OPTIONS]
  PowerShell    .\enable-istio-tracing.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --sampling VALUE      Share of requests to record, in percent (0-100)
                        [default: 10]
  --provider VALUE      Name of the tracing provider in Istio's mesh
                        configuration [default: otel-tracing]
  --mesh-wide           Apply to the whole mesh instead of one namespace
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
    ./enable-istio-tracing.sh --namespace demo --dry-run
    ./enable-istio-tracing.sh --namespace demo --sampling 100
    ./enable-istio-tracing.sh --mesh-wide --sampling 1
  Windows
    enable-istio-tracing.bat --namespace demo --dry-run
    enable-istio-tracing.bat --namespace demo --sampling 100
    enable-istio-tracing.bat --mesh-wide --sampling 1

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get configmap istio --namespace=<istio_namespace> -o go-template=<fields>
  kubectl apply -f <generated manifest: Telemetry>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  This creates an Istio Telemetry object: 'tracing' in the chosen namespace,
  or 'mesh-default' in the Istio root namespace with --mesh-wide.
  Sampling 100 records every request: fine for a demonstration, expensive in
  production. Start with 1 on busy systems.
  Sidecars alone give you one short trace per hop. Only the application can
  connect them, by passing the 'traceparent' header on with its outgoing
  calls: configure-java-tracing does that for the Java applications.
  On AKS with the Istio add-on the mesh configuration lives in the ConfigMap
  istio-shared-configmap-REVISION; define the provider there as Microsoft
  documents.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch telemetry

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  disable-istio-tracing, configure-java-tracing, check-distributed-tracing,
  install-jaeger, upgrade-istiod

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
Initialize-Tk @{ Name = 'enable-istio-tracing'; Purpose = 'Tell the Istio sidecars (of one namespace, or the whole mesh) to record traces and send them to the tracing backend.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'sampling' 'value' '10' 'int' 0 'Share of requests to record, in percent (0-100)'
Add-TkArg 'provider' 'value' 'otel-tracing' 'str' 0 'Name of the tracing provider in Istio''s mesh configuration'
Add-TkArg 'mesh-wide' 'flag' '' '' 0 'Apply to the whole mesh instead of one namespace'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_telemetry = (@'
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata:
  name: %{tname}
  namespace: %{tns}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  tracing:
    - providers:
        - name: %{provider}
      randomSamplingPercentage: %{sampling|int}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLimit @("$($Opt['sampling'])", '--sampling', '100', '0')
    $Opt['hit'] = Get-TkValueTry @('grep', "name: *$($Opt['provider'])( |`$)", 'ctpl', '{{.data.mesh}}', 'configmap', 'istio', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    if (-not $Opt['hit']) {
        Invoke-TkFail @('6', "Istio's mesh configuration has no tracing provider named '$($Opt['provider'])' (ConfigMap istio in namespace $(Get-TkVal 'CFG.ISTIO_NAMESPACE')). The toolkit defines it in config/values/istiod.yaml: run upgrade-istiod, then try again.")
    }
    $Opt['tns'] = "$(Get-TkVal 'NS')"
    $Opt['tname'] = 'tracing'
    if ($Opt['mesh-wide']) {
        $Opt['tns'] = "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')"
        $Opt['tname'] = 'mesh-default'
    }
    Invoke-TkCapply @($Tpl_telemetry)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Sidecars pick the setting up within seconds; no restart is needed. Send a few requests, then look: check-distributed-tracing, port-forward-jaeger.')
    }
}

Start-Tk { Invoke-Main }
