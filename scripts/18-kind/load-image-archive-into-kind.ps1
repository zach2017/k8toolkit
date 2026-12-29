# =============================================================================
# load-image-archive-into-kind.ps1 - Load images from a tar archive into the nodes of a Kind cluster.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\load-image-archive-into-kind.ps1 --help   (or load-image-archive-into-kind.bat /?)
#
# Generated from registry/18-kind.yaml by tools/generate.py.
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
  load-image-archive-into-kind  (version 1.0.0, category 18-kind)

PURPOSE
  Load images from a tar archive into the nodes of a Kind cluster.

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script copies the Kind clusters into the place
  where the cluster can use them.

WHEN TO USE
  - A locally built image must run in a local cluster.

USAGE
  Linux/macOS   ./load-image-archive-into-kind.sh --archive VALUE [OPTIONS]
  Windows       load-image-archive-into-kind.bat --archive VALUE [OPTIONS]
  PowerShell    .\load-image-archive-into-kind.ps1 --archive VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --archive VALUE       Archive created with save-docker-image

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --nodes VALUE         Comma-separated node names (default: every node)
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
    ./load-image-archive-into-kind.sh --archive ./output/images.tar --cluster-name demo-cluster
    ./load-image-archive-into-kind.sh --archive ./output/images.tar --cluster-name demo-cluster --dry-run
  Windows
    load-image-archive-into-kind.bat --archive .\output/images.tar --cluster-name demo-cluster
    load-image-archive-into-kind.bat --archive .\output/images.tar --cluster-name demo-cluster --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kind load image-archive <archive> --name=<cluster-name> [--nodes=<nodes>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Useful without internet access: save the images on a connected computer,
  copy the archive, load it here.
  Verify the archive checksum first (validate-offline-bundle).

REQUIRED DEPENDENCIES
  kind

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kind not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  load-image-into-kind, save-docker-image, import-image-archives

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
  docs/07-Kind-Guide.md
  https://kind.sigs.k8s.io/docs/user/quick-start/
  https://kind.sigs.k8s.io/docs/user/local-registry/
  https://kind.sigs.k8s.io/docs/user/loadbalancer/
============================================================
'@
Initialize-Tk @{ Name = 'load-image-archive-into-kind'; Purpose = 'Load images from a tar archive into the nodes of a Kind cluster.'; Deps = 'kind' } $TkHelp
Add-TkArg 'archive' 'value' '' 'file' 1 'Archive created with save-docker-image'
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'nodes' 'value' '' 'str' 0 'Comma-separated node names (default: every node)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    $a = @('kind', 'load', 'image-archive', "$($Opt['archive'])", "--name=$($Opt['cluster-name'])")
    if ($Opt['nodes']) { $a += "--nodes=$($Opt['nodes'])" }
    Invoke-TkExec $a
}

Start-Tk { Invoke-Main }
