# =============================================================================
# diff-helm-release.ps1 - Show what an install or upgrade would change in the cluster, without changing anything.
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : .\diff-helm-release.ps1 --help   (or diff-helm-release.bat /?)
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
  diff-helm-release  (version 1.0.0, category 16-helm)

PURPOSE
  Show what an install or upgrade would change in the cluster, without
  changing anything.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script compares what
  is running with what you are about to apply and shows the differences.

WHEN TO USE
  - Before an upgrade, to see exactly what will change.

USAGE
  Linux/macOS   ./diff-helm-release.sh --release VALUE --chart VALUE [OPTIONS]
  Windows       diff-helm-release.bat --release VALUE --chart VALUE [OPTIONS]
  PowerShell    .\diff-helm-release.ps1 --release VALUE --chart VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name
  --chart VALUE         Chart: a local folder or .tgz file, REPO/NAME, or an
                        oci:// address

OPTIONAL ARGUMENTS
  --chart-version VALUE Chart version (required for remote charts)
  --values VALUE        Values file (repeatable)
  --set VALUE           Override one value, KEY=VALUE (repeatable; never use
                        it for passwords - they would show in the process
                        list)
  --include-crds        Also compare the chart's CRDs
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
  --output-file VALUE   Save the result to this file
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
    ./diff-helm-release.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    ./diff-helm-release.sh --namespace demo --release grocery-api --chart ./helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1
  Windows
    diff-helm-release.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    diff-helm-release.bat --namespace demo --release grocery-api --chart .\helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.1

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>]
  [--set=<_>] --no-hooks [--include-crds]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The chart is rendered on this computer and compared with the live objects
  by 'kubectl diff' (a server-side dry run). kubectl hides Secret values in
  the diff.
  Objects that the new chart no longer contains are NOT shown as removed;
  Helm deletes those during the upgrade.
  Hooks are left out of the comparison.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get and patch (dry run) on every kind the chart contains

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

RELATED SCRIPTS
  upgrade-helm-chart, template-helm-chart, validate-helm-chart,
  get-helm-release-manifest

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
Initialize-Tk @{ Name = 'diff-helm-release'; Purpose = 'Show what an install or upgrade would change in the cluster, without changing anything.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'values' 'multi' '' 'file' 0 'Values file (repeatable)'
Add-TkArg 'set' 'multi' '' 'kv' 0 'Override one value, KEY=VALUE (repeatable; never use it for passwords - they would show in the process list)'
Add-TkArg 'include-crds' 'flag' '' '' 0 'Also compare the chart''s CRDs'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['chart-version']) {
        if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['chart'])"))) {
            Invoke-TkFail @('2', 'Remote charts must be pinned: add --chart-version VERSION.')
        }
    }
    $a = @("$(Get-TkVal 'TMP')/rendered.yaml", 'x', 'helm', 'template', "$($Opt['release'])", "$($Opt['chart'])", "--namespace=$(Get-TkVal 'NS')")
    if ($Opt['chart-version']) { $a += "--version=$($Opt['chart-version'])" }
    foreach ($i in (Get-TkItems $Opt['values'])) { $a += "--values=$($i)" }
    foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
    $a += '--no-hooks'
    if ($Opt['include-crds']) { $a += '--include-crds' }
    Invoke-TkWriteTo $a
    Invoke-TkKdiff @("$(Get-TkVal 'TMP')/rendered.yaml")
}

Start-Tk { Invoke-Main }
