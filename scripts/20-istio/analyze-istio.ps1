# =============================================================================
# analyze-istio.ps1 - Run Istio's configuration analyzer to find mistakes in routing and security resources.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\analyze-istio.ps1 --help   (or analyze-istio.bat /?)
#
# Generated from registry/20-istio.yaml by tools/generate.py.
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
  analyze-istio  (version 1.0.0, category 20-istio)

PURPOSE
  Run Istio's configuration analyzer to find mistakes in routing and
  security resources.

SIMPLE EXPLANATION
  The analyzer is a spell checker for mesh configuration: it reads your
  routes and policies and points at lines that cannot work, such as a route
  to a Service that does not exist.

WHEN TO USE
  - After changing configuration.
  - When traffic does not behave as expected.

USAGE
  Linux/macOS   ./analyze-istio.sh [OPTIONS]
  Windows       analyze-istio.bat [OPTIONS]
  PowerShell    .\analyze-istio.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --revision VALUE      Analyze for this control plane revision
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./analyze-istio.sh --namespace demo
    ./analyze-istio.sh --all-namespaces
  Windows
    analyze-istio.bat --namespace demo
    analyze-istio.bat --all-namespaces

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  istioctl analyze --all-namespaces [--revision=<revision>]
  istioctl analyze --namespace=<ns> [--revision=<revision>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs istioctl of the same minor version as the control plane
  (check-istioctl).
  Read-only. It reports; it never changes anything.
  Typical findings: a VirtualService names a gateway or host that does not
  exist, a DestinationRule subset has no matching pods, a namespace is not
  labelled for injection, conflicting mutual TLS settings.
  Exit code 1 means the analyzer found errors.

REQUIRED DEPENDENCIES
  kubectl, istioctl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, istioctl not found on PATH.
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
  get-istio-status, check-route-conflicts, check-gateway-routes,
  diagnose-mtls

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
  docs/15-Istio-Installation.md
  https://istio.io/latest/docs/setup/install/helm/
  https://istio.io/latest/docs/setup/upgrade/helm/
  https://istio.io/latest/docs/releases/supported-releases/
  https://learn.microsoft.com/azure/aks/istio-about
============================================================
'@
Initialize-Tk @{ Name = 'analyze-istio'; Purpose = 'Run Istio''s configuration analyzer to find mistakes in routing and security resources.'; Deps = 'kubectl istioctl' } $TkHelp
Add-TkArg 'revision' 'value' '' 'name' 0 'Analyze for this control plane revision'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['all-namespaces']) {
        $a = @('analyze', '--all-namespaces')
        if ($Opt['revision']) { $a += "--revision=$($Opt['revision'])" }
        Invoke-TkIstioctl $a
    } else {
        $a = @('analyze', "--namespace=$(Get-TkVal 'NS')")
        if ($Opt['revision']) { $a += "--revision=$($Opt['revision'])" }
        Invoke-TkIstioctl $a
    }
}

Start-Tk { Invoke-Main }
