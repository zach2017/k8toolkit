# =============================================================================
# install-gateway-config.ps1 - Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit's Helm chart.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : .\install-gateway-config.ps1 --help   (or install-gateway-config.bat /?)
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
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
  install-gateway-config  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to
  HTTPS redirect) with the toolkit's Helm chart.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script installs the pinned version
  of the routing rules with Helm and waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-gateway-config.sh [OPTIONS]
  Windows       install-gateway-config.bat [OPTIONS]
  PowerShell    .\install-gateway-config.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --api VALUE           Which API to create the Gateway with [default:
                        istio]
  --release VALUE       Helm release name [default: gateway-config]
  --credential-name VALUE
                        TLS Secret in the gateway namespace [default:
                        demo-tls]
  --gateway-label VALUE Label of the gateway pods (default:
                        ISTIO_GATEWAY_SELECTOR of the profile) (repeatable)
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_GATEWAY_NAMESPACE)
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
    ./install-gateway-config.sh --dry-run
    ./install-gateway-config.sh
    ./install-gateway-config.sh --profile aks --credential-name demo-tls
    ./install-gateway-config.sh --api gateway-api --dry-run
  Windows
    install-gateway-config.bat --dry-run
    install-gateway-config.bat
    install-gateway-config.bat --profile aks --credential-name demo-tls
    install-gateway-config.bat --api gateway-api --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <credential-name> -o name
  helm upgrade --install <release> <root>/helm/istio-gateway-config --namespace <ns> [--version ]
  --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The host names come from your profile (HOME_HOST, APPLICATION_HOST,
  API_HOST, ADMIN_HOST, KEYCLOAK_HOST); values files passed with --values
  are applied last and win.
  Install it into the namespace of the gateway pods: the TLS Secret is
  looked up there.
  With --api gateway-api Istio creates its own gateway Deployment for this
  Gateway; do not also keep an Istio Gateway for the same hosts.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list secret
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
  install-istio-gateway, create-gateway-tls-secret, install-istio-routing,
  check-gateway-listeners, uninstall-gateway-config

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
'@
Initialize-Tk @{ Name = 'install-gateway-config'; Purpose = 'Install the shared Gateway (hosts, HTTPS with the TLS Secret, HTTP to HTTPS redirect) with the toolkit''s Helm chart.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'api' 'value' 'istio' 'enum:istio,gateway-api' 0 'Which API to create the Gateway with'
Add-TkArg 'release' 'value' 'gateway-config' 'k8sname' 0 'Helm release name'
Add-TkArg 'credential-name' 'value' 'demo-tls' 'k8sname' 0 'TLS Secret in the gateway namespace'
Add-TkArg 'gateway-label' 'multi' '' 'kv' 0 'Label of the gateway pods (default: ISTIO_GATEWAY_SELECTOR of the profile)'
Add-TkArg 'namespace' 'value' '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_hosts_values = (@'
hosts:
  - %{CFG.HOME_HOST}
  - %{CFG.APPLICATION_HOST}
  - %{CFG.API_HOST}
  - %{CFG.ADMIN_HOST}
  - %{CFG.KEYCLOAK_HOST}
selector:
  %{k}: %{v|q} #*gateway-label
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['gateway-label']) { $Opt['gateway-label'] = "$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')" }
    if (-not (Test-TkOk @('kn', 'get', 'secret', "$($Opt['credential-name'])", '-o', 'name'))) {
        Invoke-TkWarn @("TLS Secret $($Opt['credential-name']) does not exist in namespace $(Get-TkVal 'NS'). HTTPS will not work until you create it (create-gateway-tls-secret).")
    }
    Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/gateway-hosts.yaml", $Tpl_hosts_values)
    Invoke-TkHelmInstall @("$($Opt['release'])", "$(Get-TkVal 'ROOT')/helm/istio-gateway-config", "$(Get-TkVal 'NS')", '', "--values=$(Get-TkVal 'TMP')/gateway-hosts.yaml", "--set=api=$($Opt['api'])", "--set=gatewayName=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAME')", "--set=https.credentialName=$($Opt['credential-name'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: install-istio-routing (routes), then check-gateway-listeners and test-gateway-route.')
    }
}

Start-Tk { Invoke-Main }
