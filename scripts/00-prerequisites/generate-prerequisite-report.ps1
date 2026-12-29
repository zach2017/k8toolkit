# =============================================================================
# generate-prerequisite-report.ps1 - Write a full report of tools, versions, system resources and cluster access.
#
# Category  : 00-prerequisites (Prerequisites and Environment)
# Operation : local (no cluster change)
# Help      : .\generate-prerequisite-report.ps1 --help   (or generate-prerequisite-report.bat /?)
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
  generate-prerequisite-report  (version 1.0.0, category 00-prerequisites)

PURPOSE
  Write a full report of tools, versions, system resources and cluster
  access.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-prerequisite-report.sh [OPTIONS]
  Windows       generate-prerequisite-report.bat [OPTIONS]
  PowerShell    .\generate-prerequisite-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --skip-cluster        Do not contact the cluster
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
    ./generate-prerequisite-report.sh
    ./generate-prerequisite-report.sh --output json
    ./generate-prerequisite-report.sh --output html --output-file ./reports/prerequisites.html
    ./generate-prerequisite-report.sh --skip-cluster --output markdown
  Windows
    generate-prerequisite-report.bat
    generate-prerequisite-report.bat --output json
    generate-prerequisite-report.bat --output html --output-file .\reports/prerequisites.html
    generate-prerequisite-report.bat --skip-cluster --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz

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
  None, unless the cluster part runs: then get on /readyz and /version.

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
  check-prerequisites, get-tool-versions, generate-cluster-report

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
Initialize-Tk @{ Name = 'generate-prerequisite-report'; Purpose = 'Write a full report of tools, versions, system resources and cluster access.'; Deps = '' } $TkHelp
Add-TkArg 'skip-cluster' 'flag' '' '' 0 'Do not contact the cluster'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Prerequisite report')
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkField @('Profile', "$(Get-TkVal 'CFG.PLATFORM')")
    Invoke-TkSection @('System')
    Invoke-TkShow @('Operating system', 'fn', 'tk_os_info', 'pretty')
    Invoke-TkShow @('CPU architecture', 'fn', 'tk_os_info', 'arch')
    Invoke-TkShow @('Shell', 'fn', 'tk_os_info', 'shell')
    Invoke-TkShow @('CPU count', 'fn', 'tk_cpu_count')
    Invoke-TkShow @('Total memory (MB)', 'fn', 'tk_mem_total_mb')
    Invoke-TkShow @('Available memory (MB)', 'fn', 'tk_mem_available_mb')
    Invoke-TkShow @('Free disk space here (MB)', 'fn', 'tk_disk_available_mb', '.')
    Invoke-TkCheck @('Operating system and CPU are supported', 'ok', '', '16', 'Untested combination.', 'check-operating-system', 'fn', 'tk_os_info', 'supported')
    Invoke-TkSection @('Tools')
    Invoke-TkEvidence @('Tool inventory (tool, need, installed, minimum, status, used for, path)', 'fn', 'tk_tools_table', 'all')
    Invoke-TkCheck @('kubectl', 'ok', '', '3', 'Required.', 'check-kubectl', 'fn', 'tk_tool_at_least', 'kubectl')
    Invoke-TkCheck @('Helm', 'ok', '', '3', 'Required.', 'check-helm', 'fn', 'tk_tool_at_least', 'helm')
    Invoke-TkCheck @('curl', 'ok', '', '3', 'Required.', 'check-curl', 'fn', 'tk_tool_at_least', 'curl')
    Invoke-TkCheck @('OpenSSL', 'ok', '', '3', 'Required.', 'check-openssl', 'fn', 'tk_tool_at_least', 'openssl')
    if (-not $Opt['skip-cluster']) {
        Invoke-TkSection @('Cluster')
        Invoke-TkShow @('Context', 'fn', 'tk_context_name')
        Invoke-TkWcheck @('The API server answers', 'ok', '', '4', 'The cluster was not reachable from this computer.', 'check-cluster-access', 'k', 'get', '--raw=/readyz')
        Invoke-TkShow @('Cluster version', 'fn', 'tk_k8s_server_version')
        Invoke-TkWcheck @('kubectl version skew', 'ok', '', '8', 'kubectl and the cluster differ by more than one minor version.', 'check-version-compatibility', 'fn', 'tk_k8s_skew')
    }
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
