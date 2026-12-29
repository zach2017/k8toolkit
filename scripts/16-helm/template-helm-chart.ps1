# =============================================================================
# template-helm-chart.ps1 - Render a chart to plain Kubernetes manifests on this computer, without installing anything.
#
# Category  : 16-helm (Helm)
# Operation : local (no cluster change)
# Help      : .\template-helm-chart.ps1 --help   (or template-helm-chart.bat /?)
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
  template-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Render a chart to plain Kubernetes manifests on this computer, without
  installing anything.

SIMPLE EXPLANATION
  A chart is a recipe with blanks; values fill in the blanks. This script
  bakes nothing - it only shows you the finished recipe card, so you can
  read exactly what Helm would send to the cluster.

WHEN TO USE
  - You want to read the final YAML before installing.

USAGE
  Linux/macOS   ./template-helm-chart.sh --release VALUE --chart VALUE [OPTIONS]
  Windows       template-helm-chart.bat --release VALUE --chart VALUE [OPTIONS]
  PowerShell    .\template-helm-chart.ps1 --release VALUE --chart VALUE [OPTIONS]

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
  --dependency-update   Download the chart's dependencies first (helm
                        dependency update)
  --include-crds        Also render the chart's CRDs
  --show-secrets        Print Secret values instead of hiding them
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
    ./template-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    ./template-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --output-file ./output/rendered.yaml
  Windows
    template-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    template-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0 --output-file .\output/rendered.yaml

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>]
  [--set=<_>] [--dependency-update] [--include-crds]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Values of Secret objects are shown as *** unless --show-secrets is given.
  Use --show-secrets only when you need the real manifest, and protect the
  output.
  Rendering happens offline: charts that ask the cluster questions (lookup,
  Capabilities) can render differently during a real install.
  upgrade-helm-chart --dry-run shows the server-side view.
  Remote charts must be pinned with --chart-version. 'latest' is never used,
  so that today's install and next month's install are the same.

REQUIRED DEPENDENCIES
  helm

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm not found on PATH.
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
  lint-helm-chart, validate-helm-chart, diff-helm-release,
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
Initialize-Tk @{ Name = 'template-helm-chart'; Purpose = 'Render a chart to plain Kubernetes manifests on this computer, without installing anything.'; Deps = 'helm' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'values' 'multi' '' 'file' 0 'Values file (repeatable)'
Add-TkArg 'set' 'multi' '' 'kv' 0 'Override one value, KEY=VALUE (repeatable; never use it for passwords - they would show in the process list)'
Add-TkArg 'dependency-update' 'flag' '' '' 0 'Download the chart''s dependencies first (helm dependency update)'
Add-TkArg 'include-crds' 'flag' '' '' 0 'Also render the chart''s CRDs'
Add-TkArg 'show-secrets' 'flag' '' '' 0 'Print Secret values instead of hiding them'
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
    $a = @('x', 'helm', 'template', "$($Opt['release'])", "$($Opt['chart'])", "--namespace=$(Get-TkVal 'NS')")
    if ($Opt['chart-version']) { $a += "--version=$($Opt['chart-version'])" }
    foreach ($i in (Get-TkItems $Opt['values'])) { $a += "--values=$($i)" }
    foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
    if ($Opt['dependency-update']) { $a += '--dependency-update' }
    if ($Opt['include-crds']) { $a += '--include-crds' }
    Invoke-TkPrintRedacted $a
}

Start-Tk { Invoke-Main }
