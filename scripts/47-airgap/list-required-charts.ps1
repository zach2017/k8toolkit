# =============================================================================
# list-required-charts.ps1 - List the Helm charts (name, version, repository) that an installation needs.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\list-required-charts.ps1 --help   (or list-required-charts.bat /?)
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
  list-required-charts  (version 1.0.0, category 47-airgap)

PURPOSE
  List the Helm charts (name, version, repository) that an installation
  needs.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script lists
  the offline artifacts that exist right now.

WHEN TO USE
  - You want an overview of the offline artifacts.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-required-charts.sh [OPTIONS]
  Windows       list-required-charts.bat [OPTIONS]
  PowerShell    .\list-required-charts.ps1 [OPTIONS]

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
    ./list-required-charts.sh
    ./list-required-charts.sh --output csv --output-file ./output/required-charts.csv
  Windows
    list-required-charts.bat
    list-required-charts.bat --output csv --output-file .\output/required-charts.csv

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
  The charts in helm/ (applications, Keycloak, PostgreSQL, routing,
  security) ship with the toolkit and need no download.
  Optional components (cert-manager, KEDA HTTP add-on, Strimzi ...) are
  included; skip the ones you do not use.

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
  download-required-charts, mirror-helm-charts, list-required-images,
  get-version-matrix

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
Initialize-Tk @{ Name = 'list-required-charts'; Purpose = 'List the Helm charts (name, version, repository) that an installation needs.'; Deps = '' } $TkHelp
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('COMPONENT,CHART,VERSION,REPOSITORY,URL', 'fn', 'tk_versions_table', 'charts')
}

Start-Tk { Invoke-Main }
