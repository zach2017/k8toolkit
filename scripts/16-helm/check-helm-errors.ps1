# =============================================================================
# check-helm-errors.ps1 - Find releases that are failed or stuck and explain how to recover.
#
# Category  : 16-helm (Helm)
# Operation : read-only
# Help      : .\check-helm-errors.ps1 --help   (or check-helm-errors.bat /?)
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
  check-helm-errors  (version 1.0.0, category 16-helm)

PURPOSE
  Find releases that are failed or stuck and explain how to recover.

SIMPLE EXPLANATION
  Errors are the incident reports of the store: something went wrong and
  somebody wrote down what they saw. This script inspects the errors and
  tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-helm-errors.sh [OPTIONS]
  Windows       check-helm-errors.bat [OPTIONS]
  PowerShell    .\check-helm-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --release VALUE       Look closely at this release
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --all-namespaces      Search every namespace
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
    ./check-helm-errors.sh --all-namespaces
    ./check-helm-errors.sh --namespace demo --release demo-release
    ./check-helm-errors.sh --all-namespaces --output json --fail-on-warning
  Windows
    check-helm-errors.bat --all-namespaces
    check-helm-errors.bat --namespace demo --release demo-release
    check-helm-errors.bat --all-namespaces --output json --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm version --short
  helm list --failed --short [--all-namespaces] [--namespace=<ns>]
  helm list --pending --short [--all-namespaces] [--namespace=<ns>]
  helm list --uninstalling --short [--all-namespaces] [--namespace=<ns>]
  helm status <release> --namespace=<ns>
  helm history <release> --namespace=<ns> --max=5

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  list secrets (Helm release records) in the namespaces you check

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
  get-helm-release-history, rollback-helm-release, get-recent-errors,
  diagnose-helm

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
Initialize-Tk @{ Name = 'check-helm-errors'; Purpose = 'Find releases that are failed or stuck and explain how to recover.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 0 'Look closely at this release'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'all-namespaces' 'flag' '' '' 0 'Search every namespace'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Helm error check')
    Invoke-TkField @('Scope', "$(Get-TkVal 'NS')")
    Invoke-TkShow @('Helm version', 'x', 'helm', 'version', '--short')
    $a = @('No release is in state ''failed''', 'empty', '', '13', 'These releases failed during install, upgrade or rollback.', 'get-helm-release-status get-helm-release-history rollback-helm-release', 'h', 'list', '--failed', '--short')
    if ($Opt['all-namespaces']) { $a += '--all-namespaces' }
    if (-not $Opt['all-namespaces']) { $a += "--namespace=$(Get-TkVal 'NS')" }
    Invoke-TkWcheck $a
    $a = @('No release is stuck in a pending state', 'empty', '', '13', 'A Helm command was interrupted (Ctrl+C, timeout, lost connection) and left the release locked. New upgrades answer ''another operation is in progress''.', 'get-helm-release-history rollback-helm-release uninstall-helm-release', 'h', 'list', '--pending', '--short')
    if ($Opt['all-namespaces']) { $a += '--all-namespaces' }
    if (-not $Opt['all-namespaces']) { $a += "--namespace=$(Get-TkVal 'NS')" }
    Invoke-TkWcheck $a
    $a = @('No release is half uninstalled', 'empty', '', '13', 'An uninstall did not finish.', 'uninstall-helm-release', 'h', 'list', '--uninstalling', '--short')
    if ($Opt['all-namespaces']) { $a += '--all-namespaces' }
    if (-not $Opt['all-namespaces']) { $a += "--namespace=$(Get-TkVal 'NS')" }
    Invoke-TkWcheck $a
    if ($Opt['release']) {
        Invoke-TkSection @("Release $($Opt['release'])")
        Invoke-TkEvidence @('Status', 'h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')")
        Invoke-TkEvidence @('Last revisions', 'h', 'history', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')", '--max=5')
        Invoke-TkCatalog @('join', 'h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')", '--', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning')
    }
    Invoke-TkSection @('How to recover')
    Invoke-TkInfoline @('failed after an UPGRADE: the previous pods usually still run. Fix the values and upgrade again, or run rollback-helm-release.')
    Invoke-TkInfoline @('failed after a first INSTALL: run uninstall-helm-release, fix the cause, install again.')
    Invoke-TkInfoline @('pending-install / pending-upgrade: run rollback-helm-release (or uninstall-helm-release for a first install) to clear the lock.')
    Invoke-TkInfoline @('''invalid ownership metadata'' or ''already exists'': an object with that name was created outside this release. Delete it, or rename your release.')
    Invoke-TkInfoline @('''no matches for kind'': a CRD is missing. Helm installs CRDs only on first install and never upgrades them; install the CRDs first.')
    Invoke-TkInfoline @('''timed out waiting for the condition'': pods did not become Ready in time. Look at get-pod-errors, then raise --timeout if the application is just slow.')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
