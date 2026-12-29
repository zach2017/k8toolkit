# =============================================================================
# generate-script-index.ps1 - Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\generate-script-index.ps1 --help   (or generate-script-index.bat /?)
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
  generate-script-index  (version 1.0.0, category 42-testing)

PURPOSE
  Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json,
  .csv) from the registry.

SIMPLE EXPLANATION
  The class list is printed from the school's register. When a pupil joins,
  you change the register and print the list again - you do not write on the
  printed list.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-script-index.sh [OPTIONS]
  Windows       generate-script-index.bat [OPTIONS]
  PowerShell    .\generate-script-index.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --dry-run             Preview the change without applying it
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
    ./generate-script-index.sh --dry-run
    ./generate-script-index.sh
  Windows
    generate-script-index.bat --dry-run
    generate-script-index.bat

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  python3 <root>/tools/generate.py --check
  python3 <root>/tools/generate.py

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Scripts are generated: change registry/*.yaml (see tools/README.md), then
  run this. Changes made directly in scripts/ are overwritten.
  Needs Python 3 with the package PyYAML. Only this script needs Python;
  using the toolkit does not.

REQUIRED DEPENDENCIES
  python3

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): python3 not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  validate-script-index, list-scripts, run-cross-platform-tests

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
Initialize-Tk @{ Name = 'generate-script-index'; Purpose = 'Regenerate the scripts and the catalog (SCRIPT-INDEX.md, .html, .json, .csv) from the registry.'; Deps = 'python3' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['dry-run']) {
        Invoke-TkSay @('PREVIEW ONLY: comparing the generated files with the registry; nothing is written.')
        Invoke-TkExec @('python3', "$(Get-TkVal 'ROOT')/tools/generate.py", '--check')
    } else {
        Invoke-TkExec @('python3', "$(Get-TkVal 'ROOT')/tools/generate.py")
        Invoke-TkNote @('Wrote the scripts in scripts/, lib/common/script-map.tsv and SCRIPT-INDEX.md, .html, .json and .csv.')
    }
}

Start-Tk { Invoke-Main }
