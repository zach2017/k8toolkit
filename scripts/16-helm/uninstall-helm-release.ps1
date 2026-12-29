# =============================================================================
# uninstall-helm-release.ps1 - Remove a release and the objects it installed, after confirmation.
#
# Category  : 16-helm (Helm)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-helm-release.ps1 --help   (or uninstall-helm-release.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  uninstall-helm-release  (version 1.0.0, category 16-helm)

PURPOSE
  Remove a release and the objects it installed, after confirmation.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script removes the
  Helm releases from the cluster after asking for confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-helm-release.sh --release VALUE [OPTIONS]
  Windows       uninstall-helm-release.bat --release VALUE [OPTIONS]
  PowerShell    .\uninstall-helm-release.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --keep-history        Keep the release history so that the uninstall can
                        be rolled back
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./uninstall-helm-release.sh --namespace demo --release demo-release --dry-run
    ./uninstall-helm-release.sh --namespace demo --release demo-release --yes
  Windows
    uninstall-helm-release.bat --namespace demo --release demo-release --dry-run
    uninstall-helm-release.bat --namespace demo --release demo-release --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm uninstall <release> --namespace=<ns> --keep-history --dry-run
  helm uninstall <release> --namespace=<ns> --keep-history --wait --timeout=<timeout>s
  helm uninstall <release> --namespace <ns> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: not required.
  Kept on purpose: PersistentVolumeClaims created by StatefulSets, CRDs, and
  objects with the annotation helm.sh/resource-policy: keep. Remove them
  yourself if you really want the data gone
  (delete-persistent-volume-claim).
  The namespace itself is not deleted.
  Uninstalling a release in a protected namespace is refused.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list secrets (Helm release records)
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
  - Resource missing (exit 6): no resource with that name in the namespace.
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
  list-helm-releases, delete-persistent-volume-claim, delete-namespace,
  cleanup-demo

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'uninstall-helm-release'; Purpose = 'Remove a release and the objects it installed, after confirmation.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'keep-history' 'flag' '' '' 0 'Keep the release history so that the uninstall can be rolled back'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkGuardNamespace @("$(Get-TkVal 'NS')")
    if ($Opt['keep-history']) {
        Invoke-TkBanner @("Uninstall Helm release '$($Opt['release'])' (keeping its history)")
        Invoke-TkConfirm @("About to uninstall Helm release '$($Opt['release'])' from namespace '$(Get-TkVal 'NS')'.")
        if ($Opt['dry-run']) {
            Invoke-TkHelm @('uninstall', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')", '--keep-history', '--dry-run')
        } else {
            Invoke-TkHelm @('uninstall', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')", '--keep-history', '--wait', "--timeout=$($Opt['timeout'])s")
        }
    } else {
        Invoke-TkHelmUninstall @("$($Opt['release'])", "$(Get-TkVal 'NS')")
    }
}

Start-Tk { Invoke-Main }
