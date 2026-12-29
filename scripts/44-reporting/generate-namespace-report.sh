#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-namespace-report.sh - Write a report of one namespace - workloads, Services, storage, autoscaling, configuration objects and current problems.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : ./generate-namespace-report.sh --help
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-namespace-report'
TK_PURPOSE='Write a report of one namespace - workloads, Services, storage, autoscaling, configuration objects and current problems.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-namespace-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a report of one namespace - workloads, Services, storage,
  autoscaling, configuration objects and current problems.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-namespace-report.sh [OPTIONS]
  Windows       generate-namespace-report.bat [OPTIONS]
  PowerShell    .\generate-namespace-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./generate-namespace-report.sh --namespace demo --output-file ./reports/namespace-demo.md
    ./generate-namespace-report.sh --namespace demo --output html --output-file ./reports/namespace-demo.html
  Windows
    generate-namespace-report.bat --namespace demo --output-file .\reports/namespace-demo.md
    generate-namespace-report.bat --namespace demo --output html --output-file .\reports/namespace-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get deployments -o go-template=<fields>
  kubectl get statefulsets -o go-template=<fields>
  kubectl get services -o go-template=<fields>
  helm list --namespace=<ns> --no-headers
  kubectl get pods -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  The report names objects (workloads, hosts, images) but holds no Secret
  values. Treat it as internal all the same.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
  get, list deployments
  get, list statefulsets
  get, list services
  get, list pods
  get, list persistentvolumeclaims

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
  get-namespace-status, diagnose-namespace, generate-deployment-report,
  generate-full-platform-report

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
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_deploy_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}  {{range .spec.template.spec.containers}}{{.image}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_deploy_rows="${TPL_deploy_rows%$'\n'}"

IFS= read -r -d '' TPL_sts_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}  ready {{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_sts_rows="${TPL_sts_rows%$'\n'}"

IFS= read -r -d '' TPL_svc_rows <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}  {{.spec.type}}  {{range .spec.ports}}{{.name}}:{{.port}} {{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_svc_rows="${TPL_svc_rows%$'\n'}"

IFS= read -r -d '' TPL_deploy_not_ready <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_deploy_not_ready="${TPL_deploy_not_ready%$'\n'}"

IFS= read -r -d '' TPL_not_ready_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready_pods="${TPL_not_ready_pods%$'\n'}"

IFS= read -r -d '' TPL_pvc_unbound <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pvc_unbound="${TPL_pvc_unbound%$'\n'}"

IFS= read -r -d '' TPL_restarts <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$n}}/{{.name}}: {{.restartCount}} restarts{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_restarts="${TPL_restarts%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  tk_report 'Namespace report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Generated "$(tk_value 'NOW')"
  tk_show Labels ctpl '{{range $k, $v := .metadata.labels}}{{$k}}={{$v}} {{end}}' namespace "$(tk_value 'NS')"
  tk_stat Deployments deployments count kn get deployments -o name
  tk_stat StatefulSets statefulSets count kn get statefulsets -o name
  tk_stat Pods pods count kn get pods -o name
  tk_stat Services services count kn get services -o name
  tk_stat ConfigMaps configMaps count kn get configmaps -o name
  tk_stat 'Secrets (names only are counted)' secrets count kn get secrets -o name
  tk_stat PersistentVolumeClaims claims count kn get persistentvolumeclaims -o name
  tk_stat HorizontalPodAutoscalers hpas count kn get horizontalpodautoscalers -o name
  tk_stat NetworkPolicies networkPolicies count kn get networkpolicies -o name
  tk_evidence 'Deployments (name, ready, images)' tpl "${TPL_deploy_rows}" deployments
  tk_evidence 'StatefulSets (name, ready)' tpl "${TPL_sts_rows}" statefulsets
  tk_evidence 'Services (name, type, ports)' tpl "${TPL_svc_rows}" services
  tk_evidence 'Helm releases' h list "--namespace=$(tk_value 'NS')" --no-headers
  tk_check 'Every Deployment has its replicas ready' empty '' 15 'Deployments that are not ready.' diagnose-deployment tpl "${TPL_deploy_not_ready}" deployments
  tk_check 'Every pod is ready' empty '' 15 'Pods that are not ready.' 'diagnose-namespace diagnose-pod' tpl "${TPL_not_ready_pods}" pods
  tk_check 'Every volume claim is Bound' empty '' 15 'Unbound claims.' diagnose-storage tpl "${TPL_pvc_unbound}" persistentvolumeclaims
  tk_wcheck 'No container restarted often' empty '' 20 'Containers with more than three restarts.' diagnose-crashloop tpl "${TPL_restarts}" pods
  tk_wcheck 'No recent warning events' empty '' 20 'The latest warnings.' get-namespace-events last 10 tpl "${TPL_warn_events}" events --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
