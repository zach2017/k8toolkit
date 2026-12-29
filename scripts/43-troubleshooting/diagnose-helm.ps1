# =============================================================================
# diagnose-helm.ps1 - Diagnose a Helm release - status, last operation, and whether the objects it created are healthy.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : .\diagnose-helm.ps1 --help   (or diagnose-helm.bat /?)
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
  diagnose-helm  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a Helm release - status, last operation, and whether the objects
  it created are healthy.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-helm.sh --release VALUE [OPTIONS]
  Windows       diagnose-helm.bat --release VALUE [OPTIONS]
  PowerShell    .\diagnose-helm.ps1 --release VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --release VALUE       Helm release name

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./diagnose-helm.sh --namespace demo --release java-api-server
    ./diagnose-helm.sh --namespace identity --release keycloak
  Windows
    diagnose-helm.bat --namespace demo --release java-api-server
    diagnose-helm.bat --namespace identity --release keycloak

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  helm status <release> --namespace=<ns>
  helm history <release> --namespace=<ns>
  kubectl get deployments --selector=app.kubernetes.io/instance=<release> -o go-template=<fields>
  kubectl get statefulsets --selector=app.kubernetes.io/instance=<release> -o go-template=<fields>
  kubectl get jobs --selector=app.kubernetes.io/instance=<release> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Workloads are found by the label app.kubernetes.io/instance=RELEASE, which
  the toolkit's charts and most public charts set.
  'another operation (install/upgrade/rollback) is in progress': the release
  is pending. rollback-helm-release to the last deployed revision clears it.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployments
  get, list statefulsets
  get, list jobs

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  get-helm-release-status, get-helm-release-history, check-helm-errors,
  rollback-helm-release, diagnose-deployment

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
Initialize-Tk @{ Name = 'diagnose-helm'; Purpose = 'Diagnose a Helm release - status, last operation, and whether the objects it created are healthy.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'release' 'value' '' 'k8sname' 1 'Helm release name'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_deploy_not_ready = (@'
{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkReport @('Helm release diagnostic report')
    Invoke-TkField @('Namespace', "$(Get-TkVal 'NS')")
    Invoke-TkField @('Release', "$($Opt['release'])")
    Invoke-TkCheck @('The release exists', 'ok', '', '6', 'No release with this name in the namespace. Releases live in ONE namespace: check --namespace, or list-helm-releases --all-namespaces.', 'list-helm-releases', 'h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')")
    Invoke-TkCheck @('The release status is ''deployed''', 'match', 'STATUS: deployed', '13', 'failed: the last install or upgrade did not finish. pending-install / pending-upgrade: an operation was interrupted and blocks the next one - roll back to the last good revision.', 'get-helm-release-history rollback-helm-release check-helm-errors', 'h', 'status', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')")
    Invoke-TkEvidence @('History (latest revisions)', 'last', '6', 'h', 'history', "$($Opt['release'])", "--namespace=$(Get-TkVal 'NS')")
    Invoke-TkCheck @('Every Deployment of the release is ready', 'empty', '', '15', 'Helm applied the manifests, but the workloads did not become ready.', 'diagnose-deployment get-deployment-errors', 'tpl', $Tpl_deploy_not_ready, 'deployments', "--selector=app.kubernetes.io/instance=$($Opt['release'])")
    Invoke-TkWcheck @('Every StatefulSet of the release is ready', 'empty', '', '15', 'StatefulSets of the release that are not ready.', 'get-pods diagnose-pod', 'tpl', '{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}', 'statefulsets', "--selector=app.kubernetes.io/instance=$($Opt['release'])")
    Invoke-TkWcheck @('No hook Job of the release failed', 'empty', '', '15', 'Jobs of the release that failed (hooks, migrations, configuration jobs).', 'get-failed-jobs get-job-logs', 'tpl', '{{range .items}}{{if .status.failed}}{{.metadata.name}}: failed {{.status.failed}} time(s){{"\n"}}{{end}}{{end}}', 'jobs', "--selector=app.kubernetes.io/instance=$($Opt['release'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
