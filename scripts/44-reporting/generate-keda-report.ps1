# =============================================================================
# generate-keda-report.ps1 - Write a report of KEDA - installation, every ScaledObject with its triggers and state, and current problems.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : .\generate-keda-report.ps1 --help   (or generate-keda-report.bat /?)
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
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
  generate-keda-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of KEDA - installation, every ScaledObject with its
  triggers and state, and current problems.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-keda-report.sh [OPTIONS]
  Windows       generate-keda-report.bat [OPTIONS]
  PowerShell    .\generate-keda-report.ps1 [OPTIONS]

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
    ./generate-keda-report.sh --output-file ./reports/keda.md
    ./generate-keda-report.sh --output html --output-file ./reports/keda.html
  Windows
    generate-keda-report.bat --output-file .\reports/keda.md
    generate-keda-report.bat --output html --output-file .\reports/keda.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployments --all-namespaces --selector=app in
  (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks) -o go-template=<fields>
  kubectl get scaledobjects.keda.sh --all-namespaces -o go-template=<fields>
  kubectl get horizontalpodautoscalers --all-namespaces --selector=scaledobject.keda.sh/name -o
  go-template=<fields>
  kubectl get deployments --all-namespaces --selector=app=keda-operator -o go-template=<fields>
  kubectl get apiservice v1beta1.external.metrics.k8s.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  Trigger settings are summarised by type only; connection strings and
  credentials live in Secrets and are not read.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployments
  get, list scaledobjects
  get, list horizontalpodautoscalers
  get, list apiservice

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
  get-keda-status, diagnose-keda, generate-scaling-report,
  get-scaled-objects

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
  docs/10-Script-Reference.md
  https://kubernetes.io/docs/reference/kubectl/quick-reference/
  https://prometheus.io/docs/prometheus/latest/querying/basics/
============================================================
'@
Initialize-Tk @{ Name = 'generate-keda-report'; Purpose = 'Write a report of KEDA - installation, every ScaledObject with its triggers and state, and current problems.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('KEDA report')
    Invoke-TkField @('Generated', "$(Get-TkVal 'NOW')")
    Invoke-TkShow @('Installation', 'fn', 'tk_component_state', 'keda')
    Invoke-TkEvidence @('KEDA components (namespace/name, ready, image)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}  {{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app in (keda-operator,keda-operator-metrics-apiserver,keda-admission-webhooks)')
    Invoke-TkStat @('ScaledObjects', 'scaledObjects', 'count', 'k', 'get', 'scaledobjects.keda.sh', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('ScaledJobs', 'scaledJobs', 'count', 'k', 'get', 'scaledjobs.keda.sh', '--all-namespaces', '-o', 'name')
    Invoke-TkStat @('TriggerAuthentications', 'triggerAuthentications', 'count', 'k', 'get', 'triggerauthentications.keda.sh', '--all-namespaces', '-o', 'name')
    Invoke-TkEvidence @('ScaledObjects (namespace/name: target, min-max, triggers, ready, active, fallback)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{.spec.scaleTargetRef.name}}, {{or .spec.minReplicaCount 0}}-{{.spec.maxReplicaCount}}, {{range .spec.triggers}}{{.type}} {{end}}{{range .status.conditions}}{{if eq .type "Ready"}}, ready={{.status}}{{end}}{{if eq .type "Active"}}, active={{.status}}{{end}}{{if eq .type "Fallback"}}, fallback={{.status}}{{end}}{{end}}{{"\n"}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkEvidence @('Autoscalers made by KEDA (namespace/name: current/desired, min-max)', 'ctpl', '{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: {{.status.currentReplicas}}/{{.status.desiredReplicas}}, {{.spec.minReplicas}}-{{.spec.maxReplicas}}{{"\n"}}{{end}}', 'horizontalpodautoscalers', '--all-namespaces', '--selector=scaledobject.keda.sh/name')
    Invoke-TkCheck @('The KEDA operator is ready', 'match', '^[1-9]', '15', 'No operator replica is ready.', 'diagnose-keda', 'ctpl', '{{range .items}}{{or .status.readyReplicas 0}}{{"\n"}}{{end}}', 'deployments', '--all-namespaces', '--selector=app=keda-operator')
    Invoke-TkCheck @('The external metrics API is available', 'eq', 'True', '15', 'KEDA''s metrics server does not answer.', 'get-keda-metrics-server', 'ctpl', '{{range .status.conditions}}{{if eq .type "Available"}}{{.status}}{{end}}{{end}}', 'apiservice', 'v1beta1.external.metrics.k8s.io')
    Invoke-TkCheck @('Every ScaledObject is Ready', 'empty', '', '15', 'ScaledObjects that KEDA cannot use.', 'check-keda-scaler', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}: {{.reason}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkCheck @('No ScaledObject is on its fallback', 'empty', '', '15', 'Triggers that cannot be read: the load is unknown.', 'check-keda-scaler', 'ctpl', '{{range .items}}{{$n := printf "%s/%s" .metadata.namespace .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Fallback") (eq .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}', 'scaledobjects.keda.sh', '--all-namespaces')
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
