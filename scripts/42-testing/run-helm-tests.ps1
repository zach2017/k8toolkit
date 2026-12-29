# =============================================================================
# run-helm-tests.ps1 - Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\run-helm-tests.ps1 --help   (or run-helm-tests.bat /?)
#
# Generated from registry/42-testing.yaml by tools/generate.py.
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
  run-helm-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Check every Helm chart of the toolkit - lint, rendering with default and
  example values, unit tests, schema validation - without a cluster.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script runs a sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-helm-tests.sh [OPTIONS]
  Windows       run-helm-tests.bat [OPTIONS]
  PowerShell    .\run-helm-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./run-helm-tests.sh
  Windows
    run-helm-tests.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).
  Unit tests need the helm-unittest plugin, schema validation needs
  kubeconform; without them those two tests are NOT RUN.
  Validation that knows the custom resources of YOUR cluster (Istio, KEDA
  ...): run a deploy script with --dry-run, or validate-helm-chart. Both ask
  the API server.

REQUIRED DEPENDENCIES
  helm

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm not found on PATH.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  lint-helm-chart, validate-helm-chart, run-unit-tests, run-all-tests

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
  docs/37-Testing-Guide.md
  https://www.shellcheck.net/wiki/Home
  https://bats-core.readthedocs.io/en/stable/
  https://pester.dev/docs/quick-start
  https://helm.sh/docs/helm/helm_lint/
============================================================
'@
Initialize-Tk @{ Name = 'run-helm-tests'; Purpose = 'Check every Helm chart of the toolkit - lint, rendering with default and example values, unit tests, schema validation - without a cluster.'; Deps = 'helm' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkSuiteBegin @('helm', 'Helm chart tests (no cluster needed)')
    Invoke-TkSuiteKit @('helm-lint', 'helm lint accepts every chart')
    Invoke-TkSuiteKit @('helm-template', 'Every chart renders with its default and its example values')
    Invoke-TkSuiteKit @('helm-unittest', 'Chart unit tests pass')
    Invoke-TkSuiteKit @('schema', 'Rendered manifests match the Kubernetes schemas (kubeconform)')
    Invoke-TkSuiteKit @('no-latest-tags', 'No image uses the unpinned tag latest')
    Invoke-TkSuiteEnd @()
}

Start-Tk { Invoke-Main }
