# =============================================================================
# install-helm-chart.ps1 - Install a chart as a release (or upgrade it when it already exists), pinned and with a wait.
#
# Category  : 16-helm (Helm)
# Operation : CHANGE (modifies resources)
# Help      : .\install-helm-chart.ps1 --help   (or install-helm-chart.bat /?)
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
  install-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Install a chart as a release (or upgrade it when it already exists),
  pinned and with a wait.

SIMPLE EXPLANATION
  Installing a chart is like setting up a new counter from a kit: Helm
  unpacks the kit, fills in your choices (values) and puts every piece in
  place. Helm remembers the result as a 'release', so the same kit can later
  be upgraded or removed as one unit.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-helm-chart.sh --release VALUE --chart VALUE [OPTIONS]
  Windows       install-helm-chart.bat --release VALUE --chart VALUE [OPTIONS]
  PowerShell    .\install-helm-chart.ps1 --release VALUE --chart VALUE [OPTIONS]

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
  --skip-crds           Do not install the chart's CRDs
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
    ./install-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    ./install-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --dry-run
    ./install-helm-chart.sh --namespace keda --release keda --chart kedacore/keda --chart-version 2.21.2 --rollback-on-failure --timeout 10m
  Windows
    install-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    install-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --dry-run
    install-helm-chart.bat --namespace keda --release keda --chart kedacore/keda --chart-version 2.21.2 --rollback-on-failure --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm upgrade --install <release> <chart> --namespace <ns> [--version <chart-version>] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The script runs 'helm upgrade --install', so running it twice is safe.
  By default it waits until the workloads are ready (--timeout, default 5
  minutes). --no-wait returns at once.
  --rollback-on-failure undoes a failed install or upgrade automatically.
  Remote charts must be pinned with --chart-version. 'latest' is never used,
  so that today's install and next month's install are the same.
  Helm 3 and Helm 4: '--rollback-on-failure' is called '--atomic' in Helm 3;
  the scripts choose the right flag.
  CRDs: Helm installs CRDs from a chart's crds/ folder only on the first
  install. It never upgrades or deletes them.
  Passwords do not belong in --set or in values files. Create a Secret first
  and point the chart at it.
  If Helm reports 'invalid ownership metadata', an object with that name
  already exists and belongs to something else. See check-helm-errors.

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
  upgrade-helm-chart, validate-helm-chart, diff-helm-release,
  get-helm-release-status, uninstall-helm-release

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
Initialize-Tk @{ Name = 'install-helm-chart'; Purpose = 'Install a chart as a release (or upgrade it when it already exists), pinned and with a wait.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'set' 'multi' '' 'kv' 0 'Override one value, KEY=VALUE (repeatable; never use it for passwords - they would show in the process list)'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'rollback-on-failure' 'flag' '' '' 0 'Undo the release automatically when the install or upgrade fails'
Add-TkArg 'skip-crds' 'flag' '' '' 0 'Do not install the chart''s CRDs'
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
    $a = @("$($Opt['release'])", "$($Opt['chart'])", "$(Get-TkVal 'NS')", "$($Opt['chart-version'])")
    foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
    if ($Opt['skip-crds']) { $a += '--skip-crds' }
    if ($Opt['no-hooks']) { $a += '--no-hooks' }
    if ($Opt['dependency-update']) { $a += '--dependency-update' }
    Invoke-TkHelmInstall $a
}

Start-Tk { Invoke-Main }
