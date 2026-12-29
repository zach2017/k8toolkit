# =============================================================================
# import-image-archives.ps1 - Load image archives (.tar files) into this computer's Docker - the first step inside the restricted network.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\import-image-archives.ps1 --help   (or import-image-archives.bat /?)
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
  import-image-archives  (version 1.0.0, category 47-airgap)

PURPOSE
  Load image archives (.tar files) into this computer's Docker - the first
  step inside the restricted network.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script loads
  saved offline artifacts into the target system.

WHEN TO USE
  - Moving configuration between environments.

USAGE
  Linux/macOS   ./import-image-archives.sh [OPTIONS]
  Windows       import-image-archives.bat [OPTIONS]
  PowerShell    .\import-image-archives.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --input-dir VALUE     Folder with the image archives [default:
                        ./offline-bundle/images]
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
    ./import-image-archives.sh --dry-run
    ./import-image-archives.sh
    ./import-image-archives.sh --input-dir /media/usb/images
  Windows
    import-image-archives.bat --dry-run
    import-image-archives.bat
    import-image-archives.bat --input-dir /media/usb/images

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
  The checksums are verified before anything is loaded.
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.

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
  export-image-archives, validate-offline-bundle, mirror-container-images,
  load-image-archive-into-kind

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
Initialize-Tk @{ Name = 'import-image-archives'; Purpose = 'Load image archives (.tar files) into this computer''s Docker - the first step inside the restricted network.'; Deps = 'docker' } $TkHelp
Add-TkArg 'input-dir' 'value' './offline-bundle/images' 'dir' 0 'Folder with the image archives'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ((Test-TkOk @('fn', 'tk_path_exists', "$($Opt['input-dir'])/SHA256SUMS"))) {
        $Opt['problems'] = Get-TkValue @('fn', 'tk_airgap_problems', "$($Opt['input-dir'])")
        if ($Opt['problems']) {
            Invoke-TkSay @("$($Opt['problems'])")
            Invoke-TkFail @('8', "The archives in $($Opt['input-dir']) do not match SHA256SUMS. They were changed or damaged on the way; nothing was loaded.")
        }
        Invoke-TkNote @('Checksums verified.')
    } else {
        Invoke-TkWarn @("No SHA256SUMS file in $($Opt['input-dir']): the archives cannot be verified.")
    }
    Invoke-TkAirgapImages @('load', "$($Opt['input-dir'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('Next: mirror-container-images --registry REGISTRY (push to the internal registry), or for Kind: load-image-archive-into-kind.')
    }
}

Start-Tk { Invoke-Main }
