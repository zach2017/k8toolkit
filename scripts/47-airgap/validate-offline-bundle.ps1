# =============================================================================
# validate-offline-bundle.ps1 - Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there.
#
# Category  : 47-airgap (Air-Gapped Installation)
# Operation : local (no cluster change)
# Help      : .\validate-offline-bundle.ps1 --help   (or validate-offline-bundle.bat /?)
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
  validate-offline-bundle  (version 1.0.0, category 47-airgap)

PURPOSE
  Check an offline bundle after transport - every file against its checksum,
  and that all pinned charts are there.

SIMPLE EXPLANATION
  An air-gapped cluster is like a store on an island with no delivery road:
  everything it needs must be packed on a boat in advance. This script
  checks the offline artifacts against the rules before anything is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-offline-bundle.sh [OPTIONS]
  Windows       validate-offline-bundle.bat [OPTIONS]
  PowerShell    .\validate-offline-bundle.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --bundle-dir VALUE    Folder of the bundle [default: ./offline-bundle]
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
    ./validate-offline-bundle.sh
    ./validate-offline-bundle.sh --bundle-dir /media/usb/offline-bundle
    ./validate-offline-bundle.sh --bundle-dir ./offline-bundle --output json
  Windows
    validate-offline-bundle.bat
    validate-offline-bundle.bat --bundle-dir /media/usb/offline-bundle
    validate-offline-bundle.bat --bundle-dir .\offline-bundle --output json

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
  Checksums protect against damage and against changes on the way. They do
  not prove who made the bundle: carry it on media you trust, or sign the
  SHA256SUMS file with your organisation's signing tool and verify that
  signature first.
  Nothing is installed or loaded by this script.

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
  generate-offline-bundle, import-image-archives,
  install-offline-components, check-internal-registry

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
Initialize-Tk @{ Name = 'validate-offline-bundle'; Purpose = 'Check an offline bundle after transport - every file against its checksum, and that all pinned charts are there.'; Deps = '' } $TkHelp
Add-TkArg 'bundle-dir' 'value' './offline-bundle' 'dir' 0 'Folder of the bundle'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Offline bundle check')
    Invoke-TkField @('Bundle', "$($Opt['bundle-dir'])")
    Invoke-TkCheck @('The bundle has a checksum list (SHA256SUMS)', 'ok', '', '8', 'Without the list nothing can be verified. The bundle is incomplete or was not made with generate-offline-bundle.', 'generate-offline-bundle', 'fn', 'tk_path_exists', "$($Opt['bundle-dir'])/SHA256SUMS")
    Invoke-TkCheck @('Every file matches its checksum, nothing is missing, nothing was added', 'empty', '', '8', 'Files were changed, lost or added after the bundle was sealed. Do not install from it; copy it again from the source.', 'generate-offline-bundle', 'fn', 'tk_airgap_problems', "$($Opt['bundle-dir'])")
    Invoke-TkCheck @('The bundle says what it is (BUNDLE.txt)', 'ok', '', '8', 'BUNDLE.txt is missing.', 'generate-offline-bundle', 'fn', 'tk_path_exists', "$($Opt['bundle-dir'])/BUNDLE.txt")
    Invoke-TkEvidence @('Bundle description', 'fn', 'tk_file_text', "$($Opt['bundle-dir'])/BUNDLE.txt")
    Invoke-TkCheck @('Chart archives are present', 'nonempty', '', '8', 'No *.tgz files in the charts folder.', 'download-required-charts', 'fn', 'tk_dir_files', "$($Opt['bundle-dir'])/charts", '*.tgz')
    Invoke-TkShow @('Chart archives', 'count', 'fn', 'tk_dir_files', "$($Opt['bundle-dir'])/charts", '*.tgz')
    Invoke-TkShow @('Charts pinned by this toolkit', 'count', 'fn', 'tk_versions_table', 'charts')
    Invoke-TkWcheck @('The bundle was made for the same component versions as this toolkit', 'ok', '', '8', 'versions.tsv in the bundle differs from config/versions.yaml of this toolkit: bundle and toolkit do not belong together.', 'get-version-matrix generate-offline-bundle', 'fn', 'tk_bundle_versions_match', "$($Opt['bundle-dir'])")
    if ((Test-TkOk @('fn', 'tk_path_exists', "$($Opt['bundle-dir'])/images/SHA256SUMS"))) {
        Invoke-TkShow @('Image archives', 'count', 'fn', 'tk_dir_files', "$($Opt['bundle-dir'])/images", '*.tar')
    } else {
        Invoke-TkSkip @('Image archives', 'the bundle has none (made with --skip-images): images must be mirrored registry to registry')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
