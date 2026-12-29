# =============================================================================
# run-cross-platform-tests.ps1 - Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\run-cross-platform-tests.ps1 --help   (or run-cross-platform-tests.bat /?)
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
  run-cross-platform-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Check that every script prints complete help without a cluster and that
  the Bash and PowerShell versions agree.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script runs a sequence of steps.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-cross-platform-tests.sh [OPTIONS]
  Windows       run-cross-platform-tests.bat [OPTIONS]
  PowerShell    .\run-cross-platform-tests.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --category VALUE      Only this category: the folder (07-pods), its number
                        (07) or its name (pods)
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
    ./run-cross-platform-tests.sh --category 07-pods
    ./run-cross-platform-tests.sh
  Windows
    run-cross-platform-tests.bat --category 07-pods
    run-cross-platform-tests.bat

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
  Without --category about 1000 scripts are started twice; that takes
  several minutes.
  Behaviour beyond help (exit codes, wrong arguments, unreachable cluster,
  paths with spaces, JSON output) is tested by run-unit-tests in both
  shells.
  Comparing the real output of both shells against a test cluster:
  tests/parity/smoke.sh (see tests/README.md).

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: pwsh, python3.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  validate-script-help, validate-script-parity, validate-script-index,
  run-unit-tests, run-all-tests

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
Initialize-Tk @{ Name = 'run-cross-platform-tests'; Purpose = 'Check that every script prints complete help without a cluster and that the Bash and PowerShell versions agree.'; Deps = '' } $TkHelp
Add-TkArg 'category' 'value' '' 'str' 0 'Only this category: the folder (07-pods), its number (07) or its name (pods)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkSuiteBegin @('cross-platform', 'Cross-platform tests (no cluster needed)')
    Invoke-TkSuiteKit @('catalog-files', 'Every script exists as .sh, .ps1 and .bat and is in the catalog')
    Invoke-TkSuiteKit @('help', 'Every script prints complete help without a cluster or credentials', "$($Opt['category'])")
    Invoke-TkSuiteKit @('help-parity', 'Bash and PowerShell print the same help', "$($Opt['category'])")
    Invoke-TkSuiteKit @('catalog', 'Scripts and catalog match the registry they are generated from')
    Invoke-TkSuiteEnd @()
}

Start-Tk { Invoke-Main }
