# =============================================================================
# get-keycloak-errors.ps1 - Collect signs of trouble in Keycloak - unready pods, restarts, warning events and known error patterns in the log.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : read-only
# Help      : .\get-keycloak-errors.ps1 --help   (or get-keycloak-errors.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  get-keycloak-errors  (version 1.0.0, category 24-keycloak)

PURPOSE
  Collect signs of trouble in Keycloak - unready pods, restarts, warning
  events and known error patterns in the log.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script reads
  the current Keycloak servers and shows them, so you can see what exists
  and how it is doing.

WHEN TO USE
  - You want to see the current Keycloak servers.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-keycloak-errors.sh [OPTIONS]
  Windows       get-keycloak-errors.bat [OPTIONS]
  PowerShell    .\get-keycloak-errors.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --since VALUE         How far back to look [default: 30m]
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./get-keycloak-errors.sh --namespace demo
    ./get-keycloak-errors.sh --namespace demo --output json
  Windows
    get-keycloak-errors.bat --namespace demo
    get-keycloak-errors.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get events -o go-template=<fields>
  kubectl logs --selector=app.kubernetes.io/name=keycloak --container=keycloak --since=<since>
  --tail=3000 --prefix
  kubectl logs --selector=app.kubernetes.io/name=keycloak --container=keycloak --since=<since>
  --tail=3000

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Confirmed errors are what Keycloak or Kubernetes reported; the 'known
  problems' section adds possible causes, clearly marked as possibilities.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list events
  get pods/log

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
  get-keycloak-logs, get-keycloak-status, check-keycloak-database,
  diagnose-keycloak, summarize-errors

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'get-keycloak-errors'; Purpose = 'Collect signs of trouble in Keycloak - unready pods, restarts, warning events and known error patterns in the log.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'since' 'value' '30m' 'duration' 0 'How far back to look'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_not_ready_pods = (@'
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Keycloak errors')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Period', "last $($Opt['since'])")
    Invoke-TkCheck @('Every Keycloak pod is ready', 'empty', '', '15', 'Pods that are not ready.', 'get-keycloak-pods describe-pod', 'tpl', $Tpl_not_ready_pods, 'pods', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkWcheck @('No container restarts', 'empty', '', '20', 'Keycloak containers have restarted. Look at the previous log (get-previous-logs).', 'get-previous-logs get-pod-restarts', 'tpl', '{{range .items}}{{$p := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 0}}{{$p}}/{{.name}}: {{.restartCount}} restart(s){{"\n"}}{{end}}{{end}}{{end}}', 'pods', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkWcheck @('No warning events', 'empty', '', '20', 'Warning events found.', 'get-namespace-events', 'tpl', $Tpl_warn_events, 'events')
    Invoke-TkWcheck @('No error lines in the log', 'empty', '', '20', 'Keycloak logged errors.', 'get-keycloak-logs summarize-errors', 'last', '15', 'grep', ' (ERROR|FATAL) ', 'kn', 'logs', '--selector=app.kubernetes.io/name=keycloak', '--container=keycloak', "--since=$($Opt['since'])", '--tail=3000', '--prefix')
    Invoke-TkSection @('Known problems in the log')
    Invoke-TkCatalog @('kn', 'logs', '--selector=app.kubernetes.io/name=keycloak', '--container=keycloak', "--since=$($Opt['since'])", '--tail=3000')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
