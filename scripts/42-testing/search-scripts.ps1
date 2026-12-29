# =============================================================================
# search-scripts.ps1 - Find scripts by words in their name or purpose.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\search-scripts.ps1 --help   (or search-scripts.bat /?)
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
  search-scripts  (version 1.0.0, category 42-testing)

PURPOSE
  Find scripts by words in their name or purpose.

SIMPLE EXPLANATION
  Tests are like the opening checklist: try every till and every door before
  customers arrive. This script looks through the tests for the text you
  give it.

WHEN TO USE
  - You know what you are looking for but not where it is.

USAGE
  Linux/macOS   ./search-scripts.sh --text VALUE [OPTIONS]
  Windows       search-scripts.bat --text VALUE [OPTIONS]
  PowerShell    .\search-scripts.ps1 --text VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --text VALUE          Words to look for; every word must occur (upper and
                        lower case are the same)

OPTIONAL ARGUMENTS
  --category VALUE      Only this category: the folder (07-pods), its number
                        (07) or its name (pods)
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
    ./search-scripts.sh --text certificate
    ./search-scripts.sh --text "client secret"
    ./search-scripts.sh --text restart --category deployments
  Windows
    search-scripts.bat --text certificate
    search-scripts.bat --text "client secret"
    search-scripts.bat --text restart --category deployments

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
  Looks in the script name and in the one-line purpose.
  No result: try one shorter word, or open SCRIPT-INDEX.html and use its
  search box.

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
  list-scripts, get-script-help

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
Initialize-Tk @{ Name = 'search-scripts'; Purpose = 'Find scripts by words in their name or purpose.'; Deps = '' } $TkHelp
Add-TkArg 'text' 'value' '' 'str' 1 'Words to look for; every word must occur (upper and lower case are the same)'
Add-TkArg 'category' 'value' '' 'str' 0 'Only this category: the folder (07-pods), its number (07) or its name (pods)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('SCRIPT,CATEGORY,OPERATION,PURPOSE', 'fn', 'tk_script_rows', "$($Opt['category'])", "$($Opt['text'])")
}

Start-Tk { Invoke-Main }
