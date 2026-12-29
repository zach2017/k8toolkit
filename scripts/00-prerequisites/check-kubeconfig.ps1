# =============================================================================
# check-kubeconfig.ps1 - Check that a kubeconfig exists, is readable and has a usable current context.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\check-kubeconfig.ps1 --help   (or check-kubeconfig.bat /?)
#
# Generated from registry/00-prerequisites.yaml by tools/generate.py.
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
  check-kubeconfig  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Check that a kubeconfig exists, is readable and has a usable current
  context.

SIMPLE EXPLANATION
  A context is like the key ring for one particular store: it says which
  store you are talking to and who you are there. This script inspects the
  contexts and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-kubeconfig.sh [OPTIONS]
  Windows       check-kubeconfig.bat [OPTIONS]
  PowerShell    .\check-kubeconfig.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./check-kubeconfig.sh
    ./check-kubeconfig.sh --output json
  Windows
    check-kubeconfig.bat
    check-kubeconfig.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl config view -o name
  kubectl config get-contexts -o name

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).
  Optional: kubectl.

REQUIRED PERMISSIONS
  None in the cluster (reads the local kubeconfig only).

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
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
  list-contexts, validate-context, check-cluster-access, backup-kubeconfig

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
  docs/03-Tool-Installation.md
  https://kubernetes.io/docs/tasks/tools/
  https://helm.sh/docs/intro/install/
============================================================
'@
Initialize-Tk @{ Name = 'check-kubeconfig'; Purpose = 'Check that a kubeconfig exists, is readable and has a usable current context.'; Deps = '' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Kubeconfig check')
    Invoke-TkCheck @('kubectl is installed', 'ok', '', '3', 'kubectl is needed to read the kubeconfig.', 'check-kubectl', 'fn', 'tk_tool_version', 'kubectl')
    Invoke-TkShow @('Kubeconfig file(s)', 'fn', 'tk_kubeconfig_files')
    Invoke-TkCheck @('Kubeconfig can be read', 'ok', '', '14', 'kubectl could not parse the kubeconfig. Check the file and the KUBECONFIG variable.', 'list-contexts', 'k', 'config', 'view', '-o', 'name')
    Invoke-TkCheck @('At least one context is defined', 'lines-ge', '1', '14', 'The kubeconfig has no contexts. Get credentials first (AKS: get-aks-credentials, Kind: get-kind-kubeconfig).', 'list-contexts get-aks-credentials get-kind-kubeconfig', 'k', 'config', 'get-contexts', '-o', 'name')
    Invoke-TkShow @('Context that will be used', 'fn', 'tk_context_name')
    Invoke-TkCheck @('The selected context exists', 'ok', '', '14', 'The context named by --context, KUBE_CONTEXT or the profile is not in the kubeconfig.', 'list-contexts validate-context', 'fn', 'tk_context_exists')
    Invoke-TkSkip @('Kubeconfig file permissions', 'this check is made by the .sh version (Linux and macOS); on Windows review the access list (ACL) of the file')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
