# =============================================================================
# install-gateway-api-crds.ps1 - Install the Kubernetes Gateway API CRDs (the standard channel) in the version that matches the pinned Istio.
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : .\install-gateway-api-crds.ps1 --help   (or install-gateway-api-crds.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  install-gateway-api-crds  (version 1.0.0, category 48-optional-components)

PURPOSE
  Install the Kubernetes Gateway API CRDs (the standard channel) in the
  version that matches the pinned Istio.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script installs
  the pinned version of the optional components with Helm and waits until it
  is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-gateway-api-crds.sh [OPTIONS]
  Windows       install-gateway-api-crds.bat [OPTIONS]
  PowerShell    .\install-gateway-api-crds.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --file VALUE          Install from this local manifest instead of
                        downloading (for clusters without internet access)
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
    ./install-gateway-api-crds.sh --dry-run
    ./install-gateway-api-crds.sh
    ./install-gateway-api-crds.sh --file ./output/offline-bundle/manifests/gateway-api-standard-install.yaml
  Windows
    install-gateway-api-crds.bat --dry-run
    install-gateway-api-crds.bat
    install-gateway-api-crds.bat --file .\output/offline-bundle/manifests/gateway-api-standard-install.yaml

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition gateways.gateway.networking.k8s.io -o go-template=<fields>
  kubectl apply --server-side --filename=<src> (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  Without --file the manifest is downloaded by kubectl from the project's
  GitHub release page; that needs internet access.
  Only CRDs are installed - no controller. Istio implements the Gateway API
  once the CRDs exist.
  On AKS the managed Istio add-on brings its own way to enable the Gateway
  API: follow Microsoft's documentation instead of installing CRDs by hand.
  CRDs are cluster-wide and shared: removing them deletes every Gateway and
  HTTPRoute in the cluster. This toolkit has no uninstall script for them on
  purpose.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch on the applied resources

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
  get-gateway-classes, create-gateway-api-route, install-gateway-config,
  detect-istio-installation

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'install-gateway-api-crds'; Purpose = 'Install the Kubernetes Gateway API CRDs (the standard channel) in the version that matches the pinned Istio.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'file' 'value' '' 'file' 0 'Install from this local manifest instead of downloading (for clusters without internet access)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['have'] = Get-TkValueTry @('ctpl', '{{with .metadata.annotations}}{{index . "gateway.networking.k8s.io/bundle-version"}}{{end}}', 'customresourcedefinition', 'gateways.gateway.networking.k8s.io')
    if ($Opt['have']) {
        Invoke-TkNote @("Gateway API CRDs are already installed (bundle version $($Opt['have'])); the pinned version is $(Get-TkVal 'VER.gateway_api.version').")
        if ("$($Opt['have'])" -cne "$(Get-TkVal 'VER.gateway_api.version')") {
            Invoke-TkWarn @('The installed version differs from the pinned one. Another component (a cloud add-on, another mesh) may own these CRDs: check before you replace them.')
        }
    }
    $Opt['src'] = "https://github.com/kubernetes-sigs/gateway-api/releases/download/$(Get-TkVal 'VER.gateway_api.version')/standard-install.yaml"
    if ($Opt['file']) {
        $Opt['src'] = "$($Opt['file'])"
    }
    Invoke-TkCmutate @("Apply the Gateway API CRDs $(Get-TkVal 'VER.gateway_api.version') from $($Opt['src'])", 'apply', '--server-side', "--filename=$($Opt['src'])")
}

Start-Tk { Invoke-Main }
