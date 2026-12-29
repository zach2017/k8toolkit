# =============================================================================
# install-jaeger.ps1 - Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration.
#
# Category  : 37-tracing (Distributed tracing (Jaeger and OpenTelemetry))
# Operation : CHANGE (modifies resources)
# Help      : .\install-jaeger.ps1 --help   (or install-jaeger.bat /?)
#
# Generated from registry/37-tracing.yaml by tools/generate.py.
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
  install-jaeger  (version 1.0.0, category 37-tracing)

PURPOSE
  Install Jaeger (version 2, all-in-one, traces kept in memory) for the
  tracing demonstration.

SIMPLE EXPLANATION
  Jaeger is the store's parcel tracker: every request gets a tracking number
  (the trace ID), and each station it passes stamps the time. Afterwards you
  can read the whole route and see where it waited.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-jaeger.sh [OPTIONS]
  Windows       install-jaeger.bat [OPTIONS]
  PowerShell    .\install-jaeger.ps1 [OPTIONS]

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
    ./install-jaeger.sh --dry-run
    ./install-jaeger.sh
  Windows
    install-jaeger.bat --dry-run
    install-jaeger.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create namespace <monitoring_namespace> --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install <pinned jaeger chart from config/versions.yaml> --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The demonstration Jaeger stores traces in memory: they are gone when its
  pod restarts, and old traces are dropped when memory fills up.
  Settings: config/values/jaeger.yaml. Without a 'userconfig' Jaeger 2 runs
  its built-in all-in-one configuration.
  Jaeger receives spans on port 4317 (OTLP over gRPC) and 4318 (OTLP over
  HTTP) and serves its user interface on port 16686.
  Not exposed outside the cluster. The user interface has no sign-in: reach
  it only with port-forward-jaeger.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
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
  get-jaeger-status, enable-istio-tracing, configure-java-tracing,
  port-forward-jaeger, uninstall-jaeger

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
  https://www.jaegertracing.io/docs/latest/
  https://opentelemetry.io/docs/platforms/kubernetes/operator/automatic/
  https://istio.io/latest/docs/tasks/observability/distributed-tracing/opentelemetry/
  https://www.w3.org/TR/trace-context/
============================================================
'@
Initialize-Tk @{ Name = 'install-jaeger'; Purpose = 'Install Jaeger (version 2, all-in-one, traces kept in memory) for the tracing demonstration.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkCensure @("Namespace $(Get-TkVal 'CFG.MONITORING_NAMESPACE')", 'namespace', "$(Get-TkVal 'CFG.MONITORING_NAMESPACE')")
    Invoke-TkHelmComponent @('jaeger')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: get-jaeger-status, enable-istio-tracing, configure-java-tracing, then port-forward-jaeger.')
    }
}

Start-Tk { Invoke-Main }
