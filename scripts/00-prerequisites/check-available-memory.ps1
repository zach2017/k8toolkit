# =============================================================================
# check-available-memory.ps1 - Check that this computer has enough free memory for local clusters and Java builds.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-available-memory.ps1 --help   (or check-available-memory.bat /?)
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
  check-available-memory  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that this computer has enough free memory for local clusters and
  Java builds.

SIMPLE EXPLANATION
  Before a grocery store can open, the lights, the tills and the scales must
  work. Prerequisites are the tools this toolkit needs before it can do
  anything. This script inspects the required tools and tells you PASS or
  FAIL for each thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-available-memory.sh [OPTIONS]
  Windows       check-available-memory.bat [OPTIONS]
  PowerShell    .\check-available-memory.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --minimum-mb VALUE    Free memory required, in MB [default: 4096]
  --fail-on-warning     Return exit code 20 when warnings are found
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
    ./check-available-memory.sh
    ./check-available-memory.sh --output json
  Windows
    check-available-memory.bat
    check-available-memory.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  On Docker Desktop the cluster only gets the memory assigned to the Docker
  VM (Settings > Resources).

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
  check-available-disk, get-cluster-capacity, check-prerequisites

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
Initialize-Tk @{ Name = 'check-available-memory'; Purpose = 'Check that this computer has enough free memory for local clusters and Java builds.'; Deps = '' } $TkHelp
Add-TkArg 'minimum-mb' 'value' '4096' 'posint' 0 'Free memory required, in MB'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Available memory check')
    Invoke-TkShow @('Total memory (MB)', 'fn', 'tk_mem_total_mb')
    Invoke-TkShow @('Available memory (MB)', 'fn', 'tk_mem_available_mb')
    Invoke-TkCheck @("At least $($Opt['minimum-mb']) MB is available", 'ge', "$($Opt['minimum-mb'])", '15', 'Not enough free memory. Close other programs, or give Docker Desktop / the Kind nodes more memory. The complete demonstration needs about 8 GB.', 'get-docker-status check-available-disk', 'fn', 'tk_mem_available_mb')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
