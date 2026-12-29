# =============================================================================
# uninstall-istiod.ps1 - Remove the Istio control plane release (running sidecars keep their last configuration).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\uninstall-istiod.ps1 --help   (or uninstall-istiod.bat /?)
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
  uninstall-istiod  (version 1.0.0, category 20-istio)

PURPOSE
  Remove the Istio control plane release (running sidecars keep their last
  configuration).

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script removes the Istio components from the cluster after asking for
  confirmation.

WHEN TO USE
  - The component is no longer needed.
  - You are cleaning up a demonstration.

USAGE
  Linux/macOS   ./uninstall-istiod.sh [OPTIONS]
  Windows       uninstall-istiod.bat [OPTIONS]
  PowerShell    .\uninstall-istiod.ps1 [OPTIONS]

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
    ./uninstall-istiod.sh --dry-run
    ./uninstall-istiod.sh --yes
  Windows
    uninstall-istiod.bat --dry-run
    uninstall-istiod.bat --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get pods --all-namespaces -o go-template=<fields>
  helm uninstall <release> --namespace <istio_namespace> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Existing connections keep working for a while; new pods
  cannot join the mesh and certificates are no longer renewed. Mutual TLS
  traffic fails once certificates expire..
  Administrator permissions: required (cluster-admin or equivalent).
  Order for a full removal: routing and security policies,
  uninstall-istio-gateway, uninstall-istiod, uninstall-istio-base.
  Remove injection labels and restart workloads (disable-sidecar-injection,
  restart-deployment) BEFORE removing istiod, otherwise pods keep proxies
  that nobody manages.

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
  uninstall-istio-gateway, uninstall-istio-base, disable-sidecar-injection,
  get-istio-proxies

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
Initialize-Tk @{ Name = 'uninstall-istiod'; Purpose = 'Remove the Istio control plane release (running sidecars keep their last configuration).'; Deps = 'helm kubectl' } $TkHelp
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
    $Opt['n'] = Get-TkValueTry @('count', 'ctpl', '{{range $p := .items}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$p.metadata.name}}{{"\n"}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$p.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}', 'pods', '--all-namespaces')
    if ($Opt['n']) {
        Invoke-TkWarn @("$($Opt['n']) pod(s) still run an Istio proxy. Without istiod they keep their last configuration but get no updates and no new certificates (workload certificates last 24 hours by default).")
    }
    Invoke-TkHelmUninstall @("$(Get-TkVal 'VER.istiod.release')", "$(Get-TkVal 'CFG.ISTIO_NAMESPACE')")
}

Start-Tk { Invoke-Main }
