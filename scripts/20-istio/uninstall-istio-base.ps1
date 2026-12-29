# =============================================================================
# uninstall-istio-base.ps1 - Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-istio-base.ps1 --help   (or uninstall-istio-base.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  uninstall-istio-base  (version 1.0.0, category 20-istio)

PURPOSE
  Remove the Istio base release. The CRDs (and with them all Istio
  resources) are kept unless --delete-crds is given.

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script removes the Istio components from the cluster after asking for
  confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-istio-base.sh [OPTIONS]
  Windows       uninstall-istio-base.bat [OPTIONS]
  PowerShell    .\uninstall-istio-base.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --delete-crds         Also delete the Istio CRDs. This deletes EVERY
                        VirtualService, Gateway, DestinationRule and
                        security policy in the cluster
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
    ./uninstall-istio-base.sh --dry-run
    ./uninstall-istio-base.sh --yes
    ./uninstall-istio-base.sh --delete-crds --dry-run
  Windows
    uninstall-istio-base.bat --dry-run
    uninstall-istio-base.bat --yes
    uninstall-istio-base.bat --delete-crds --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployments --namespace=<istio_namespace> --selector=app=istiod -o name
  helm uninstall <release> --namespace <istio_namespace> --wait
  kubectl get customresourcedefinitions -o name
  kubectl delete <_> (adds --dry-run=server with --dry-run)

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: likely.
  Administrator permissions: required (cluster-admin or equivalent).
  Helm never deletes CRDs by itself, to protect your resources.
  --delete-crds asks you to type the word 'istio' as an extra confirmation
  (or use --yes in automation).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
  delete on everything the release created; delete secrets (Helm release
  records)
  delete resources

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
  uninstall-istiod, get-istio-crds, backup-istio-configuration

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'uninstall-istio-base'; Purpose = 'Remove the Istio base release. The CRDs (and with them all Istio resources) are kept unless --delete-crds is given.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'delete-crds' 'flag' '' '' 0 'Also delete the Istio CRDs. This deletes EVERY VirtualService, Gateway, DestinationRule and security policy in the cluster'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_component_managed', 'istio'))) {
        Invoke-TkFail @('17', 'AKS manages Istio in this cluster. Use az aks mesh commands, not this script.')
    }
    $Opt['d'] = Get-TkValueTry @('k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod', '-o', 'name')
    if ($Opt['d']) {
        Invoke-TkFail @('17', "istiod is still installed ($($Opt['d'])). Run uninstall-istiod first.")
    }
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.istio.release')", "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
    if ($Opt['delete-crds']) {
        Invoke-TkConfirmName @('istio', 'Deleting the Istio CRDs deletes every Istio resource in every namespace. This cannot be undone.')
        $Opt['yes'] = 'true'
        $Opt['crds'] = Get-TkValue @('grep', 'istio\.io', 'k', 'get', 'customresourcedefinitions', '-o', 'name')
        foreach ($i in (Get-TkItems $Opt['crds'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            Invoke-TkCdestroy @("Delete $($i)", 'delete', "$($i)")
        }
    } else {
        Invoke-TkNote @('The Istio CRDs were kept. To remove them and every Istio resource, run this script again with --delete-crds.')
    }
}

Start-Tk { Invoke-Main }
