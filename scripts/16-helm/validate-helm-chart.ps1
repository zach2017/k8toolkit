# =============================================================================
# validate-helm-chart.ps1 - Lint a chart, render it and ask the API server to validate the result (server-side dry run).
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : .\validate-helm-chart.ps1 --help   (or validate-helm-chart.bat /?)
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
  validate-helm-chart  (version 1.0.0, category 16-helm)

PURPOSE
  Lint a chart, render it and ask the API server to validate the result
  (server-side dry run).

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script checks the
  Helm releases against the rules before anything is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-helm-chart.sh --release VALUE --chart VALUE [OPTIONS]
  Windows       validate-helm-chart.bat --release VALUE --chart VALUE [OPTIONS]
  PowerShell    .\validate-helm-chart.ps1 --release VALUE --chart VALUE [OPTIONS]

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
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./validate-helm-chart.sh --namespace demo --release grocery-api --chart ./helm/java-application --values ./helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    ./validate-helm-chart.sh --namespace keycloak --release keycloak --chart ./helm/keycloak --output json
  Windows
    validate-helm-chart.bat --namespace demo --release grocery-api --chart .\helm/java-application --values .\helm/java-application/values-kind.yaml --set image.repository=localhost:5001/java-api-server --set image.tag=1.0.0
    validate-helm-chart.bat --namespace keycloak --release keycloak --chart .\helm/keycloak --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm lint <chart> [--values=<_>] [--set=<_>]
  helm template <release> <chart> --namespace=<ns> [--version=<chart-version>] [--values=<_>]
  [--set=<_>] --output-dir=<tmp>/rendered
  kubectl apply --dry-run=server --recursive -f <tmp>/rendered

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Step 3 needs a reachable cluster. Without one it is reported as UNKNOWN
  and steps 1 and 2 still count.
  Helm hooks and tests are rendered and validated too.
  Remote charts must be pinned with --chart-version. 'latest' is never used,
  so that today's install and next month's install are the same.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  create (dry run) on every kind the chart contains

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
  lint-helm-chart, template-helm-chart, diff-helm-release,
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
Initialize-Tk @{ Name = 'validate-helm-chart'; Purpose = 'Lint a chart, render it and ask the API server to validate the result (server-side dry run).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'chart' 'value' '' 'str' 1 'Chart: a local folder or .tgz file, REPO/NAME, or an oci:// address'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Chart version (required for remote charts)'
Add-TkArg 'values' 'multi' '' 'file' 0 'Values file (repeatable)'
Add-TkArg 'set' 'multi' '' 'kv' 0 'Override one value, KEY=VALUE (repeatable; never use it for passwords - they would show in the process list)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkReport @('Helm chart validation')
    Invoke-TkField @('Chart', "$($Opt['chart']) $($Opt['chart-version'])")
    Invoke-TkField @('Release', "$($Opt['release'])")
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    if ((Test-TkOk @('fn', 'tk_path_exists', "$($Opt['chart'])"))) {
        $a = @('1. helm lint passes', 'ok', '', '8', 'The chart has errors. The lint output names the file and line.', 'lint-helm-chart', 'x', 'helm', 'lint', "$($Opt['chart'])")
        foreach ($i in (Get-TkItems $Opt['values'])) { $a += "--values=$($i)" }
        foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
        Invoke-TkCheck $a
    } else {
        Invoke-TkSkip @('1. helm lint', 'lint works on local charts only')
    }
    $a = @('2. The templates render with these values', 'ok', '', '8', 'Helm could not render the chart. Typical reasons: a value fails values.schema.json, a required value is missing, or a template has a syntax error.', 'template-helm-chart get-helm-default-values', 'x', 'helm', 'template', "$($Opt['release'])", "$($Opt['chart'])", "--namespace=$(Get-TkVal 'NS')")
    if ($Opt['chart-version']) { $a += "--version=$($Opt['chart-version'])" }
    foreach ($i in (Get-TkItems $Opt['values'])) { $a += "--values=$($i)" }
    foreach ($i in (Get-TkItems $Opt['set'])) { $a += "--set=$($i)" }
    $a += "--output-dir=$(Get-TkVal 'TMP')/rendered"
    Invoke-TkCheck $a
    Invoke-TkCheck @('3. The API server accepts every rendered object (nothing is changed)', 'ok', '', '8', 'The cluster rejected at least one object. Typical reasons: a CRD is not installed, an API version this cluster does not serve, a field is invalid, or Pod Security refuses the pod.', 'get-cluster-crds get-cluster-api-versions check-pod-security-standards', 'kn', 'apply', '--dry-run=server', '--recursive', '-f', "$(Get-TkVal 'TMP')/rendered")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
