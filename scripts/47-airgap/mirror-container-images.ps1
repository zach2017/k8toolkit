# =============================================================================
# mirror-container-images.ps1 - Copy every pinned container image into the internal registry (pull, tag, push).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\mirror-container-images.ps1 --help   (or mirror-container-images.bat /?)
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
  mirror-container-images  (version 1.0.0, category 47-airgap)

PURPOSE
  Copy every pinned container image into the internal registry (pull, tag,
  push).

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  copies the offline artifacts into your own registry or repository.

WHEN TO USE
  - The cluster cannot reach the public Internet.

USAGE
  Linux/macOS   ./mirror-container-images.sh [OPTIONS]
  Windows       mirror-container-images.bat [OPTIONS]
  PowerShell    .\mirror-container-images.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry VALUE      Internal registry (and path), for example
                        registry.internal.example.com/mirror [default:
                        profile REGISTRY_HOST]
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
    ./mirror-container-images.sh --registry registry.internal.example.com/mirror --dry-run
    ./mirror-container-images.sh --registry registry.internal.example.com/mirror
    ./mirror-container-images.sh --registry myregistry.azurecr.io/mirror
  Windows
    mirror-container-images.bat --registry registry.internal.example.com/mirror --dry-run
    mirror-container-images.bat --registry registry.internal.example.com/mirror
    mirror-container-images.bat --registry myregistry.azurecr.io/mirror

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
  Sign in to the registries first (docker login, login-acr). The scripts
  never ask for or store registry passwords.
  --dry-run prints every command without running it.
  A failing item does not stop the others; the script ends with exit code 19
  and lists what failed. Run it again after fixing the cause.
  Names keep their path and tag: quay.io/keycloak/keycloak:26.8.4 becomes
  REGISTRY/keycloak/keycloak:26.8.4. A digest is not carried over (the
  registry computes its own).
  Inside the restricted network the 'pull' finds the images loaded by
  import-image-archives.
  Pushing to a cloud registry may cost storage and transfer fees.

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
  import-image-archives, rewrite-image-references, check-internal-registry,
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
  docs/35-Air-Gapped-Installation.md
  https://helm.sh/docs/topics/registries/
  https://docs.docker.com/reference/cli/docker/image/save/
  https://istio.io/latest/docs/setup/install/helm/
============================================================
'@
Initialize-Tk @{ Name = 'mirror-container-images'; Purpose = 'Copy every pinned container image into the internal registry (pull, tag, push).'; Deps = 'docker' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:REGISTRY_HOST' 'str' 0 'Internal registry (and path), for example registry.internal.example.com/mirror'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('registry')
    Invoke-TkAirgapImages @('mirror', "$($Opt['registry'])")
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Next: rewrite-image-references --registry $($Opt['registry']) writes the settings that make the toolkit use the mirrored images.")
    }
}

Start-Tk { Invoke-Main }
