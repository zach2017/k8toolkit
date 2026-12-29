# =============================================================================
# copy-file-to-pod.ps1 - Copy a local file into a container of a pod.
#
# Category  : 07-pods (Pod Management)
# Operation : CHANGE (modifies resources)
# Help      : .\copy-file-to-pod.ps1 --help   (or copy-file-to-pod.bat /?)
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
  copy-file-to-pod  (version 1.0.0, category 07-pods)

PURPOSE
  Copy a local file into a container of a pod.

SIMPLE EXPLANATION
  A pod is like one employee at a workstation: the place where the work
  actually happens. This script copies a file between this computer and a
  container.

WHEN TO USE
  - You need a file from, or in, a container.

USAGE
  Linux/macOS   ./copy-file-to-pod.sh --pod VALUE --local-path VALUE --remote-path VALUE [OPTIONS]
  Windows       copy-file-to-pod.bat --pod VALUE --local-path VALUE --remote-path VALUE [OPTIONS]
  PowerShell    .\copy-file-to-pod.ps1 --pod VALUE --local-path VALUE --remote-path VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name
  --local-path VALUE    File on this computer
  --remote-path VALUE   Destination path inside the container

OPTIONAL ARGUMENTS
  --container VALUE     Container name (default: the pod's first container)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./copy-file-to-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-path ./notes.txt --remote-path /tmp/notes.txt
    ./copy-file-to-pod.sh --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-path ./notes.txt --remote-path /tmp/notes.txt --dry-run
  Windows
    copy-file-to-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-path .\notes.txt --remote-path /tmp/notes.txt
    copy-file-to-pod.bat --namespace demo --pod grocery-api-7d9f8b6c5-x2x4q --local-path .\notes.txt --remote-path /tmp/notes.txt --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl cp <local-path> <ns>/<pod>:<remote-path> [--container=<container>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  kubectl cp needs the 'tar' program inside the container.
  The copy is lost when the container restarts. Use a ConfigMap or a volume
  for anything that must stay.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  copy-file-from-pod, exec-pod, create-configmap-from-file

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
Initialize-Tk @{ Name = 'copy-file-to-pod'; Purpose = 'Copy a local file into a container of a pod.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name'
Add-TkArg 'local-path' 'value' '' 'file' 1 'File on this computer'
Add-TkArg 'remote-path' 'value' '' 'path-abs' 1 'Destination path inside the container'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @("Copy $($Opt['local-path']) into pod/$($Opt['pod']):$($Opt['remote-path'])", 'cp', "$($Opt['local-path'])", "$(Get-TkVal 'NS')/$($Opt['pod']):$($Opt['remote-path'])")
    if ($Opt['container']) { $a += "--container=$($Opt['container'])" }
    Invoke-TkMutatePreview $a
}

Start-Tk { Invoke-Main }
