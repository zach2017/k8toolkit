# =============================================================================
# get-volume-snapshots.ps1 - List VolumeSnapshots, after checking that the cluster supports snapshots.
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : .\get-volume-snapshots.ps1 --help   (or get-volume-snapshots.bat /?)
#
# Generated from registry/12-storage.yaml by tools/generate.py.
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
  get-volume-snapshots  (version 1.0.0, category 12-storage)

PURPOSE
  List VolumeSnapshots, after checking that the cluster supports snapshots.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script reads the current
  volumes and shows them, so you can see what exists and how it is doing.

WHEN TO USE
  - You want to see the current volumes.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-volume-snapshots.sh [OPTIONS]
  Windows       get-volume-snapshots.bat [OPTIONS]
  PowerShell    .\get-volume-snapshots.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, text, json, yaml, csv,
                        markdown, html, native (default: profile value, else
                        table)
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
    ./get-volume-snapshots.sh --namespace demo
    ./get-volume-snapshots.sh --all-namespaces --output json
  Windows
    get-volume-snapshots.bat --namespace demo
    get-volume-snapshots.bat --all-namespaces --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl get volumesnapshots.snapshot.storage.k8s.io [--selector=<selector>] -o
  go-template=<columns>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Kind's default storage (local-path) and Docker Desktop do not support
  snapshots. AKS disk CSI does.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list volumesnapshots

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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

RELATED SCRIPTS
  create-volume-snapshot, restore-volume-snapshot, get-storage-classes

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/storage/persistent-volumes/
  https://kubernetes.io/docs/concepts/storage/storage-classes/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
============================================================
'@
Initialize-Tk @{ Name = 'get-volume-snapshots'; Purpose = 'List VolumeSnapshots, after checking that the cluster supports snapshots.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'selector' 'value' '' 'selector' 0 'Label selector'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:table,text,json,yaml,csv,markdown,html,native' 0 'Output format: table, text, json, yaml, csv, markdown, html, native (default: profile value, else table)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rows = (@'
{{range .items}}{{.metadata.namespace}}{{"\t"}}{{.metadata.name}}{{"\t"}}{{.status.readyToUse}}{{"\t"}}{{.spec.source.persistentVolumeClaimName}}{{"\t"}}{{.status.restoreSize}}{{"\t"}}{{.spec.volumeSnapshotClassName}}{{"\t"}}{{.metadata.creationTimestamp}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not (Test-TkOk @('fn', 'tk_snapshot_support'))) {
        Invoke-TkFail @('16', 'This cluster does not support volume snapshots: the VolumeSnapshot CRDs (snapshot.storage.k8s.io) are not installed. Snapshots need a CSI driver with snapshot support and the external-snapshotter.')
    }
    $a = @('NAMESPACE,NAME,READY,SOURCE-CLAIM,RESTORE-SIZE,SNAPSHOT-CLASS,AGE:age', $Tpl_rows, 'volumesnapshots.snapshot.storage.k8s.io')
    if ($Opt['selector']) { $a += "--selector=$($Opt['selector'])" }
    Invoke-TkList $a
}

Start-Tk { Invoke-Main }
