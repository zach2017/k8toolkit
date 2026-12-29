# =============================================================================
# switch-namespace.ps1 - Change the default namespace of a kubeconfig context.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : local (no cluster change)
# Help      : .\switch-namespace.ps1 --help   (or switch-namespace.bat /?)
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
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
  switch-namespace  (version 1.0.0, category 04-namespaces)

PURPOSE
  Change the default namespace of a kubeconfig context.

SIMPLE EXPLANATION
  A context is your key ring for one store, and it remembers which
  department you usually work in. This script changes that remembered
  department in the kubeconfig file on this computer. Nothing in the cluster
  changes.

WHEN TO USE
  - You are about to work on a different cluster or namespace.

USAGE
  Linux/macOS   ./switch-namespace.sh --namespace VALUE [OPTIONS]
  Windows       switch-namespace.bat --namespace VALUE [OPTIONS]
  PowerShell    .\switch-namespace.ps1 --namespace VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --namespace VALUE     Namespace to make the default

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
    ./switch-namespace.sh --namespace demo
    ./switch-namespace.sh --namespace demo --context kind-demo-cluster --dry-run
  Windows
    switch-namespace.bat --namespace demo
    switch-namespace.bat --namespace demo --context kind-demo-cluster --dry-run

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl config set-context <ctx> --namespace=<namespace> [--kubeconfig=<kubeconfig>]

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Toolkit scripts prefer an explicit --namespace or the profile
  DEFAULT_NAMESPACE over this setting.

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
  get-current-namespace, switch-context, list-namespaces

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
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
============================================================
'@
Initialize-Tk @{ Name = 'switch-namespace'; Purpose = 'Change the default namespace of a kubeconfig context.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 1 'Namespace to make the default'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('namespace')
    $a = @('kubectl', 'config', 'set-context', "$(Get-TkVal 'CTX')", "--namespace=$($Opt['namespace'])")
    if ($Opt['kubeconfig']) { $a += "--kubeconfig=$($Opt['kubeconfig'])" }
    Invoke-TkExec $a
    Invoke-TkNote @("Context '$(Get-TkVal 'CTX')' now defaults to namespace '$($Opt['namespace'])'.")
}

Start-Tk { Invoke-Main }
