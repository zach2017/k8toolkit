# =============================================================================
# apply-deployment.ps1 - Apply a Deployment manifest file (create or update), with a server-side dry run on request.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\apply-deployment.ps1 --help   (or apply-deployment.bat /?)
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
  apply-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Apply a Deployment manifest file (create or update), with a server-side
  dry run on request.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script sends your description of the deployments to the cluster, which
  creates or updates them to match.

WHEN TO USE
  - You have a manifest file to roll out.

USAGE
  Linux/macOS   ./apply-deployment.sh --file VALUE [OPTIONS]
  Windows       apply-deployment.bat --file VALUE [OPTIONS]
  PowerShell    .\apply-deployment.ps1 --file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --file VALUE          YAML or JSON manifest file

OPTIONAL ARGUMENTS
  --wait                Wait until every Deployment in the file is rolled
                        out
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
    ./apply-deployment.sh --namespace demo --file ./manifest.yaml --dry-run
    ./apply-deployment.sh --namespace demo --file ./manifest.yaml --wait
  Windows
    apply-deployment.bat --namespace demo --file .\manifest.yaml --dry-run
    apply-deployment.bat --namespace demo --file .\manifest.yaml --wait

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <file> --field-manager=k8s-platform-toolkit (adds --dry-run=server with
  --dry-run)
  kubectl wait --for=condition=Available -f <file> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Use diff first to see what would change: kubectl diff -f FILE, or
  --dry-run here.
  The file is used as written. Review manifests from other people before
  applying them.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch on every kind in the file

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
  create-deployment, get-deployment-yaml, validate-helm-chart,
  wait-for-deployment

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
Initialize-Tk @{ Name = 'apply-deployment'; Purpose = 'Apply a Deployment manifest file (create or update), with a server-side dry run on request.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'file' 'value' '' 'file' 1 'YAML or JSON manifest file'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until every Deployment in the file is rolled out'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkMutate @("Apply $($Opt['file'])", 'apply', '-f', "$($Opt['file'])", '--field-manager=k8s-platform-toolkit')
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkWait @('--for=condition=Available', '-f', "$($Opt['file'])")
    }
}

Start-Tk { Invoke-Main }
