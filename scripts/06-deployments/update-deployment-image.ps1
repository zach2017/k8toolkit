# =============================================================================
# update-deployment-image.ps1 - Change the image of one container of a Deployment and start a rolling update.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\update-deployment-image.ps1 --help   (or update-deployment-image.bat /?)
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
  update-deployment-image  (version 1.0.0, category 06-deployments)

PURPOSE
  Change the image of one container of a Deployment and start a rolling
  update.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script changes existing deployments.

WHEN TO USE
  - A setting must change.

USAGE
  Linux/macOS   ./update-deployment-image.sh --name VALUE --image VALUE --tag VALUE [OPTIONS]
  Windows       update-deployment-image.bat --name VALUE --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\update-deployment-image.ps1 --name VALUE --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --container VALUE     Container to change (default: every container)
  --wait                Wait until the rollout is complete
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./update-deployment-image.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0
    ./update-deployment-image.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --dry-run
  Windows
    update-deployment-image.bat --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0
    update-deployment-image.bat --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl set image deployment/<name> <container>=<image>:<tag> (adds --dry-run=server with
  --dry-run)
  kubectl set image deployment/<name> *=<image>:<tag> (adds --dry-run=server with --dry-run)
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Kubernetes replaces pods step by step. If the new pods never become Ready
  the old ones keep serving; run rollback-deployment to return to the
  previous version.
  Applications installed with Helm should be changed with upgrade-helm-chart
  (or the deploy-* scripts), otherwise the next Helm upgrade reverts the
  image.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch deployment
  get, watch deployment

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
  rollback-deployment, wait-for-deployment, get-deployment-images,
  upgrade-java-application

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
Initialize-Tk @{ Name = 'update-deployment-image'; Purpose = 'Change the image of one container of a Deployment and start a rolling update.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Deployment name'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container to change (default: every container)'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the rollout is complete'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkWarn @('The tag ''latest'' is not a version. Use a fixed tag so that rollbacks work.')
    }
    if ($Opt['container']) {
        Invoke-TkMutate @("Set image of $($Opt['name'])/$($Opt['container']) to $($Opt['image']):$($Opt['tag'])", 'set', 'image', "deployment/$($Opt['name'])", "$($Opt['container'])=$($Opt['image']):$($Opt['tag'])")
    } else {
        Invoke-TkMutate @("Set image of every container of $($Opt['name']) to $($Opt['image']):$($Opt['tag'])", 'set', 'image', "deployment/$($Opt['name'])", "*=$($Opt['image']):$($Opt['tag'])")
    }
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkRolloutWait @("deployment/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
