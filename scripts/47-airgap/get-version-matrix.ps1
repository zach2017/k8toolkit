# =============================================================================
# get-version-matrix.ps1 - Show the pinned version of every component the toolkit installs or uses.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\get-version-matrix.ps1 --help   (or get-version-matrix.bat /?)
#
# Generated from registry/47-airgap.yaml by tools/generate.py.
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
  get-version-matrix  (version 1.0.0, category 47-airgap)

PURPOSE
  Show the pinned version of every component the toolkit installs or uses.

SIMPLE EXPLANATION
  A recipe lists exact amounts: 200 grams of flour, not 'some flour'. This
  table is the exact list of ingredients of the platform: which version of
  every part is installed. Nothing uses 'latest'.

WHEN TO USE
  - You want to see the current offline artifacts.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-version-matrix.sh [OPTIONS]
  Windows       get-version-matrix.bat [OPTIONS]
  PowerShell    .\get-version-matrix.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./get-version-matrix.sh
    ./get-version-matrix.sh --output markdown
    ./get-version-matrix.sh --output csv --output-file ./output/versions.csv
  Windows
    get-version-matrix.bat
    get-version-matrix.bat --output markdown
    get-version-matrix.bat --output csv --output-file .\output/versions.csv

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
  Source: config/versions.yaml. Where every version was verified is written
  in VERSION-MATRIX.md.
  To change a version edit config/versions.yaml, then run
  check-version-compatibility.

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
  check-version-compatibility, list-required-charts, list-required-images,
  get-tool-versions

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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
'@
Initialize-Tk @{ Name = 'get-version-matrix'; Purpose = 'Show the pinned version of every component the toolkit installs or uses.'; Deps = '' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('COMPONENT,VERSION,NOTE', 'fn', 'tk_versions_table', 'all')
}

Start-Tk { Invoke-Main }
