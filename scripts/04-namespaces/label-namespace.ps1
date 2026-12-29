# =============================================================================
# label-namespace.ps1 - Add or change labels on a namespace.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : CHANGE (modifies resources)
# Help      : .\label-namespace.ps1 --help   (or label-namespace.bat /?)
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
  label-namespace  (version 1.0.0, category 04-namespaces)

PURPOSE
  Add or change labels on a namespace.

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script puts a
  name tag (a label) on the namespaces.

WHEN TO USE
  - Other tools must be able to find or group the namespaces.

USAGE
  Linux/macOS   ./label-namespace.sh --namespace VALUE --label VALUE [OPTIONS]
  Windows       label-namespace.bat --namespace VALUE --label VALUE [OPTIONS]
  PowerShell    .\label-namespace.ps1 --namespace VALUE --label VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --namespace VALUE     Namespace to label [default: profile
                        DEFAULT_NAMESPACE]
  --label VALUE         Label as KEY=VALUE (repeatable)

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
    ./label-namespace.sh --namespace demo --label team=grocery --label env=demo
    ./label-namespace.sh --namespace demo --label team=grocery --dry-run
  Windows
    label-namespace.bat --namespace demo --label team=grocery --label env=demo
    label-namespace.bat --namespace demo --label team=grocery --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl label namespace <namespace> [<_>] --overwrite (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Labels such as istio-injection and pod-security.kubernetes.io/enforce
  change how the cluster treats new pods. Existing pods are not restarted.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  patch namespace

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
  remove-namespace-label, enable-istio-injection, list-namespaces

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
Initialize-Tk @{ Name = 'label-namespace'; Purpose = 'Add or change labels on a namespace.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 1 'Namespace to label'
Add-TkArg 'label' 'multi' '' 'kv' 1 'Label as KEY=VALUE (repeatable)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('namespace')
    $a = @("Label namespace $($Opt['namespace'])", 'label', 'namespace', "$($Opt['namespace'])")
    foreach ($i in (Get-TkItems $Opt['label'])) { $a += "$($i)" }
    $a += '--overwrite'
    Invoke-TkCmutate $a
}

Start-Tk { Invoke-Main }
