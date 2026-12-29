# =============================================================================
# delete-scaled-job.ps1 - Delete a ScaledJob (jobs that already run are allowed to finish).
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-scaled-job.ps1 --help   (or delete-scaled-job.bat /?)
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
  delete-scaled-job  (version 1.0.0, category 32-keda)

PURPOSE
  Delete a ScaledJob (jobs that already run are allowed to finish).

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  removes KEDA components after asking for confirmation.

WHEN TO USE
  - The KEDA component is no longer needed.

USAGE
  Linux/macOS   ./delete-scaled-job.sh --name VALUE [OPTIONS]
  Windows       delete-scaled-job.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-scaled-job.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledJob

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./delete-scaled-job.sh --namespace demo --name order-job --dry-run
    ./delete-scaled-job.sh --namespace demo --name order-job --yes
  Windows
    delete-scaled-job.bat --namespace demo --name order-job --dry-run
    delete-scaled-job.bat --namespace demo --name order-job --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl delete scaledjobs.keda.sh <name> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  delete scaledjobs

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-scaled-jobs, create-scaled-job, get-jobs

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
Initialize-Tk @{ Name = 'delete-scaled-job'; Purpose = 'Delete a ScaledJob (jobs that already run are allowed to finish).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledJob'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkDestroy @("Delete ScaledJob $($Opt['name'])", 'delete', 'scaledjobs.keda.sh', "$($Opt['name'])")
}

Start-Tk { Invoke-Main }
