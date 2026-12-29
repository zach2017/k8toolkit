# =============================================================================
# run-unit-tests.ps1 - Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\run-unit-tests.ps1 --help   (or run-unit-tests.bat /?)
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
  run-unit-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Check the toolkit's own files - syntax, ShellCheck, PSScriptAnalyzer,
  library tests with mocked kubectl, helm, docker and az - without a
  cluster.

SIMPLE EXPLANATION
  Before a school play the teacher checks the costumes, the lights and the
  script - without an audience. Unit tests check the toolkit's own parts the
  same way: no cluster needed, nothing can break.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-unit-tests.sh [OPTIONS]
  Windows       run-unit-tests.bat [OPTIONS]
  PowerShell    .\run-unit-tests.ps1 [OPTIONS]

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
    ./run-unit-tests.sh
  Windows
    run-unit-tests.bat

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
  Tools that are not installed give NOT RUN, with the name of the missing
  tool. Nothing is installed for you.
  The Bash version runs the Bash checks (ShellCheck, Bats); the PowerShell
  version shows them as N/A. The .bat tests are N/A outside Windows. Run
  both versions to cover everything.
  The PowerShell tests use Pester when it is installed and a small built-in
  runner otherwise.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: shellcheck, bats, pwsh.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  run-helm-tests, run-cross-platform-tests, run-all-tests,
  generate-test-report, validate-script-index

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
Initialize-Tk @{ Name = 'run-unit-tests'; Purpose = 'Check the toolkit''s own files - syntax, ShellCheck, PSScriptAnalyzer, library tests with mocked kubectl, helm, docker and az - without a cluster.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkSuiteBegin @('unit', 'Unit tests - the toolkit''s own files (no cluster needed)')
    Invoke-TkSuiteKit @('bash-syntax', 'Bash syntax of every .sh file')
    Invoke-TkSuiteKit @('powershell-syntax', 'PowerShell syntax of every .ps1 file')
    Invoke-TkSuiteKit @('shellcheck', 'ShellCheck finds no problems')
    Invoke-TkSuiteKit @('psscriptanalyzer', 'PSScriptAnalyzer finds no problems')
    Invoke-TkSuiteKit @('bats', 'Bash tests with mocked kubectl, helm, docker and az (Bats)')
    Invoke-TkSuiteKit @('pester', 'PowerShell tests with mocked kubectl (Pester)')
    Invoke-TkSuiteKit @('batch', 'Batch wrappers forward arguments and exit codes (Windows)')
    Invoke-TkSuiteKit @('catalog-files', 'Every script exists as .sh, .ps1 and .bat and is in the catalog')
    Invoke-TkSuiteKit @('no-private-keys', 'No private key is stored in the project files')
    Invoke-TkSuiteKit @('no-latest-tags', 'No image uses the unpinned tag latest')
    Invoke-TkSuiteEnd @()
}

Start-Tk { Invoke-Main }
