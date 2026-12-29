# =============================================================================
# disable-istio-tracing.ps1 - Stop the Istio sidecars (of one namespace, or the whole mesh) from recording traces - removes the Telemetry object that enable-istio-tracing made.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : CHANGE (modifies resources)
# Help      : .\disable-istio-tracing.ps1 --help   (or disable-istio-tracing.bat /?)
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
  disable-istio-tracing  (version 1.0.0, category 37-tracing)

PURPOSE
  Stop the Istio sidecars (of one namespace, or the whole mesh) from
  recording traces - removes the Telemetry object that enable-istio-tracing
  made.

SIMPLE EXPLANATION
  Tracing is like following one customer's receipt through the store:
  entrance, bakery, till - with the time spent at each stop. This script
  switches a feature off for the traces.

WHEN TO USE
  - The feature causes trouble or is no longer wanted.

USAGE
  Linux/macOS   ./disable-istio-tracing.sh [OPTIONS]
  Windows       disable-istio-tracing.bat [OPTIONS]
  PowerShell    .\disable-istio-tracing.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --mesh-wide           Remove the mesh-wide setting instead of one
                        namespace's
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
    ./disable-istio-tracing.sh --namespace demo --dry-run
    ./disable-istio-tracing.sh --namespace demo
    ./disable-istio-tracing.sh --mesh-wide
  Windows
    disable-istio-tracing.bat --namespace demo --dry-run
    disable-istio-tracing.bat --namespace demo
    disable-istio-tracing.bat --mesh-wide

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get telemetries.telemetry.istio.io <tname> --namespace=<tns> -o go-template=<fields>
  kubectl get telemetries.telemetry.istio.io <tname> --namespace=<tns> -o name
  kubectl delete telemetries.telemetry.istio.io <tname> --namespace=<tns> (adds --dry-run=server
  with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list telemetries
  delete telemetries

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
  enable-istio-tracing, check-distributed-tracing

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
Initialize-Tk @{ Name = 'disable-istio-tracing'; Purpose = 'Stop the Istio sidecars (of one namespace, or the whole mesh) from recording traces - removes the Telemetry object that enable-istio-tracing made.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'mesh-wide' 'flag' '' '' 0 'Remove the mesh-wide setting instead of one namespace''s'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['tns'] = "$(Get-TkVal 'NS')"
    $Opt['tname'] = 'tracing'
    if ($Opt['mesh-wide']) {
        $Opt['tns'] = "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')"
        $Opt['tname'] = 'mesh-default'
    }
    $Opt['own'] = Get-TkValueTry @('ctpl', '{{with .metadata.labels}}{{with index . "app.kubernetes.io/managed-by"}}{{.}}{{end}}{{end}}', 'telemetries.telemetry.istio.io', "$($Opt['tname'])", "--namespace=$($Opt['tns'])")
    if (-not (Test-TkOk @('k', 'get', 'telemetries.telemetry.istio.io', "$($Opt['tname'])", "--namespace=$($Opt['tns'])", '-o', 'name'))) {
        Invoke-TkNote @("No Telemetry object $($Opt['tns'])/$($Opt['tname']). Tracing was not enabled by this toolkit there; nothing to do.")
    } else {
        if ("$($Opt['own'])" -cne 'k8s-platform-toolkit') {
            Invoke-TkFail @('16', "Telemetry $($Opt['tns'])/$($Opt['tname']) was not created by this toolkit (label app.kubernetes.io/managed-by is '$($Opt['own'])'). Not deleting it; it may also configure metrics or access logs.")
        }
        Invoke-TkCmutate @("Delete Telemetry $($Opt['tns'])/$($Opt['tname'])", 'delete', 'telemetries.telemetry.istio.io', "$($Opt['tname'])", "--namespace=$($Opt['tns'])")
    }
}

Start-Tk { Invoke-Main }
