# =============================================================================
# get-istio-listeners.ps1 - Show the listeners (the ports the proxy accepts traffic on) of one pod's sidecar proxy.
#
# Category  : 20-istio (Istio (installation and management))
# Operation : read-only
# Help      : .\get-istio-listeners.ps1 --help   (or get-istio-listeners.bat /?)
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
  get-istio-listeners  (version 1.0.0, category 20-istio)

PURPOSE
  Show the listeners (the ports the proxy accepts traffic on) of one pod's
  sidecar proxy.

SIMPLE EXPLANATION
  A listener is a door the doorman watches. If no listener exists for a
  port, traffic to that port is not handled by the mesh rules.

WHEN TO USE
  - You want to see the current Istio components.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-istio-listeners.sh --pod VALUE [OPTIONS]
  Windows       get-istio-listeners.bat --pod VALUE [OPTIONS]
  PowerShell    .\get-istio-listeners.ps1 --pod VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --pod VALUE           Pod name (see get-istio-proxies)

OPTIONAL ARGUMENTS
  --port VALUE          Only this port
  --format VALUE        Output detail [default: short]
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
    ./get-istio-listeners.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde
    ./get-istio-listeners.sh --namespace demo --pod grocery-api-7c9d8b6f5-abcde --format json
  Windows
    get-istio-listeners.bat --namespace demo --pod grocery-api-7c9d8b6f5-abcde
    get-istio-listeners.bat --namespace demo --pod grocery-api-7c9d8b6f5-abcde --format json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  istioctl proxy-config listener <pod>.<ns> --output=<format> [--port=<port>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs istioctl of the same minor version as the control plane
  (check-istioctl).
  This is what the proxy really has in memory, which is the final truth when
  a rule does not seem to apply.
  For the ingress gateway use its pod name and the gateway namespace
  (istio-ingress by default).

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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-istio-proxy-status, get-istio-proxy-config, get-istio-proxies,
  analyze-istio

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
Initialize-Tk @{ Name = 'get-istio-listeners'; Purpose = 'Show the listeners (the ports the proxy accepts traffic on) of one pod''s sidecar proxy.'; Deps = 'kubectl istioctl' } $TkHelp
Add-TkArg 'pod' 'value' '' 'k8sname' 1 'Pod name (see get-istio-proxies)'
Add-TkArg 'port' 'value' '' 'port' 0 'Only this port'
Add-TkArg 'format' 'value' 'short' 'enum:short,json,yaml' 0 'Output detail'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('proxy-config', 'listener', "$($Opt['pod']).$(Get-TkVal 'NS')", "--output=$($Opt['format'])")
    if ($Opt['port']) { $a += "--port=$($Opt['port'])" }
    Invoke-TkIstioctl $a
}

Start-Tk { Invoke-Main }
