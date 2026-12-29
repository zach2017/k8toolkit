# =============================================================================
# describe-persistent-volume-claim.ps1 - Print the full kubectl description of one PersistentVolumeClaim, including events and the pods that use it.
#
# Category  : 12-storage (Storage)
# Operation : read-only
# Help      : .\describe-persistent-volume-claim.ps1 --help   (or describe-persistent-volume-claim.bat /?)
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
  describe-persistent-volume-claim  (version 1.0.0, category 12-storage)

PURPOSE
  Print the full kubectl description of one PersistentVolumeClaim, including
  events and the pods that use it.

SIMPLE EXPLANATION
  Persistent storage is like the stock room: what is put there is still
  there tomorrow, even when the staff changes. This script prints the full
  details of one volume, including recent events, so you can read its whole
  story.

WHEN TO USE
  - A volume misbehaves and the short list is not enough.
  - You want to see settings and recent events together.

USAGE
  Linux/macOS   ./describe-persistent-volume-claim.sh --name VALUE [OPTIONS]
  Windows       describe-persistent-volume-claim.bat --name VALUE [OPTIONS]
  PowerShell    .\describe-persistent-volume-claim.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Claim name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./describe-persistent-volume-claim.sh --namespace demo --name demo-data
  Windows
    describe-persistent-volume-claim.bat --namespace demo --name demo-data

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl describe persistentvolumeclaim <name>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get persistentvolumeclaim; list events

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-persistent-volume-claims, check-volume-mounts, diagnose-storage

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
Initialize-Tk @{ Name = 'describe-persistent-volume-claim'; Purpose = 'Print the full kubectl description of one PersistentVolumeClaim, including events and the pods that use it.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Claim name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkKn @('describe', 'persistentvolumeclaim', "$($Opt['name'])")
}

Start-Tk { Invoke-Main }
