# =============================================================================
# pause-scaled-object.ps1 - Pause a ScaledObject: KEDA stops scaling and (optionally) holds a fixed number of replicas.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : .\pause-scaled-object.ps1 --help   (or pause-scaled-object.bat /?)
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
  pause-scaled-object  (version 1.0.0, category 32-keda)

PURPOSE
  Pause a ScaledObject: KEDA stops scaling and (optionally) holds a fixed
  number of replicas.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  puts changes to the KEDA components on hold.

WHEN TO USE
  - You want to make several edits before anything rolls out.

USAGE
  Linux/macOS   ./pause-scaled-object.sh --name VALUE [OPTIONS]
  Windows       pause-scaled-object.bat --name VALUE [OPTIONS]
  PowerShell    .\pause-scaled-object.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject

OPTIONAL ARGUMENTS
  --replicas VALUE      Hold exactly this many replicas while paused
                        (default: keep the current number)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./pause-scaled-object.sh --namespace demo --name java-api-server --replicas 0 --dry-run
    ./pause-scaled-object.sh --namespace demo --name java-api-server --replicas 0
  Windows
    pause-scaled-object.bat --namespace demo --name java-api-server --replicas 0 --dry-run
    pause-scaled-object.bat --namespace demo --name java-api-server --replicas 0

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl annotate scaledobjects.keda.sh <name> autoscaling.keda.sh/paused-replicas=<replicas>
  autoscaling.keda.sh/paused- --overwrite (adds --dry-run=server with --dry-run)
  kubectl annotate scaledobjects.keda.sh <name> autoscaling.keda.sh/paused=true
  autoscaling.keda.sh/paused-replicas- --overwrite (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Use it during maintenance, or to hold a workload at zero. KEDA deletes its
  HPA while paused and creates it again on resume.
  Pausing is done with the annotations autoscaling.keda.sh/paused and
  autoscaling.keda.sh/paused-replicas, as KEDA documents.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch scaledobjects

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
  get-scaled-objects, check-keda-scaler, scale-deployment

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
Initialize-Tk @{ Name = 'pause-scaled-object'; Purpose = 'Pause a ScaledObject: KEDA stops scaling and (optionally) holds a fixed number of replicas.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledObject'
Add-TkArg 'replicas' 'value' '' 'int' 0 'Hold exactly this many replicas while paused (default: keep the current number)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['replicas']) {
        Invoke-TkMutate @("Pause ScaledObject $($Opt['name']) at $($Opt['replicas']) replica(s)", 'annotate', 'scaledobjects.keda.sh', "$($Opt['name'])", "autoscaling.keda.sh/paused-replicas=$($Opt['replicas'])", 'autoscaling.keda.sh/paused-', '--overwrite')
    } else {
        Invoke-TkMutate @("Pause ScaledObject $($Opt['name']) at its current size", 'annotate', 'scaledobjects.keda.sh', "$($Opt['name'])", 'autoscaling.keda.sh/paused=true', 'autoscaling.keda.sh/paused-replicas-', '--overwrite')
    }
}

Start-Tk { Invoke-Main }
