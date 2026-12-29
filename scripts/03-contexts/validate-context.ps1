# =============================================================================
# validate-context.ps1 - Check that a context exists, reaches its cluster and can sign in.
#
# Category  : 03-contexts (Kubernetes Contexts)
# Operation : read-only
# Help      : .\validate-context.ps1 --help   (or validate-context.bat /?)
#
# Generated from registry/03-contexts.yaml by tools/generate.py.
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
  validate-context  (version 1.0.0, category 03-contexts)

PURPOSE
  Check that a context exists, reaches its cluster and can sign in.

SIMPLE EXPLANATION
  A context is like the key ring for one particular store: it says which
  store you are talking to and who you are there. This script checks the
  contexts against the rules before anything is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-context.sh [OPTIONS]
  Windows       validate-context.bat [OPTIONS]
  PowerShell    .\validate-context.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Context to validate (default: the one in use)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./validate-context.sh
    ./validate-context.sh --output json
  Windows
    validate-context.bat
    validate-context.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl auth whoami -o jsonpath={.status.userInfo.username}

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on /readyz
  create selfsubjectreviews

COMMON ERRORS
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
  list-contexts, check-kubeconfig, check-cluster-access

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
  https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/
  https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/
============================================================
'@
Initialize-Tk @{ Name = 'validate-context'; Purpose = 'Check that a context exists, reaches its cluster and can sign in.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'ctx' 0 'Context to validate (default: the one in use)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ($Opt['name']) {
        $Opt['context'] = "$($Opt['name'])"
    }
    Invoke-TkLreport @('Context validation')
    Invoke-TkField @('Context', "$(Get-TkVal 'CTX')")
    Invoke-TkCheck @('The context exists in the kubeconfig', 'ok', '', '14', 'The kubeconfig has no context with this name.', 'list-contexts', 'fn', 'tk_context_exists')
    Invoke-TkShow @('Cluster address', 'fn', 'tk_server_url')
    Invoke-TkCheck @('The cluster answers', 'ok', '', '4', 'The API server behind this context did not answer.', 'check-cluster-access check-cluster-connectivity', 'k', 'get', '--raw=/readyz')
    Invoke-TkCheck @('Sign-in works', 'nonempty', '', '10', 'The cluster answered but did not accept your credentials. Refresh them (AKS: get-aks-credentials).', 'azure-login get-aks-credentials', 'k', 'auth', 'whoami', '-o', 'jsonpath={.status.userInfo.username}')
    Invoke-TkShow @('Default namespace of the context', 'fn', 'tk_effective_namespace')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
