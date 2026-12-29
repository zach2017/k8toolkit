# =============================================================================
# enable-istio-injection.ps1 - Label a namespace so that new pods get an Istio sidecar.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : CHANGE (modifies resources)
# Help      : .\enable-istio-injection.ps1 --help   (or enable-istio-injection.bat /?)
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
  enable-istio-injection  (version 1.0.0, category 04-namespaces)

PURPOSE
  Label a namespace so that new pods get an Istio sidecar.

SIMPLE EXPLANATION
  A sidecar is like a personal assistant standing next to each employee:
  every message goes through the assistant, who checks badges and keeps
  notes. This script switches a feature on for the sidecar proxies.

WHEN TO USE
  - You are ready to start using the feature.

USAGE
  Linux/macOS   ./enable-istio-injection.sh --namespace VALUE [OPTIONS]
  Windows       enable-istio-injection.bat --namespace VALUE [OPTIONS]
  PowerShell    .\enable-istio-injection.ps1 --namespace VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --namespace VALUE     Namespace to label [default: profile
                        DEFAULT_NAMESPACE]

OPTIONAL ARGUMENTS
  --revision VALUE      Istio revision label value (for revision-based or
                        AKS-managed Istio, for example asm-1-31)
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
    ./enable-istio-injection.sh --namespace demo
    ./enable-istio-injection.sh --namespace demo --revision asm-1-31 --dry-run
  Windows
    enable-istio-injection.bat --namespace demo
    enable-istio-injection.bat --namespace demo --revision asm-1-31 --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl label namespace <namespace> istio.io/rev=<revision> istio-injection- --overwrite (adds
  --dry-run=server with --dry-run)
  kubectl label namespace <namespace> istio-injection=enabled istio.io/rev- --overwrite (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The two labels are mutually exclusive: istio-injection=enabled selects the
  default revision, istio.io/rev=NAME selects a named revision. AKS-managed
  Istio requires the revision label.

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
  check-istio-injection, disable-istio-injection,
  restart-injected-deployment, verify-sidecars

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
Initialize-Tk @{ Name = 'enable-istio-injection'; Purpose = 'Label a namespace so that new pods get an Istio sidecar.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 1 'Namespace to label'
Add-TkArg 'revision' 'value' '' 'name' 0 'Istio revision label value (for revision-based or AKS-managed Istio, for example asm-1-31)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkExplicit @('namespace')
    if ($Opt['revision']) {
        Invoke-TkCmutate @("Enable Istio injection (revision $($Opt['revision'])) in namespace $($Opt['namespace'])", 'label', 'namespace', "$($Opt['namespace'])", "istio.io/rev=$($Opt['revision'])", 'istio-injection-', '--overwrite')
    } else {
        Invoke-TkCmutate @("Enable Istio injection in namespace $($Opt['namespace'])", 'label', 'namespace', "$($Opt['namespace'])", 'istio-injection=enabled', 'istio.io/rev-', '--overwrite')
    }
    Invoke-TkNote @("Existing pods are NOT changed. Restart the workloads to add the sidecar: restart-injected-deployment --namespace $($Opt['namespace'])")
}

Start-Tk { Invoke-Main }
