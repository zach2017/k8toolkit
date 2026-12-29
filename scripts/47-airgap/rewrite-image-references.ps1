# =============================================================================
# rewrite-image-references.ps1 - Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\rewrite-image-references.ps1 --help   (or rewrite-image-references.bat /?)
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
  rewrite-image-references  (version 1.0.0, category 47-airgap)

PURPOSE
  Write the settings that make the toolkit use mirrored images - a table
  from public name to internal name and a profile snippet.

SIMPLE EXPLANATION
  After moving house every address in your address book is wrong. This
  script writes the new address book: for every public image name, the name
  under which it now lives in your own registry.

WHEN TO USE
  - Preparing manifests for an isolated network.

USAGE
  Linux/macOS   ./rewrite-image-references.sh [OPTIONS]
  Windows       rewrite-image-references.bat [OPTIONS]
  PowerShell    .\rewrite-image-references.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --registry VALUE      Internal registry (and path), for example
                        registry.internal.example.com/mirror [default:
                        profile REGISTRY_HOST]
  --output-dir VALUE    Folder for the two files (created when missing)
                        [default: ./output/airgap]
  --force               Overwrite existing files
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
    ./rewrite-image-references.sh --registry registry.internal.example.com/mirror
    ./rewrite-image-references.sh --registry registry.internal.example.com/mirror --output-dir ./output/airgap --force
  Windows
    rewrite-image-references.bat --registry registry.internal.example.com/mirror
    rewrite-image-references.bat --registry registry.internal.example.com/mirror --output-dir .\output/airgap --force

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
  Nothing in the cluster and no chart file is changed; the script only
  writes two files.
  Existing files are kept unless --force is given.
  The helm charts of the toolkit itself take the registry from
  image.repository; the deploy scripts set it from REGISTRY_HOST.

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
  mirror-container-images, check-internal-registry,
  install-offline-components, build-java-docker-image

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
Initialize-Tk @{ Name = 'rewrite-image-references'; Purpose = 'Write the settings that make the toolkit use mirrored images - a table from public name to internal name and a profile snippet.'; Deps = '' } $TkHelp
Add-TkArg 'registry' 'value' '@CFG:REGISTRY_HOST' 'str' 0 'Internal registry (and path), for example registry.internal.example.com/mirror'
Add-TkArg 'output-dir' 'value' './output/airgap' 'path' 0 'Folder for the two files (created when missing)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite existing files'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_airgap_profile = (@'
# Written by rewrite-image-references. Copy into config/airgap.env.
REGISTRY_HOST=%{registry}
TEST_IMAGE_CURL=%{curl}
TEST_IMAGE_BUSYBOX=%{busybox}
TEST_IMAGE_NETSHOOT=%{netshoot}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkRequire @('registry')
    if (-not (Test-Path -LiteralPath $global:TkOpt['output-dir'])) { [void](New-Item -ItemType Directory -Force -Path $global:TkOpt['output-dir']) }
    Invoke-TkSaveTo @("$($Opt['output-dir'])/image-map.tsv", 'fn', 'tk_airgap_map', "$($Opt['registry'])")
    $Opt['curl'] = Get-TkValue @('fn', 'tk_image_target', "$($Opt['registry'])", "$(Get-TkVal 'VER.images.curl')")
    $Opt['busybox'] = Get-TkValue @('fn', 'tk_image_target', "$($Opt['registry'])", "$(Get-TkVal 'VER.images.busybox')")
    $Opt['netshoot'] = Get-TkValue @('fn', 'tk_image_target', "$($Opt['registry'])", "$(Get-TkVal 'VER.images.netshoot')")
    $Opt['jdk'] = Get-TkValue @('fn', 'tk_image_target', "$($Opt['registry'])", "$(Get-TkVal 'VER.java.build_image')")
    $Opt['jre'] = Get-TkValue @('fn', 'tk_image_target', "$($Opt['registry'])", "$(Get-TkVal 'VER.java.runtime_image')")
    Invoke-TkRenderTo @("$($Opt['output-dir'])/airgap-images.env", $Tpl_airgap_profile)
    Invoke-TkSay @("Wrote $($Opt['output-dir'])/image-map.tsv (used by, public image, internal image) and $($Opt['output-dir'])/airgap-images.env.")
    Invoke-TkNote @('1. Copy the lines of airgap-images.env into your profile (config/airgap.env).')
    Invoke-TkNote @("2. Java images: build-java-docker-image --build-image $($Opt['jdk']) --runtime-image $($Opt['jre'])")
    Invoke-TkNote @('3. Third-party charts name their images in their own values. Use image-map.tsv to set them in config/values/COMPONENT.airgap.yaml (the install scripts read that file for the airgap profile).')
    Invoke-TkNote @('4. Check that nothing still points outside: check-internal-registry, then install with --dry-run and search the output for public registry names.')
}

Start-Tk { Invoke-Main }
