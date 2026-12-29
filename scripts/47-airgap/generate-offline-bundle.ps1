# =============================================================================
# generate-offline-bundle.ps1 - Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable).
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\generate-offline-bundle.ps1 --help   (or generate-offline-bundle.bat /?)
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
  generate-offline-bundle  (version 1.0.0, category 47-airgap)

PURPOSE
  Build a complete offline bundle - charts, image archives, the version list
  and checksums (run where the internet is reachable).

SIMPLE EXPLANATION
  Packing for an expedition to a place without shops: you write the list at
  home, pack everything, tick it off, and seal the boxes. At the destination
  you first check the seals - then you unpack.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-offline-bundle.sh [OPTIONS]
  Windows       generate-offline-bundle.bat [OPTIONS]
  PowerShell    .\generate-offline-bundle.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --output-dir VALUE    Folder for the bundle (created when missing)
                        [default: ./offline-bundle]
  --skip-images         Leave the image archives out (when images are
                        mirrored registry to registry)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./generate-offline-bundle.sh --dry-run
    ./generate-offline-bundle.sh
    ./generate-offline-bundle.sh --output-dir /media/usb/offline-bundle --skip-images
  Windows
    generate-offline-bundle.bat --dry-run
    generate-offline-bundle.bat
    generate-offline-bundle.bat --output-dir /media/usb/offline-bundle --skip-images

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: download-required-charts --output-dir <output-dir>/charts
  toolkit script: download-required-images
  toolkit script: export-image-archives --output-dir <output-dir>/images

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
  SHA256SUMS at the top of the bundle covers every file in it.
  validate-offline-bundle checks it on the other side.
  The image archives fit the processor architecture of the computer that
  built the bundle (written into BUNDLE.txt).

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: helm, docker.

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  validate-offline-bundle, download-required-charts, export-image-archives,
  list-required-images, install-offline-components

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
Initialize-Tk @{ Name = 'generate-offline-bundle'; Purpose = 'Build a complete offline bundle - charts, image archives, the version list and checksums (run where the internet is reachable).'; Deps = '' } $TkHelp
Add-TkArg 'output-dir' 'value' './offline-bundle' 'path' 0 'Folder for the bundle (created when missing)'
Add-TkArg 'skip-images' 'flag' '' '' 0 'Leave the image archives out (when images are mirrored registry to registry)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkCall @('download-required-charts', '--output-dir', "$($Opt['output-dir'])/charts")
    if (-not $Opt['skip-images']) {
        Invoke-TkCall @('download-required-images')
        Invoke-TkCall @('export-image-archives', '--output-dir', "$($Opt['output-dir'])/images")
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkWriteTo @("$($Opt['output-dir'])/versions.tsv", 'fn', 'tk_versions_table', 'all')
        Invoke-TkWriteTo @("$($Opt['output-dir'])/charts.tsv", 'fn', 'tk_versions_table', 'charts')
        Invoke-TkWriteTo @("$($Opt['output-dir'])/images.tsv", 'fn', 'tk_versions_table', 'images')
        [IO.File]::WriteAllText([IO.Path]::Combine($global:TkOpt['output-dir'], 'BUNDLE.txt'), ("Kubernetes Platform Toolkit offline bundle`ncreated: " + (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') + "`ntoolkit version: " + $global:TkVersion + "`narchitecture of the image archives: " + [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant() + "`n"), (New-Object System.Text.UTF8Encoding($false)))
        Invoke-TkAirgapChecksums @("$($Opt['output-dir'])")
        Invoke-TkNote @("Bundle ready in $($Opt['output-dir']). Copy the folder AND the toolkit itself into the restricted network, then run validate-offline-bundle there.")
        Invoke-TkNote @("Not in the bundle: command-line tools (list-required-tools), Java libraries (INTERNAL_MAVEN_REPO_URL) and the images inside third-party charts (list-required-images --chart-dir $($Opt['output-dir'])/charts).")
    }
}

Start-Tk { Invoke-Main }
