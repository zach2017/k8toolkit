# =============================================================================
# cleanup-test-pods.ps1 - Delete the test pods that the toolkit's network, mesh and token tests created.
#
# Category  : 45-cleanup (Cleanup)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\cleanup-test-pods.ps1 --help   (or cleanup-test-pods.bat /?)
#
# Generated from registry/45-cleanup.yaml by tools/generate.py.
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
  cleanup-test-pods  (version 1.0.0, category 45-cleanup)

PURPOSE
  Delete the test pods that the toolkit's network, mesh and token tests
  created.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-test-pods.sh [OPTIONS]
  Windows       cleanup-test-pods.bat [OPTIONS]
  PowerShell    .\cleanup-test-pods.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./cleanup-test-pods.sh --namespace demo --dry-run
    ./cleanup-test-pods.sh --namespace demo --yes
  Windows
    cleanup-test-pods.bat --namespace demo --dry-run
    cleanup-test-pods.bat --namespace demo --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pods --selector=tk.toolkit/test-pod=true -o go-template=<fields>
  kubectl delete pods --selector=tk.toolkit/test-pod=true --wait=false (adds --dry-run=server with
  --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Only pods with the label tk.toolkit/test-pod=true are deleted.
  Test pods also end by themselves after their time-to-live (one hour by
  default).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  delete pods

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  deploy-curl-test-pod, deploy-mesh-test-pod, delete-test-pod, cleanup-demo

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
  docs/38-Cleanup-Guide.md
  https://helm.sh/docs/helm/helm_uninstall/
  https://kubernetes.io/docs/concepts/architecture/garbage-collection/
============================================================
'@
Initialize-Tk @{ Name = 'cleanup-test-pods'; Purpose = 'Delete the test pods that the toolkit''s network, mesh and token tests created.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_names = (@'
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    $Opt['pods'] = Get-TkValueTry @('tpl', $Tpl_names, 'pods', '--selector=tk.toolkit/test-pod=true')
    if (-not $Opt['pods']) {
        Invoke-TkNote @("No test pods in namespace $(Get-TkVal 'NS'). Nothing to delete.")
    } else {
        Invoke-TkDestroy @("Delete the toolkit's test pods in namespace $(Get-TkVal 'NS')", 'delete', 'pods', '--selector=tk.toolkit/test-pod=true', '--wait=false')
    }
}

Start-Tk { Invoke-Main }
