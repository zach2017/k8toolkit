# =============================================================================
# generate-test-report.ps1 - Print the recorded test results - one line per suite, or with --details one line per test.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\generate-test-report.ps1 --help   (or generate-test-report.bat /?)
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
  generate-test-report  (version 1.0.0, category 42-testing)

PURPOSE
  Print the recorded test results - one line per suite, or with --details
  one line per test.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script collects information about the tests and
  writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-test-report.sh [OPTIONS]
  Windows       generate-test-report.bat [OPTIONS]
  PowerShell    .\generate-test-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --details             List every test instead of one line per suite
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html (default: profile value, else table)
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
    ./generate-test-report.sh
    ./generate-test-report.sh --details
    ./generate-test-report.sh --details --output markdown --output-file ./reports/test-report.md
    ./generate-test-report.sh --output json
  Windows
    generate-test-report.bat
    generate-test-report.bat --details
    generate-test-report.bat --details --output markdown --output-file .\reports/test-report.md
    generate-test-report.bat --output json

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
  The report shows what the run-*-tests scripts recorded in
  output/test-results/ on THIS computer. An empty report means no suite has
  run yet.
  INCOMPLETE and NOT RUN mean 'could not be tested here', never 'works'.
  What was tested before delivery, and what could not be tested, is written
  in TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  run-all-tests, run-unit-tests, generate-security-report,
  generate-sso-report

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
Initialize-Tk @{ Name = 'generate-test-report'; Purpose = 'Print the recorded test results - one line per suite, or with --details one line per test.'; Deps = '' } $TkHelp
Add-TkArg 'details' 'flag' '' '' 0 'List every test instead of one line per suite'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['details']) {
        Invoke-TkTable @('SUITE,TEST,RESULT,DETAIL', 'fn', 'tk_test_rows')
    } else {
        Invoke-TkTable @('SUITE,RESULT,TESTS,PASSED,WARNINGS,FAILED,NOT RUN,N/A,FINISHED', 'fn', 'tk_test_summary_rows')
    }
}

Start-Tk { Invoke-Main }
