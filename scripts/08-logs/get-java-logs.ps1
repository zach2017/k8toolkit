# =============================================================================
# get-java-logs.ps1 - Print the logs of one of the Java demonstration applications.
#
# Category  : 08-logs (Logs)
# Operation : read-only
# Help      : .\get-java-logs.ps1 --help   (or get-java-logs.bat /?)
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
  get-java-logs  (version 1.0.0, category 08-logs)

PURPOSE
  Print the logs of one of the Java demonstration applications.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script reads the
  current Java applications and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current Java applications.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-java-logs.sh --app VALUE [OPTIONS]
  Windows       get-java-logs.bat --app VALUE [OPTIONS]
  PowerShell    .\get-java-logs.ps1 --app VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --app VALUE           Application name, for example java-api-server

OPTIONAL ARGUMENTS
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
    ./get-java-logs.sh --namespace demo --app java-api-server --since 15m
    ./get-java-logs.sh --namespace demo --app java-web-client --severity ERROR --tail 500
  Windows
    get-java-logs.bat --namespace demo --app java-api-server --since 15m
    get-java-logs.bat --namespace demo --app java-web-client --severity ERROR --tail 500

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
  The applications are selected by the label app.kubernetes.io/name, which
  the toolkit's Helm chart sets.
  A Java stack trace spans many lines; --severity ERROR keeps the exception
  line, 'Caused by:' lines and stack frames.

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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-java-application-status, diagnose-java-startup, check-java-health,
  get-application-errors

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
Initialize-Tk @{ Name = 'get-java-logs'; Purpose = 'Print the logs of one of the Java demonstration applications.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'app' 'value' '' 'k8sname' 1 'Application name, for example java-api-server'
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
    Invoke-TkLogs @('selector', "app.kubernetes.io/name=$($Opt['app'])")
}

Start-Tk { Invoke-Main }
