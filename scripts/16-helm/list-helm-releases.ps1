# =============================================================================
# list-helm-releases.ps1 - List Helm releases with status, chart and app version, including failed and pending ones.
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : .\list-helm-releases.ps1 --help   (or list-helm-releases.bat /?)
#
# Generated from registry/16-helm.yaml by tools/generate.py.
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
  list-helm-releases  (version 1.0.0, category 16-helm)

PURPOSE
  List Helm releases with status, chart and app version, including failed
  and pending ones.

SIMPLE EXPLANATION
  Helm is like a store setup package: one box that contains the shelves, the
  signs and the instructions, installed in one go. This script lists the
  Helm releases that exist right now.

WHEN TO USE
  - You want an overview of the Helm releases.
  - You need a name to pass to another script.

USAGE
  Linux/macOS   ./list-helm-releases.sh [OPTIONS]
  Windows       list-helm-releases.bat [OPTIONS]
  PowerShell    .\list-helm-releases.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --filter VALUE        Only releases whose name matches this regular
                        expression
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
    ./list-helm-releases.sh --namespace demo
    ./list-helm-releases.sh --all-namespaces
    ./list-helm-releases.sh --all-namespaces --filter keycloak
  Windows
    list-helm-releases.bat --namespace demo
    list-helm-releases.bat --all-namespaces
    list-helm-releases.bat --all-namespaces --filter keycloak

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  helm list [--all] [--all-namespaces] [--namespace=<ns>] [--filter=<filter>]
  --time-format=2006-01-02T15:04:05Z07:00

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  STATUS deployed is the healthy state. failed, pending-install,
  pending-upgrade and uninstalling need attention: see check-helm-errors.
  Helm 4 lists releases in every state by default; on Helm 3 the script adds
  --all to get the same result.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  list secrets in the namespace (Helm keeps its release records in Secrets)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-helm-release-status, get-helm-release-history, check-helm-errors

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
  docs/12-Helm-Command-Reference.md
  https://helm.sh/docs/
  https://helm.sh/docs/topics/charts/
  https://helm.sh/docs/chart_best_practices/
  https://helm.sh/docs/faq/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'list-helm-releases'; Purpose = 'List Helm releases with status, chart and app version, including failed and pending ones.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'filter' 'value' '' 'regex' 0 'Only releases whose name matches this regular expression'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['hmajor'] = Get-TkValue @('fn', 'tk_helm_major')
    if ("$($Opt['hmajor'])" -ceq '3') {
        $Opt['h3'] = 'true'
    }
    $a = @('h', 'list')
    if ($Opt['h3']) { $a += '--all' }
    if ($Opt['all-namespaces']) { $a += '--all-namespaces' }
    if (-not $Opt['all-namespaces']) { $a += "--namespace=$(Get-TkVal 'NS')" }
    if ($Opt['filter']) { $a += "--filter=$($Opt['filter'])" }
    $a += '--time-format=2006-01-02T15:04:05Z07:00'
    Invoke-TkPrint $a
}

Start-Tk { Invoke-Main }
