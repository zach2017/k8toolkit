# =============================================================================
# upgrade-keyvault-csi-provider.ps1 - Upgrade the Azure Key Vault provider for the Secrets Store CSI driver to the pinned (or given) chart version.
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-keyvault-csi-provider.ps1 --help   (or upgrade-keyvault-csi-provider.bat /?)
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
  upgrade-keyvault-csi-provider  (version 1.0.0, category 48-optional-components)

PURPOSE
  Upgrade the Azure Key Vault provider for the Secrets Store CSI driver to
  the pinned (or given) chart version.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script moves
  the optional components to the pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-keyvault-csi-provider.sh [OPTIONS]
  Windows       upgrade-keyvault-csi-provider.bat [OPTIONS]
  PowerShell    .\upgrade-keyvault-csi-provider.ps1 [OPTIONS]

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
    ./upgrade-keyvault-csi-provider.sh --dry-run
    ./upgrade-keyvault-csi-provider.sh
  Windows
    upgrade-keyvault-csi-provider.bat --dry-run
    upgrade-keyvault-csi-provider.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<namespace>
  helm upgrade --install <pinned keyvault_csi chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: The component's pods are replaced; what depends on it
  pauses meanwhile..
  Administrator permissions: required (cluster-admin or equivalent).
  Read the component's release notes first: CRDs and stored data may need
  manual steps between major versions.
  Helm does not upgrade CRDs that it installed from a chart's crds/ folder.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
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
  get-keyvault-csi-provider-status, verify-keyvault-csi-provider,
  get-helm-release-history, rollback-helm-release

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
Initialize-Tk @{ Name = 'upgrade-keyvault-csi-provider'; Purpose = 'Upgrade the Azure Key Vault provider for the Secrets Store CSI driver to the pinned (or given) chart version.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$(Get-TkVal 'VER.keyvault_csi.release')", "--namespace=$(Get-TkVal 'VER.keyvault_csi.namespace')"))) {
        Invoke-TkFail @('6', "Release $(Get-TkVal 'VER.keyvault_csi.release') was not found in namespace $(Get-TkVal 'VER.keyvault_csi.namespace'). Use install-keyvault-csi-provider.")
    }
    Invoke-TkHelmComponent @('keyvault_csi')
}

Start-Tk { Invoke-Main }
