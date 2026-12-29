# =============================================================================
# get-ingress-logs.ps1 - Print the logs of the Istio ingress gateway pods.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : .\get-ingress-logs.ps1 --help   (or get-ingress-logs.bat /?)
#
# Generated from registry/08-logs.yaml by tools/generate.py.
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
  get-ingress-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Print the logs of the Istio ingress gateway pods.

SIMPLE EXPLANATION
  The Istio gateway is like the main entrance with a security desk: every
  visitor comes in here and is sent to the right department. This script
  reads the current Istio gateways and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - A request from outside the cluster fails and you want to see whether it
    reached the gateway.
  - You are looking for 404, 502, 503 or 504 answers at the edge.

USAGE
  Linux/macOS   ./get-ingress-logs.sh [OPTIONS]
  Windows       get-ingress-logs.bat [OPTIONS]
  PowerShell    .\get-ingress-logs.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --selector VALUE      Label selector of the gateway pods [default: profile
                        ISTIO_GATEWAY_SELECTOR]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --since VALUE         Only logs newer than this, for example 30m
  --since-time VALUE    Only logs after this RFC 3339 time
  --tail VALUE          Number of most recent lines [default: 200]
  --previous            Read the logs of the previous (crashed) container
  --timestamps          Add a timestamp to every line
  --container VALUE     Container name (default: the pod's first container)
  --all-containers      Include every container of the pod
  --search VALUE        Only lines that match this text or regular
                        expression
  --exclude VALUE       Drop lines that match this text or regular
                        expression
  --severity VALUE      Only lines of this log level
  --max-pods VALUE      Read at most this many pods [default: 20]
  --no-mask             Show log lines exactly as written (by default values
                        that look like passwords or tokens are replaced with
                        ***)
  --follow              Keep streaming new lines until Ctrl+C
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json (default: profile value,
                        else text)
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
    ./get-ingress-logs.sh --since 15m
    ./get-ingress-logs.sh --search ' 50[0-9] | 40[0-9] ' --since 30m
    ./get-ingress-logs.sh --namespace aks-istio-ingress --selector istio=aks-istio-ingressgateway-external
  Windows
    get-ingress-logs.bat --since 15m
    get-ingress-logs.bat --search ' 50[0-9] | 40[0-9] ' --since 30m
    get-ingress-logs.bat --namespace aks-istio-ingress --selector istio=aks-istio-ingressgateway-external

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  kubectl logs --selector=<labels> [--since --tail --previous --timestamps -c <container>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The namespace and selector default to ISTIO_GATEWAY_NAMESPACE and
  ISTIO_GATEWAY_SELECTOR of the active profile.
  No line for a request means it never reached the gateway: check DNS, the
  load balancer and the port.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list pods
  get pods/log

COMMON ERRORS
  - No logs because the container has not started: see get-pod-events.
  - 'previous terminated container not found': the container never
    restarted; run without --previous.
  - Forbidden (exit 5): your account needs the pods/log permission in this
    namespace.
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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
  get-ingress-gateway-status, check-gateway-routes,
  diagnose-ingress-gateway, diagnose-404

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/cluster-administration/logging/
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_logs/
============================================================
'@
Initialize-Tk @{ Name = 'get-ingress-logs'; Purpose = 'Print the logs of the Istio ingress gateway pods.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'selector' 'value' '@CFG:ISTIO_GATEWAY_SELECTOR' 'selector' 0 'Label selector of the gateway pods'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'since' 'value' '' 'duration' 0 'Only logs newer than this, for example 30m'
Add-TkArg 'since-time' 'value' '' 'time' 0 'Only logs after this RFC 3339 time'
Add-TkArg 'tail' 'value' '200' 'int' 0 'Number of most recent lines'
Add-TkArg 'previous' 'flag' '' '' 0 'Read the logs of the previous (crashed) container'
Add-TkArg 'timestamps' 'flag' '' '' 0 'Add a timestamp to every line'
Add-TkArg 'container' 'value' '' 'k8sname' 0 'Container name (default: the pod''s first container)'
Add-TkArg 'all-containers' 'flag' '' '' 0 'Include every container of the pod'
Add-TkArg 'search' 'value' '' 'regex' 0 'Only lines that match this text or regular expression'
Add-TkArg 'exclude' 'value' '' 'regex' 0 'Drop lines that match this text or regular expression'
Add-TkArg 'severity' 'value' '' 'enum:ERROR,WARN,INFO,DEBUG' 0 'Only lines of this log level'
Add-TkArg 'max-pods' 'value' '20' 'posint' 0 'Read at most this many pods'
Add-TkArg 'no-mask' 'flag' '' '' 0 'Show log lines exactly as written (by default values that look like passwords or tokens are replaced with ***)'
Add-TkArg 'follow' 'flag' '' '' 0 'Keep streaming new lines until Ctrl+C'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json' 0 'Output format: text, json (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not $Opt['namespace']) { $Opt['namespace'] = "$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')" }
    Invoke-TkLogs @('selector', "$($Opt['selector'])")
}

Start-Tk { Invoke-Main }
