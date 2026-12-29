# =============================================================================
# download-required-images.ps1 - Pull every pinned container image to this computer's Docker (run where the internet is reachable).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\download-required-images.ps1 --help   (or download-required-images.bat /?)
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
  download-required-images  (version 1.0.0, category 47-airgap)

PURPOSE
  Pull every pinned container image to this computer's Docker (run where the
  internet is reachable).

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  downloads the offline artifacts to this computer.

WHEN TO USE
  - You are preparing an offline bundle.
  - You want to inspect something before installing it.

USAGE
  Linux/macOS   ./download-required-images.sh [OPTIONS]
  Windows       download-required-images.bat [OPTIONS]
  PowerShell    .\download-required-images.ps1 [OPTIONS]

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
    ./download-required-images.sh --dry-run
    ./download-required-images.sh
  Windows
    download-required-images.bat --dry-run
    download-required-images.bat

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
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.
  Images are pulled for the architecture of this computer. For another
  architecture pull with docker pull --platform, or build a
  multi-architecture mirror with your registry's tools.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  list-required-images, export-image-archives, mirror-container-images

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
Initialize-Tk @{ Name = 'download-required-images'; Purpose = 'Pull every pinned container image to this computer''s Docker (run where the internet is reachable).'; Deps = 'docker' } $TkHelp
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkAirgapImages @('pull')
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: export-image-archives (files for transport) or mirror-container-images (push to the internal registry).')
    }
}

Start-Tk { Invoke-Main }
