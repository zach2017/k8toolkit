# =============================================================================
# get-java-application-logs.ps1 - Show the logs of one application (all its pods), with passwords and tokens masked.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : read-only
# Help      : .\get-java-application-logs.ps1 --help   (or get-java-application-logs.bat /?)
#
# Generated from registry/30-java-deploy.yaml by tools/generate.py.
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
  get-java-application-logs  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Show the logs of one application (all its pods), with passwords and tokens
  masked.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script reads the
  current Java applications and shows them, so you can see what exists and
  how it is doing.

WHEN TO USE
  - You want to see the current Java applications.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-java-application-logs.sh --name VALUE [OPTIONS]
  Windows       get-java-application-logs.bat --name VALUE [OPTIONS]
  PowerShell    .\get-java-application-logs.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --since VALUE         Only logs newer than this, for example 30m
  --tail VALUE          Number of most recent lines [default: 200]
  --previous            Read the logs of the previous (crashed) container
  --follow              Keep streaming new lines until Ctrl+C
  --search VALUE        Only lines that match this text or regular
                        expression
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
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
    ./get-java-application-logs.sh --namespace demo --name java-api-server
    ./get-java-application-logs.sh --namespace demo --name java-web-client --since 15m --search ERROR
    ./get-java-application-logs.sh --namespace demo --name java-admin --search security-event
    ./get-java-application-logs.sh --namespace demo --name java-api-server --follow
  Windows
    get-java-application-logs.bat --namespace demo --name java-api-server
    get-java-application-logs.bat --namespace demo --name java-web-client --since 15m --search ERROR
    get-java-application-logs.bat --namespace demo --name java-admin --search security-event
    get-java-application-logs.bat --namespace demo --name java-api-server --follow

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: get-java-logs --app <name> --namespace <ns> [--since=<since>] [--tail=<tail>]
  [--previous] [--follow] [--search=<search>]

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  --previous shows the logs of the container that crashed before the current
  one started: the place to look after a CrashLoopBackOff.
  The applications never log tokens or secrets; the masking is a second
  safety net.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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

RELATED SCRIPTS
  get-java-logs, get-java-application-errors, get-java-application-status,
  diagnose-java-startup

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
  docs/23-Java25-Spring-Boot.md
  https://helm.sh/docs/helm/helm_upgrade/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://docs.spring.io/spring-boot/reference/actuator/endpoints.html
============================================================
'@
Initialize-Tk @{ Name = 'get-java-application-logs'; Purpose = 'Show the logs of one application (all its pods), with passwords and tokens masked.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'since' 'value' '' 'duration' 0 'Only logs newer than this, for example 30m'
Add-TkArg 'tail' 'value' '200' 'int' 0 'Number of most recent lines'
Add-TkArg 'previous' 'flag' '' '' 0 'Read the logs of the previous (crashed) container'
Add-TkArg 'follow' 'flag' '' '' 0 'Keep streaming new lines until Ctrl+C'
Add-TkArg 'search' 'value' '' 'regex' 0 'Only lines that match this text or regular expression'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('get-java-logs', '--app', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')")
    if ($Opt['since']) { $a += "--since=$($Opt['since'])" }
    if ($Opt['tail']) { $a += "--tail=$($Opt['tail'])" }
    if ($Opt['previous']) { $a += '--previous' }
    if ($Opt['follow']) { $a += '--follow' }
    if ($Opt['search']) { $a += "--search=$($Opt['search'])" }
    Invoke-TkCall $a
}

Start-Tk { Invoke-Main }
