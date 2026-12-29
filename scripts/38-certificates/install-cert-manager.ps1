# =============================================================================
# install-cert-manager.ps1 - Install cert-manager with its official Helm chart (including its CRDs).
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : .\install-cert-manager.ps1 --help   (or install-cert-manager.bat /?)
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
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
  install-cert-manager  (version 1.0.0, category 38-certificates)

PURPOSE
  Install cert-manager with its official Helm chart (including its CRDs).

SIMPLE EXPLANATION
  cert-manager is the school secretary who issues and renews every pupil's
  ID card on time, so that nobody has to remember the expiry dates.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-cert-manager.sh [OPTIONS]
  Windows       install-cert-manager.bat [OPTIONS]
  PowerShell    .\install-cert-manager.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./install-cert-manager.sh --dry-run
    ./install-cert-manager.sh
  Windows
    install-cert-manager.bat --dry-run
    install-cert-manager.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<cert_manager_namespace> --output=json
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get deployments --all-namespaces --selector=app.kubernetes.io/name=cert-manager -o name
  kubectl create namespace <cert_manager_namespace> --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install <pinned cert_manager chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: required (cluster-admin or equivalent).
  Settings: config/values/cert_manager.yaml - the chart installs the CRDs
  (crds.enabled) and keeps them when the release is removed (crds.keep), so
  your Certificates survive an uninstall.
  cert-manager runs three Deployments: the controller, the webhook (checks
  Certificate objects) and the cainjector.
  The webhook needs up to a minute after installation before it accepts
  Issuers and Certificates.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list deployments
  get, create, patch namespace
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
  get-cert-manager-status, create-self-signed-issuer, create-ca-issuer,
  create-certificate, uninstall-cert-manager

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
'@
Initialize-Tk @{ Name = 'install-cert-manager'; Purpose = 'Install cert-manager with its official Helm chart (including its CRDs).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['rel'] = Get-TkValueTry @('h', 'status', "$(Get-TkVal 'VER.cert_manager.release')", "--namespace=$(Get-TkVal 'CFG.CERT_MANAGER_NAMESPACE')", '--output=json')
    if (-not $Opt['rel']) {
        if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'certificates.cert-manager.io', '-o', 'name'))) {
            $Opt['have'] = Get-TkValueTry @('k', 'get', 'deployments', '--all-namespaces', '--selector=app.kubernetes.io/name=cert-manager', '-o', 'name')
            if ($Opt['have']) {
                Invoke-TkFail @('17', "cert-manager already runs in this cluster, but not as this toolkit's release '$(Get-TkVal 'VER.cert_manager.release')' in namespace $(Get-TkVal 'CFG.CERT_MANAGER_NAMESPACE'). Two installations fight over the same Certificates. Use the existing one.")
            }
        }
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.CERT_MANAGER_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.CERT_MANAGER_NAMESPACE')")
    Invoke-TkHelmComponent @('cert_manager')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-cert-manager-status, then create-self-signed-issuer or create-ca-issuer --generate-ca.')
    }
}

Start-Tk { Invoke-Main }
