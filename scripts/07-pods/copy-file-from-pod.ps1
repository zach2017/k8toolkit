# =============================================================================
# copy-file-from-pod.ps1 - Copy a file from a container of a pod to this computer.
#
# Category  : 07-pods (Pod Management)
# Operation : read-only
# Help      : .\copy-file-from-pod.ps1 --help   (or copy-file-from-pod.bat /?)
#
# Generated from registry/07-pods.yaml by tools/generate.py.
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
  copy-file-from-pod  (version 1.0.0, category 07-pods)

PURPOSE
  Copy a file from a container of a pod to this computer.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script copies a file between this computer and a
  container.

WHEN TO USE
  - You need a file from, or in, a container.

USAGE
  Linux/macOS   ./copy-file-from-pod.sh --pod VALUE --remote-path VALUE --local-path VALUE [OPTIONS]
  Windows       copy-file-from-pod.bat --pod VALUE --remote-path VALUE --local-path VALUE [OPTIONS]
  PowerShell    .\copy-file-from-pod.ps1 --pod VALUE --remote-path VALUE --local-path VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name
  --remote-path VALUE   File inside the container
  --local-path VALUE    Destination on this computer

OPTIONAL ARGUMENTS
  --container VALUE     Container name (default: the pod's first container)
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
    ./copy-file-from-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --remote-path /tmp/notes.txt --local-path ./notes.txt
  Windows
    copy-file-from-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --remote-path /tmp/notes.txt --local-path .\notes.txt

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl cp <ns>/<pod>:<remote-path> <local-path> [--container=<container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  kubectl cp needs the 'tar' program inside the container.
  Copied files can contain sensitive data. Store them carefully.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  create pods/exec
  get pods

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
  copy-file-to-pod, export-logs, exec-pod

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
  https://kubernetes.io/docs/concepts/workloads/pods/
  https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
============================================================
'@
Initialize-Tk @{ Name = 'copy-file-from-pod'; Purpose = 'Copy a file from a container of a pod to this computer.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'remote-path' 'value' '' 'path-abs' 1 'File inside the container'
Add-TkArg 'local-path' 'value' '' 'path' 1 'Destination on this computer'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkNote @("Copying pod/$($Opt['pod']):$($Opt['remote-path']) to $($Opt['local-path'])")
    $a = @('cp', "$(Get-TkVal 'NS')/$($Opt['pod']):$($Opt['remote-path'])", "$($Opt['local-path'])")
    if ($Opt['container']) { $a += "--container=$($Opt['container'])" }
    Invoke-TkKnlong $a
    Invoke-TkNote @("Saved to $($Opt['local-path'])")
}

Start-Tk { Invoke-Main }
