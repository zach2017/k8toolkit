# =============================================================================
# diagnose-keycloak.ps1 - Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-keycloak.ps1 --help   (or diagnose-keycloak.bat /?)
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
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
  diagnose-keycloak  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose Keycloak - pods, database, Secrets, health endpoints and its
  public address.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-keycloak.sh [OPTIONS]
  Windows       diagnose-keycloak.bat [OPTIONS]
  PowerShell    .\diagnose-keycloak.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./diagnose-keycloak.sh
    ./diagnose-keycloak.sh --output markdown --output-file ./reports/keycloak-diagnosis.md
  Windows
    diagnose-keycloak.bat
    diagnose-keycloak.bat --output markdown --output-file .\reports/keycloak-diagnosis.md

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=keycloak -o go-template=<fields>
  kubectl get secret keycloak-admin -o name
  kubectl get secret keycloak-db -o name
  kubectl get statefulsets --namespace=<postgres_namespace>
  --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The last two checks ask Keycloak itself through its pod; they show UNKNOWN
  when the pod does not run.
  Sign-in problems of users are in Keycloak's events: get-keycloak-events.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list pods
  get, list secret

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
  get-keycloak-status, get-keycloak-errors, check-keycloak-database,
  check-keycloak-issuer, diagnose-oidc, diagnose-postgresql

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
  https://kubernetes.io/docs/tasks/debug/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/
  https://istio.io/latest/docs/ops/common-problems/
  https://keda.sh/docs/latest/troubleshooting/
============================================================
'@
Initialize-Tk @{ Name = 'diagnose-keycloak'; Purpose = 'Diagnose Keycloak - pods, database, Secrets, health endpoints and its public address.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_sts_not_ready = (@'
{{if not .items}}none found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_waiting = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_restarts = (@'
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
'@) -replace "`r", ''

$Tpl_warn_events = (@'
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Keycloak diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Keycloak is installed and every replica is ready', 'empty', '', '15', 'Keycloak is missing or not ready. While it starts (up to two minutes) that is normal.', 'get-keycloak-status get-keycloak-logs', 'tpl', $Tpl_sts_not_ready, 'statefulsets', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('No Keycloak container is blocked', 'empty', '', '15', 'CreateContainerConfigError: a Secret is missing (keycloak-admin, keycloak-db). CrashLoopBackOff: usually the database - wrong password or not reachable.', 'check-keycloak-prerequisites check-keycloak-database', 'tpl', $Tpl_waiting, 'pods', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('Secret keycloak-admin exists', 'ok', '', '6', 'The first administrator''s Secret is missing.', 'create-keycloak-admin-secret', 'kn', 'get', 'secret', 'keycloak-admin', '-o', 'name')
    Invoke-TkCheck @('Secret keycloak-db exists', 'ok', '', '6', 'The database credentials are missing in Keycloak''s namespace.', 'create-postgresql-secret', 'kn', 'get', 'secret', 'keycloak-db', '-o', 'name')
    Invoke-TkCheck @('PostgreSQL is ready', 'empty', '', '15', 'Keycloak''s database is not ready: Keycloak cannot start or answers with errors.', 'diagnose-postgresql get-postgresql-status', 'ctpl', $Tpl_sts_not_ready, 'statefulsets', "--namespace=$(Get-TkVal 'CFG.POSTGRES_NAMESPACE')", '--selector=app.kubernetes.io/name=postgresql')
    Invoke-TkWcheck @('Keycloak did not restart often', 'empty', '', '20', 'Many restarts: out of memory, or the liveness probe gives up during a slow start.', 'diagnose-oom get-previous-logs', 'tpl', $Tpl_restarts, 'pods', '--selector=app.kubernetes.io/name=keycloak')
    Invoke-TkCheck @('Keycloak reports ready on its management port', 'match', 'UP', '15', 'The readiness endpoint (port 9000, /health/ready) does not report UP - typically the database connection.', 'get-keycloak-readiness check-keycloak-database', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'health', 'ready')
    Invoke-TkCheck @('The realm''s issuer is the public address', 'eq', "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$(Get-TkVal 'CFG.KEYCLOAK_REALM')", '8', 'Keycloak announces another issuer than applications expect. Tokens will be refused (401) because the ''iss'' claim does not match. Fix the hostname setting, not the applications.', 'check-keycloak-hostname check-keycloak-issuer', 'fn', 'tk_kc', "$(Get-TkVal 'NS')", 'oidc', "$(Get-TkVal 'CFG.KEYCLOAK_REALM')", 'issuer')
    Invoke-TkWcheck @('No recent warning events', 'empty', '', '20', 'Warnings in Keycloak''s namespace.', 'get-keycloak-errors get-namespace-events', 'last', '8', 'tpl', $Tpl_warn_events, 'events', '--field-selector=type=Warning', '--sort-by=.lastTimestamp')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
