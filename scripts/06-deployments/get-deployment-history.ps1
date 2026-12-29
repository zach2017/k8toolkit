# =============================================================================
# get-deployment-history.ps1 - Show the rollout history (revisions) of one Deployment.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : .\get-deployment-history.ps1 --help   (or get-deployment-history.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  get-deployment-history  (version 1.0.0, category 06-deployments)

PURPOSE
  Show the rollout history (revisions) of one Deployment.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script reads the current deployments and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current deployments.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-deployment-history.sh --name VALUE [OPTIONS]
  Windows       get-deployment-history.bat --name VALUE [OPTIONS]
  PowerShell    .\get-deployment-history.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

OPTIONAL ARGUMENTS
  --revision VALUE      Show the pod template of this revision
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./get-deployment-history.sh --namespace demo --name grocery-api
  Windows
    get-deployment-history.bat --namespace demo --name grocery-api

EXPECTED OUTPUT
  One line per revision with its change cause, or the pod template of one
  revision.

WHAT IT RUNS
  kubectl rollout history deployment/<name> [--revision=<revision>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kubernetes keeps as many old revisions as revisionHistoryLimit allows (10
  by default).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get deployments
  list replicasets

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

RELATED SCRIPTS
  rollback-deployment, get-replicasets, get-helm-release-history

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'get-deployment-history'; Purpose = 'Show the rollout history (revisions) of one Deployment.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Deployment name'
Add-TkArg 'revision' 'value' '' 'posint' 0 'Show the pod template of this revision'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('rollout', 'history', "deployment/$($Opt['name'])")
    if ($Opt['revision']) { $a += "--revision=$($Opt['revision'])" }
    Invoke-TkKn $a
}

Start-Tk { Invoke-Main }
