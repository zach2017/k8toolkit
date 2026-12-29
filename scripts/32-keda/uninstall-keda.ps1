# =============================================================================
# uninstall-keda.ps1 - Remove KEDA. ScaledObjects stop working and their HPAs disappear; workloads keep their current replica count.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-keda.ps1 --help   (or uninstall-keda.bat /?)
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
  uninstall-keda  (version 1.0.0, category 32-keda)

PURPOSE
  Remove KEDA. ScaledObjects stop working and their HPAs disappear;
  workloads keep their current replica count.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  removes the KEDA components from the cluster after asking for
  confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-keda.sh [OPTIONS]
  Windows       uninstall-keda.bat [OPTIONS]
  PowerShell    .\uninstall-keda.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./uninstall-keda.sh --dry-run
    ./uninstall-keda.sh --yes
  Windows
    uninstall-keda.bat --dry-run
    uninstall-keda.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get scaledobjects.keda.sh --all-namespaces -o name
  helm uninstall <release> --namespace <keda_namespace> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: No running pod is stopped, but autoscaling ends:
  workloads scaled to zero stay at zero until you scale them by hand
  (scale-deployment)..
  Administrator permissions: required (cluster-admin or equivalent).
  If AKS manages KEDA (the KEDA add-on), this script stops with exit code 17
  instead of touching it. Enable, upgrade and disable the add-on with az aks
  update.
  Delete the ScaledObjects first (delete-scaled-object) so that each
  workload returns to a fixed replica count you chose.
  The CRDs are removed with the release when the chart installed them; every
  ScaledObject is deleted with them.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-scaled-objects, delete-scaled-object, scale-deployment, install-keda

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
Initialize-Tk @{ Name = 'uninstall-keda'; Purpose = 'Remove KEDA. ScaledObjects stop working and their HPAs disappear; workloads keep their current replica count.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_component_managed', 'keda'))) {
        Invoke-TkFail @('17', 'AKS manages KEDA in this cluster. Disable the add-on with az aks update --disable-keda instead.')
    }
    $Opt['n'] = Get-TkValueTry @('count', 'k', 'get', 'scaledobjects.keda.sh', '--all-namespaces', '-o', 'name')
    if ($Opt['n']) {
        Invoke-TkWarn @("$($Opt['n']) ScaledObject(s) exist. Without KEDA nothing scales them any more - workloads at 0 replicas STAY at 0.")
    }
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.keda.release')", "$(Get-TkVal 'CFG.KEDA_NAMESPACE')")
}

Start-Tk { Invoke-Main }
