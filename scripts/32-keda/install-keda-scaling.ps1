# =============================================================================
# install-keda-scaling.ps1 - Install the demonstration's scaling rules (ScaledObjects for the Java applications) with the toolkit's Helm chart.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : .\install-keda-scaling.ps1 --help   (or install-keda-scaling.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  install-keda-scaling  (version 1.0.0, category 32-keda)

PURPOSE
  Install the demonstration's scaling rules (ScaledObjects for the Java
  applications) with the toolkit's Helm chart.

SIMPLE EXPLANATION
  KEDA is like the supervisor who calls extra cashiers when the queue gets
  long and sends them home when it is quiet - even down to zero. This script
  installs the pinned version of the KEDA components with Helm and waits
  until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-keda-scaling.sh [OPTIONS]
  Windows       install-keda-scaling.bat [OPTIONS]
  PowerShell    .\install-keda-scaling.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --release VALUE       Helm release name [default: keda-scaling]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./install-keda-scaling.sh --namespace demo --dry-run
    ./install-keda-scaling.sh --namespace demo --profile kind
  Windows
    install-keda-scaling.bat --namespace demo --dry-run
    install-keda-scaling.bat --namespace demo --profile kind

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  helm upgrade --install <release> <root>/helm/keda-scaling --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The default rule scales java-api-server on requests per second (measured
  by Istio, read from Prometheus) with a CPU trigger as a safety net; see
  helm/keda-scaling/README.md.
  One autoscaler per workload. Remove an existing HPA first (delete-hpa),
  and in helm/java-application keep autoscaling.enabled=false and
  replicaCount unset.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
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
  install-keda, check-keda-scaler, watch-keda-scaling,
  generate-http-traffic, uninstall-keda-scaling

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
  docs/26-KEDA-Autoscaling.md
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'install-keda-scaling'; Purpose = 'Install the demonstration''s scaling rules (ScaledObjects for the Java applications) with the toolkit''s Helm chart.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' 'keda-scaling' 'k8sname' 0 'Helm release name'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name'))) {
        Invoke-TkFail @('6', 'KEDA is not installed (no ScaledObject CRD). Run install-keda first, or enable the AKS add-on.')
    }
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/keda-scaling/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $a = @("$($Opt['release'])", "$(Get-TkVal 'ROOT')/helm/keda-scaling", "$(Get-TkVal 'NS')", '')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    $a += "--set=prometheusAddress=http://prometheus-operated.$(Get-TkVal 'CFG.MONITORING_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):9090"
    Invoke-TkHelmInstall $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Next: check-keda-scaler --namespace $(Get-TkVal 'NS') --name java-api-server, then generate-http-traffic and watch-keda-scaling.")
    }
}

Start-Tk { Invoke-Main }
