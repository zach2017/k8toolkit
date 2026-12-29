# =============================================================================
# list-scripts.ps1 - List the scripts of the toolkit with their purpose - all of them or one category.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : local (no cluster change)
# Help      : .\list-scripts.ps1 --help   (or list-scripts.bat /?)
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
  list-scripts  (version 1.0.0, category 42-testing)

PURPOSE
  List the scripts of the toolkit with their purpose - all of them or one
  category.

SIMPLE EXPLANATION
  The index at the back of a cookbook: every recipe with one line about what
  it makes, grouped by chapter.

WHEN TO USE
  - You want an overview of the tests.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-scripts.sh [OPTIONS]
  Windows       list-scripts.bat [OPTIONS]
  PowerShell    .\list-scripts.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./list-scripts.sh --category pods
    ./list-scripts.sh --category 24
    ./list-scripts.sh --output csv --output-file ./output/scripts.csv
  Windows
    list-scripts.bat --category pods
    list-scripts.bat --category 24
    list-scripts.bat --output csv --output-file .\output/scripts.csv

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
  OPERATION: read (only looks), change (creates or changes something),
  destroy (deletes; asks first), local (works on this computer only).
  The same catalog as a searchable page that works offline:
  SCRIPT-INDEX.html.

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
  search-scripts, get-script-help, generate-script-index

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
Initialize-Tk @{ Name = 'list-scripts'; Purpose = 'List the scripts of the toolkit with their purpose - all of them or one category.'; Deps = '' } $TkHelp
Add-TkArg 'category' 'value' '' 'str' 0 'Only this category: the folder (07-pods), its number (07) or its name (pods)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('SCRIPT,CATEGORY,OPERATION,PURPOSE', 'fn', 'tk_script_rows', "$($Opt['category'])")
}

Start-Tk { Invoke-Main }
