# =============================================================================
# list-images.ps1 - Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : local (no cluster change)
# Help      : .\list-images.ps1 --help   (or list-images.bat /?)
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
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
  list-images  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Show the global image list - every service with its current and previous
  version, and every image and chart version the platform is pinned to.

SIMPLE EXPLANATION
  The image list is the stock book of the store: one line per product, with
  the version that stands on the shelf now and the one that stood there
  before. This script reads the stock book aloud. It does not look at the
  shelves - compare-images does that.

WHEN TO USE
  - You want to know which version of each service is in use.
  - You plan an upgrade and need the name of the entry and the script that
    upgrades it.
  - You need the list as a file for a change record (--output markdown, csv
    or json).

USAGE
  Linux/macOS   ./list-images.sh [OPTIONS]
  Windows       list-images.bat [OPTIONS]
  PowerShell    .\list-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --kind VALUE          Show one kind only
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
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
    ./list-images.sh
    ./list-images.sh --kind application
    ./list-images.sh --output markdown --output-file ./output/images.md
    ./list-images.sh --output json
  Windows
    list-images.bat
    list-images.bat --kind application
    list-images.bat --output markdown --output-file .\output/images.md
    list-images.bat --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  No tool is started. The script reads config/images.yaml (or --image-list) and
  config/versions.yaml.

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  KIND application: your services, from config/images.yaml - the one place
  where their version is written. upgrade-image changes it.
  KIND platform, helper, base: images pinned in config/versions.yaml
  (Keycloak, PostgreSQL, test pods, Java base images).
  KIND chart: components whose images are chosen by a Helm chart (Istio,
  KEDA, Prometheus and others). The chart version is the pin;
  get-running-images shows the images that result.
  The column UPGRADE WITH names the script that moves the entry to a new
  version.
  The image column shows the registry of the profile in front of names
  without a registry (REGISTRY_HOST).

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).

REQUIRED PERMISSIONS
  None in the cluster. Reads config/images.yaml and config/versions.yaml.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  compare-images, get-running-images, upgrade-image, set-image-version,
  list-required-images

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
  docs/46-Image-List-and-Upgrades.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
============================================================
'@
Initialize-Tk @{ Name = 'list-images'; Purpose = 'Show the global image list - every service with its current and previous version, and every image and chart version the platform is pinned to.'; Deps = '' } $TkHelp
Add-TkArg 'kind' 'value' '' 'enum:application,platform,helper,base,chart' 0 'Show one kind only'
Add-TkArg 'image-list' 'value' '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html' 0 'Output format: table, text, json, yaml, csv, markdown, html (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkTable @('SERVICE,KIND,IMAGE,VERSION,PREVIOUS,SET IN,UPGRADE WITH', 'fn', 'tk_images_rows', "$($Opt['kind'])")
}

Start-Tk { Invoke-Main }
