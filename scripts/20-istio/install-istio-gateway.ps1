# =============================================================================
# install-istio-gateway.ps1 - Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : CHANGE (modifies resources)
# Help      : .\install-istio-gateway.ps1 --help   (or install-istio-gateway.bat /?)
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
  install-istio-gateway  (version 1.0.0, category 20-istio)

PURPOSE
  Stage 3 of the Istio installation: install the ingress gateway (the front
  door of the mesh).

SIMPLE EXPLANATION
  Istio is like the internal traffic and security system of the store: it
  guides every trolley and checks every badge between departments. This
  script installs the pinned version of the Istio components with Helm and
  waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-istio-gateway.sh [OPTIONS]
  Windows       install-istio-gateway.bat [OPTIONS]
  PowerShell    .\install-istio-gateway.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --revision VALUE      Istio revision (for revision-based installations and
                        the AKS add-on, for example asm-1-27)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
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
    ./install-istio-gateway.sh --dry-run
    ./install-istio-gateway.sh
    ./install-istio-gateway.sh --profile kind
    ./install-istio-gateway.sh --profile aks --timeout 10m
  Windows
    install-istio-gateway.bat --dry-run
    install-istio-gateway.bat
    install-istio-gateway.bat --profile kind
    install-istio-gateway.bat --profile aks --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployments --namespace=<istio_namespace> --selector=app=istiod -o name
  kubectl create namespace <istio_gateway_namespace> --dry-run=client -o yaml | kubectl apply -f -
  kubectl label namespace <istio_gateway_namespace> istio.io/rev=<revision> istio-injection-
  --overwrite (adds --dry-run=server with --dry-run)
  kubectl label namespace <istio_gateway_namespace> istio-injection=enabled --overwrite (adds
  --dry-run=server with --dry-run)
  helm upgrade --install <pinned istio_gateway chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  If AKS manages Istio (get-aks-istio-status, detect-istio-installation),
  this script stops with exit code 17 instead of installing a second control
  plane.
  The chart version is pinned in config/versions.yaml (see
  VERSION-MATRIX.md). --chart-version overrides it; use a version that
  supports your Kubernetes version.
  The gateway pod is an Envoy proxy that gets its configuration by sidecar
  injection; the namespace is therefore labelled for injection first.
  Service type per platform: config/values/istio_gateway.<platform>.yaml
  (Kind: NodePort 30080 and 30443; Docker Desktop and AKS: LoadBalancer).
  On a cloud cluster a LoadBalancer Service creates a load balancer with a
  public address. That costs money and opens a door to the internet.
  The gateway serves nothing until a Gateway resource and routes exist
  (install-gateway-config, install-istio-routing).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, create, patch namespace
  patch namespace
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-istiod, verify-istio-gateway, get-ingress-gateway-status,
  port-forward-ingress-gateway, install-gateway-config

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
Initialize-Tk @{ Name = 'install-istio-gateway'; Purpose = 'Stage 3 of the Istio installation: install the ingress gateway (the front door of the mesh).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'revision' 'value' '' 'name' 0 'Istio revision (for revision-based installations and the AKS add-on, for example asm-1-27)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_component_managed', 'istio'))) {
        Invoke-TkFail @('17', 'AKS manages Istio in this cluster and provides its own ingress gateway (namespace aks-istio-ingress). Not installing another one.')
    }
    $Opt['ctl'] = Get-TkValueTry @('k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '--selector=app=istiod', '-o', 'name')
    if (-not $Opt['ctl']) {
        Invoke-TkFail @('6', "istiod was not found in namespace $(Get-TkVal 'CFG.ISTIO_NAMESPACE'). Run install-istiod (and verify-istiod) first.")
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')")
    if ($Opt['revision']) {
        Invoke-TkCmutate @("Label namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE') for injection by revision $($Opt['revision'])", 'label', 'namespace', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "istio.io/rev=$($Opt['revision'])", 'istio-injection-', '--overwrite')
    } else {
        Invoke-TkCmutate @("Label namespace $(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE') for sidecar injection", 'label', 'namespace', "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", 'istio-injection=enabled', '--overwrite')
    }
    Invoke-TkHelmComponent @('istio_gateway')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: verify-istio-gateway, then install-gateway-config (hosts and TLS).')
        $Opt['plat'] = "$(Get-TkVal 'CFG.PLATFORM')"
        if ("$($Opt['plat'])" -ceq 'aks') {
            Invoke-TkWarn @('On AKS the gateway Service of type LoadBalancer created an Azure load balancer and a public IP address. Both are charged by Azure.')
        }
    }
}

Start-Tk { Invoke-Main }
