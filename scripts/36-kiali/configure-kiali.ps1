# =============================================================================
# configure-kiali.ps1 - Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses).
#
# Category  : 36-kiali (Kiali (service mesh console))
# Operation : CHANGE (modifies resources)
# Help      : .\configure-kiali.ps1 --help   (or configure-kiali.bat /?)
#
# Generated from registry/36-kiali.yaml by tools/generate.py.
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
  configure-kiali  (version 1.0.0, category 36-kiali)

PURPOSE
  Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release
  with the new addresses).

SIMPLE EXPLANATION
  Kiali is like a live floor plan of the store that shows which departments
  are talking to each other. This script sets up the Kiali views so the
  parts of the platform work together.

WHEN TO USE
  - After installing a component.
  - When wiring two components together.

USAGE
  Linux/macOS   ./configure-kiali.sh [OPTIONS]
  Windows       configure-kiali.bat [OPTIONS]
  PowerShell    .\configure-kiali.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --prometheus-address VALUE
                        Address of Prometheus inside the cluster
  --grafana-address VALUE
                        Address of Grafana inside the cluster
  --tracing-address VALUE
                        Address of the Jaeger query service inside the
                        cluster; switches tracing on
  --no-tracing          Switch the tracing integration off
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
    ./configure-kiali.sh --tracing-address http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    ./configure-kiali.sh --prometheus-address http://prometheus-operated.monitoring.svc.cluster.local:9090 --grafana-address http://monitoring-grafana.monitoring.svc.cluster.local:80
  Windows
    configure-kiali.bat --tracing-address http://jaeger.monitoring.svc.cluster.local:16686 --dry-run
    configure-kiali.bat --prometheus-address http://prometheus-operated.monitoring.svc.cluster.local:9090 --grafana-address http://monitoring-grafana.monitoring.svc.cluster.local:80

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<istio_namespace>
  helm upgrade --install <pinned kiali chart from config/versions.yaml> --wait --reuse-values
  [--set=external_services.prometheus.url=<prometheus-address>]
  [--set=external_services.grafana.internal_url=<grafana-address>]
  [--set=external_services.tracing.internal_url=<tracing-address>]
  [--set=external_services.tracing.use_grpc=false] [<ton>] [<toff>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the addresses you pass are changed; everything else keeps its value
  (--reuse-values).
  These are addresses for Kiali's own pod, so use cluster-internal names
  (SERVICE.NAMESPACE.svc.cluster.local).
  Permanent settings belong in config/values/kiali.yaml, so that the next
  installation has them too.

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
  get-kiali-status, install-kiali, install-jaeger, get-jaeger-status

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
  docs/29-Kiali-and-Tracing.md
  https://kiali.io/docs/installation/installation-guide/install-with-helm/
  https://kiali.io/docs/configuration/authentication/token/
  https://kiali.io/docs/configuration/p8s-jaeger-grafana/
============================================================
'@
Initialize-Tk @{ Name = 'configure-kiali'; Purpose = 'Point Kiali at Prometheus, Grafana and Jaeger (re-applies the Helm release with the new addresses).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'prometheus-address' 'value' '' 'url' 0 'Address of Prometheus inside the cluster'
Add-TkArg 'grafana-address' 'value' '' 'url' 0 'Address of Grafana inside the cluster'
Add-TkArg 'tracing-address' 'value' '' 'url' 0 'Address of the Jaeger query service inside the cluster; switches tracing on'
Add-TkArg 'no-tracing' 'flag' '' '' 0 'Switch the tracing integration off'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$(Get-TkVal 'VER.kiali.release')", "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')"))) {
        Invoke-TkFail @('6', "Kiali is not installed (no release '$(Get-TkVal 'VER.kiali.release')' in namespace $(Get-TkVal 'CFG.ISTIO_NAMESPACE')). Run install-kiali first.")
    }
    if (($Opt['tracing-address']) -and ($Opt['no-tracing'])) {
        Invoke-TkFail @('2', 'Use --tracing-address or --no-tracing, not both.')
    }
    $Opt['ton'] = ''
    $Opt['toff'] = ''
    if ($Opt['tracing-address']) {
        $Opt['ton'] = '--set=external_services.tracing.enabled=true'
    }
    if ($Opt['no-tracing']) {
        $Opt['toff'] = '--set=external_services.tracing.enabled=false'
    }
    $a = @('kiali', '--reuse-values')
    if ($Opt['prometheus-address']) { $a += "--set=external_services.prometheus.url=$($Opt['prometheus-address'])" }
    if ($Opt['grafana-address']) { $a += "--set=external_services.grafana.internal_url=$($Opt['grafana-address'])" }
    if ($Opt['tracing-address']) { $a += "--set=external_services.tracing.internal_url=$($Opt['tracing-address'])" }
    if ($Opt['tracing-address']) { $a += '--set=external_services.tracing.use_grpc=false' }
    if ($Opt['tracing-address']) { $a += "$($Opt['ton'])" }
    if ($Opt['no-tracing']) { $a += "$($Opt['toff'])" }
    Invoke-TkHelmComponent $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Kiali restarts with the new settings: get-kiali-status')
    }
}

Start-Tk { Invoke-Main }
