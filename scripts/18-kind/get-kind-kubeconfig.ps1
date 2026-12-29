# =============================================================================
# get-kind-kubeconfig.ps1 - Save the kubeconfig of a Kind cluster to a private file (it contains an administrator key).
#
# Category  : 18-kind (Kind (local clusters))
# Operation : local (no cluster change)
# Help      : .\get-kind-kubeconfig.ps1 --help   (or get-kind-kubeconfig.bat /?)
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
  get-kind-kubeconfig  (version 1.0.0, category 18-kind)

PURPOSE
  Save the kubeconfig of a Kind cluster to a private file (it contains an
  administrator key).

SIMPLE EXPLANATION
  Kind is like a practice store built inside a warehouse: small, cheap and
  safe to experiment in. This script reads the current Kind clusters and
  shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current Kind clusters.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-kind-kubeconfig.sh [OPTIONS]
  Windows       get-kind-kubeconfig.bat [OPTIONS]
  PowerShell    .\get-kind-kubeconfig.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --file VALUE          File to write (default: output/kind-NAME.kubeconfig)
  --internal            Use the cluster-internal API address (for other
                        containers on the kind network)
  --force               Overwrite an existing file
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
    ./get-kind-kubeconfig.sh --cluster-name demo-cluster
    ./get-kind-kubeconfig.sh --cluster-name demo-cluster --file ./output/kind.kubeconfig --force
  Windows
    get-kind-kubeconfig.bat --cluster-name demo-cluster
    get-kind-kubeconfig.bat --cluster-name demo-cluster --file .\output/kind.kubeconfig --force

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kind get kubeconfig --name=<cluster-name> [--internal]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The kubeconfig is written to a file instead of the screen because it
  contains the cluster administrator's private key.
  On Linux and macOS the file is created readable by you only.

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

RELATED SCRIPTS
  backup-kubeconfig, list-contexts, check-kubeconfig,
  get-kind-cluster-status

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
Initialize-Tk @{ Name = 'get-kind-kubeconfig'; Purpose = 'Save the kubeconfig of a Kind cluster to a private file (it contains an administrator key).'; Deps = 'kind' } $TkHelp
Add-TkArg 'cluster-name' 'value' '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
Add-TkArg 'file' 'value' '' 'path' 0 'File to write (default: output/kind-NAME.kubeconfig)'
Add-TkArg 'internal' 'flag' '' '' 0 'Use the cluster-internal API address (for other containers on the kind network)'
Add-TkArg 'force' 'flag' '' '' 0 'Overwrite an existing file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkRequire @('cluster-name')
    if (-not $Opt['file']) { $Opt['file'] = "$(Get-TkVal 'OUT')/kind-$($Opt['cluster-name']).kubeconfig" }
    $a = @("$($Opt['file'])", 'x', 'kind', 'get', 'kubeconfig', "--name=$($Opt['cluster-name'])")
    if ($Opt['internal']) { $a += '--internal' }
    Invoke-TkSaveTo $a
    Invoke-TkNote @("Use it with: --kubeconfig $($Opt['file'])   (or merge it into your own kubeconfig with: kind export kubeconfig --name $($Opt['cluster-name']))")
    Invoke-TkNote @('This file grants full control of the cluster. Keep it private and never commit it.')
}

Start-Tk { Invoke-Main }
