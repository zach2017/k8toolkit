# =============================================================================
# get-tool-versions.ps1 - List every tool the toolkit can use, with installed version, minimum version and status.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\get-tool-versions.ps1 --help   (or get-tool-versions.bat /?)
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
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
  get-tool-versions  (version 1.0.0, category 00-prerequisites)

PURPOSE
  List every tool the toolkit can use, with installed version, minimum
  version and status.

SIMPLE EXPLANATION
  Before a grocery store can open, the lights, the tills and the scales must
  work. Prerequisites are the tools this toolkit needs before it can do
  anything. This script reads the current required tools and shows them, so
  you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current required tools.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-tool-versions.sh [OPTIONS]
  Windows       get-tool-versions.bat [OPTIONS]
  PowerShell    .\get-tool-versions.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --only VALUE          Show 'all', 'required', or one tool name [default:
                        all]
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
    ./get-tool-versions.sh
    ./get-tool-versions.sh --output json
    ./get-tool-versions.sh --only required
    ./get-tool-versions.sh --output json --output-file ./output/tools.json
  Windows
    get-tool-versions.bat
    get-tool-versions.bat --output json
    get-tool-versions.bat --only required
    get-tool-versions.bat --output json --output-file .\output/tools.json

EXPECTED OUTPUT
  One row per tool. STATUS is OK, TOO-OLD, MISSING (required tool absent) or
  NOT-INSTALLED (optional tool absent).

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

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
  check-prerequisites, generate-prerequisite-report, install-local-tool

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
'@
Initialize-Tk @{ Name = 'get-tool-versions'; Purpose = 'List every tool the toolkit can use, with installed version, minimum version and status.'; Deps = '' } $TkHelp
Add-TkArg 'only' 'value' 'all' 'str' 0 'Show ''all'', ''required'', or one tool name'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('TOOL,NEED,INSTALLED,MINIMUM,STATUS,USED-FOR,PATH', 'fn', 'tk_tools_table', "$($Opt['only'])")
}

Start-Tk { Invoke-Main }
