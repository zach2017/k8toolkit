# =============================================================================
# upgrade-helm-chart.ps1 - Upgrade an existing release to a new chart version or new values, pinned and with a wait.
#
# Category  : 16-helm (Helm)
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-helm-chart.ps1 --help   (or upgrade-helm-chart.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  upgrade-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Upgrade an existing release to a new chart version or new values, pinned
  and with a wait.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script moves the
  Helm releases to the pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-helm-chart.sh --release VALUE --chart VALUE [OPTIONS]
  Windows       upgrade-helm-chart.bat --release VALUE --chart VALUE [OPTIONS]
  PowerShell    .\upgrade-helm-chart.ps1 --release VALUE --chart VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name
  --chart VALUE         Chart: a local folder or .tgz file, REPO/NAME, or an
                        oci:// address

OPTIONAL ARGUMENTS
  --chart-version VALUE Chart version (required for remote charts)
  --set VALUE           Override one value, KEY=VALUE (repeatable; never use
                        it for passwords - they would show in the process
                        list)
  --no-wait             Return right away instead of waiting for readiness
  --rollback-on-failure Undo the release automatically when the install or
                        upgrade fails
  --reuse-values        Keep the values of the current release and merge the
                        new ones in
  --no-hooks            Do not run the chart's hooks
  --dependency-update   Download the chart's dependencies first (helm
                        dependency update)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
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
    ./upgrade-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1 --rollback-on-failure
    ./upgrade-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set replicaCount=3 --reuse-values --dry-run
  Windows
    upgrade-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1 --rollback-on-failure
    upgrade-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --set replicaCount=3 --reuse-values --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm upgrade --install <release> <chart> --namespace <ns> [--version <chart-version>] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  Without --reuse-values the release gets exactly the values you pass now
  (plus chart defaults). Values you passed last time but not this time are
  gone - keep your values in files.
  Run diff-helm-release first to see what will change.
  A failed upgrade leaves the release in state 'failed' with the old pods
  still running; fix and upgrade again, or use rollback-helm-release.
  Helm 3 and Helm 4: '--rollback-on-failure' is called '--atomic' in Helm 3;
  the scripts choose the right flag.
  CRDs: Helm installs CRDs from a chart's crds/ folder only on the first
  install. It never upgrades or deletes them.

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
  - Resource missing (exit 6): no resource with that name in the namespace.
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
  diff-helm-release, rollback-helm-release, get-helm-release-history,
  install-helm-chart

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'upgrade-helm-chart'; Purpose = 'Upgrade an existing release to a new chart version or new values, pinned and with a wait.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'set' 'multi' '' 'kv' 0 'Override one value, KEY=VALUE (repeatable; never use it for passwords - they would show in the process list)'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'rollback-on-failure' 'flag' '' '' 0 'Undo the release automatically when the install or upgrade fails'
Add-TkArg 'reuse-values' 'flag' '' '' 0 'Keep the values of the current release and merge the new ones in'
Add-TkArg 'no-hooks' 'flag' '' '' 0 'Do not run the chart''s hooks'
Add-TkArg 'dependency-update' 'flag' '' '' 0 'Download the chart''s dependencies first (helm dependency update)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['chart-version']) {
        if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['chart'])"))) {
            Invoke-TkFail @('2', 'Remote charts must be pinned: add --chart-version VERSION.')
        }
    }
    if (-not (Test-TkOk @('h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkFail @('6', "Release '$($Opt['release'])' is not installed in namespace '$(Get-TkVal 'NS')'. Use install-helm-chart for a first install.")
    }
    $a = @("$($Opt['release'])", "$($Opt['chart'])", "$(Get-TkVal 'NS')", "$($Opt['chart-version'])")
    foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
    if ($Opt['reuse-values']) { $a += '--reuse-values' }
    if ($Opt['no-hooks']) { $a += '--no-hooks' }
    if ($Opt['dependency-update']) { $a += '--dependency-update' }
    Invoke-TkHelmInstall $a
}

Start-Tk { Invoke-Main }
