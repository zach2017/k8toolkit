# =============================================================================
# get-istio-proxy-status.ps1 - Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE).
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\get-istio-proxy-status.ps1 --help   (or get-istio-proxy-status.bat /?)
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
  get-istio-proxy-status  (version 1.0.0, category 20-istio)

PURPOSE
  Show whether every proxy has received the latest configuration from istiod
  (SYNCED or STALE).

SIMPLE EXPLANATION
  istiod is the head office that sends every doorman (proxy) the current
  rule book. This shows which doormen have the newest edition.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-proxy-status.sh [OPTIONS]
  Windows       get-istio-proxy-status.bat [OPTIONS]
  PowerShell    .\get-istio-proxy-status.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Only this pod (default: every proxy)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./get-istio-proxy-status.sh
    ./get-istio-proxy-status.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde
  Windows
    get-istio-proxy-status.bat
    get-istio-proxy-status.bat --namespace demo --pod grocery-api-7c9d8b6f5-abcde

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  istioctl proxy-status <pod>.<ns>
  istioctl proxy-status

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs istioctl of the same minor version as the control plane
  (check-istioctl).
  SYNCED: the proxy has the current configuration. STALE: istiod sent an
  update that the proxy has not acknowledged - usually a network problem
  between the pod and istiod.
  With --pod the output compares istiod's view with the proxy's, section by
  section.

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
  get-istio-proxies, get-istio-proxy-config, analyze-istio, verify-istiod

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
Initialize-Tk @{ Name = 'get-istio-proxy-status'; Purpose = 'Show whether every proxy has received the latest configuration from istiod (SYNCED or STALE).'; Deps = 'kubectl istioctl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 0 'Only this pod (default: every proxy)'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['pod']) {
        Invoke-TkIstioctl @('proxy-status', "$($Opt['pod']).$(Get-TkVal 'NS')")
    } else {
        Invoke-TkIstioctl @('proxy-status')
    }
}

Start-Tk { Invoke-Main }
