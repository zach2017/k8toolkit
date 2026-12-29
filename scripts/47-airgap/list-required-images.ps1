# =============================================================================
# list-required-images.ps1 - List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\list-required-images.ps1 --help   (or list-required-images.bat /?)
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
  list-required-images  (version 1.0.0, category 47-airgap)

PURPOSE
  List the container images an installation needs - the pinned ones and,
  with --chart-dir, the images inside downloaded charts.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script lists
  the offline artifacts that exist right now.

WHEN TO USE
  - You want an overview of the offline artifacts.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-required-images.sh [OPTIONS]
  Windows       list-required-images.bat [OPTIONS]
  PowerShell    .\list-required-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --chart-dir VALUE     Folder with downloaded chart archives; their default
                        images are listed too (needs helm)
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
    ./list-required-images.sh
    ./list-required-images.sh --output csv --output-file ./output/required-images.csv
    ./list-required-images.sh --chart-dir ./offline-bundle/charts
  Windows
    list-required-images.bat
    list-required-images.bat --output csv --output-file .\output/required-images.csv
    list-required-images.bat --chart-dir .\offline-bundle/charts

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
  The list comes from config/versions.yaml: images the toolkit pins itself
  (applications' base images, Keycloak, PostgreSQL, helper images). Images
  INSIDE third-party charts (Istio, KEDA, monitoring) are listed with
  --chart-dir after download-required-charts.
  Charts that only render images with special values (operators that start
  other images at run time, such as Strimzi or the Prometheus operator) need
  their own documentation for the full list.
  The Java application images are built by you (build-java-docker-image) and
  are not in this list.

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
  download-required-images, export-image-archives, mirror-container-images,
  list-required-charts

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
Initialize-Tk @{ Name = 'list-required-images'; Purpose = 'List the container images an installation needs - the pinned ones and, with --chart-dir, the images inside downloaded charts.'; Deps = '' } $TkHelp
Add-TkArg 'chart-dir' 'value' '' 'dir' 0 'Folder with downloaded chart archives; their default images are listed too (needs helm)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['chart-dir']) {
        Invoke-TkSay @("Images inside the charts in $($Opt['chart-dir']) (rendered with the charts' default values):")
        $Opt['charts'] = Get-TkValue @('fn', 'tk_dir_files', "$($Opt['chart-dir'])", '*.tgz')
        foreach ($i in (Get-TkItems $Opt['charts'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            Invoke-TkSay @("--- $($i)")
            Invoke-TkPrint @('fn', 'tk_chart_images', "$($Opt['chart-dir'])/$($i)")
        }
        Invoke-TkSay @('Images pinned by the toolkit:')
    }
    Invoke-TkTable @('USED BY,IMAGE', 'fn', 'tk_versions_table', 'images')
}

Start-Tk { Invoke-Main }
