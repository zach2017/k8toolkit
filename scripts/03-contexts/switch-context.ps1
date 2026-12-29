# =============================================================================
# switch-context.ps1 - Change the current context of your kubeconfig.
#
# Category  : 03-contexts (Kubernetes Contexts)
# Operation : local (no cluster change)
# Help      : .\switch-context.ps1 --help   (or switch-context.bat /?)
#
# Generated from registry/03-contexts.yaml by tools/generate.py.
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
  switch-context  (version 1.0.0, category 03-contexts)

PURPOSE
  Change the current context of your kubeconfig.

SIMPLE EXPLANATION
  A context is like the key ring for one particular store. This script
  changes which key ring your own tools pick up by default. It edits the
  kubeconfig file on this computer; nothing in any cluster changes. It is
  the only script (with switch-namespace) that does this - every other
  script passes the context explicitly.

WHEN TO USE
  - You are about to work on a different cluster or namespace.

USAGE
  Linux/macOS   ./switch-context.sh --name VALUE [OPTIONS]
  Windows       switch-context.bat --name VALUE [OPTIONS]
  PowerShell    .\switch-context.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Context to switch to

OPTIONAL ARGUMENTS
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
    ./switch-context.sh --name kind-demo-cluster
    ./switch-context.sh --name aks-demo --dry-run
  Windows
    switch-context.bat --name kind-demo-cluster
    switch-context.bat --name aks-demo --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl config get-contexts <name> -o name
  kubectl config use-context <name> [--kubeconfig=<kubeconfig>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Other terminals and tools that use the same kubeconfig are affected too.
  Prefer --context on individual commands when you only need one command
  against another cluster.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  None in the cluster. Writes your local kubeconfig.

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
  list-contexts, get-current-context, backup-kubeconfig, switch-namespace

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
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
  https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/
============================================================
'@
Initialize-Tk @{ Name = 'switch-context'; Purpose = 'Change the current context of your kubeconfig.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'ctx' 1 'Context to switch to'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['previous'] = Get-TkValue @('fn', 'tk_context_name')
    if (-not (Test-TkOk @('k', 'config', 'get-contexts', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('14', "Context '$($Opt['name'])' is not in the kubeconfig. Run list-contexts.")
    }
    $a = @('kubectl', 'config', 'use-context', "$($Opt['name'])")
    if ($Opt['kubeconfig']) { $a += "--kubeconfig=$($Opt['kubeconfig'])" }
    Invoke-TkExec $a
    Invoke-TkNote @("Previous context was: $($Opt['previous'])")
    Invoke-TkNote @("To go back: switch-context --name $($Opt['previous'])")
}

Start-Tk { Invoke-Main }
