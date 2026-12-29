#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-cluster-health-report.sh - Write a health report of the whole cluster - nodes, system components, workloads and warnings.
#
# Category  : 44-reporting (Reports)
# Operation : read-only
# Help      : ./generate-cluster-health-report.sh --help
#
# Generated from registry/44-reporting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-cluster-health-report'
TK_PURPOSE='Write a health report of the whole cluster - nodes, system components, workloads and warnings.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-cluster-health-report  (version 1.0.0, category 44-reporting)

PURPOSE
  Write a health report of the whole cluster - nodes, system components,
  workloads and warnings.

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-cluster-health-report.sh [OPTIONS]
  Windows       generate-cluster-health-report.bat [OPTIONS]
  PowerShell    .\generate-cluster-health-report.ps1 [OPTIONS]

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
    ./generate-cluster-health-report.sh --output-file ./reports/cluster-health.md
    ./generate-cluster-health-report.sh --output html --output-file ./reports/cluster-health.html
    ./generate-cluster-health-report.sh --output json
  Windows
    generate-cluster-health-report.bat --output-file .\reports/cluster-health.md
    generate-cluster-health-report.bat --output html --output-file .\reports/cluster-health.html
    generate-cluster-health-report.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get nodes -o go-template=<fields>
  kubectl get --raw=/readyz
  kubectl get pods --namespace=kube-system -o go-template=<fields>
  kubectl get apiservices -o go-template=<fields>
  kubectl get deployments --all-namespaces -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Save it: --output html --output-file ./reports/NAME.html (the folder must
  exist).
  The report names objects (workloads, hosts, images) but holds no Secret
  values. Treat it as internal all the same.
  Numbers are counts at one moment. 'Pending pods 0' is a measurement;
  '(unavailable ...)' means the count could not be taken.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list nodes
  get on the non-resource URL /readyz
  get, list pods
  get, list apiservices
  get, list deployments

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
  generate-cluster-report, diagnose-cluster, get-cluster-health,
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
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_not_ready_pods <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}} is Running but not Ready{{"\n"}}{{end}}{{end}}{{else if ne .status.phase "Succeeded"}}{{$n}} is {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready_pods="${TPL_not_ready_pods%$'\n'}"

main() {
  tk_lreport 'Cluster health report'
  tk_field Context "$(tk_value 'CTX')"
  tk_field 'API server' "$(tk_value 'SERVER')"
  tk_field Generated "$(tk_value 'NOW')"
  tk_show 'Kubernetes version' fn tk_k8s_server_version
  tk_stat Nodes nodes count k get nodes -o name
  tk_stat Namespaces namespaces count k get namespaces -o name
  tk_stat 'Pods (all namespaces)' pods count k get pods --all-namespaces -o name
  tk_stat 'Running pods' runningPods count k get pods --all-namespaces --field-selector=status.phase=Running -o name
  tk_stat 'Pending pods' pendingPods count k get pods --all-namespaces --field-selector=status.phase=Pending -o name
  tk_stat 'Failed pods' failedPods count k get pods --all-namespaces --field-selector=status.phase=Failed -o name
  tk_evidence 'Nodes (name, ready, version, cpu, memory)' ctpl '{{range .items}}{{.metadata.name}}  {{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}  {{.status.nodeInfo.kubeletVersion}}  {{.status.allocatable.cpu}}  {{.status.allocatable.memory}}{{"\n"}}{{end}}' nodes
  tk_check 'The API server reports ready' ok '' 4 'The API server did not answer /readyz.' diagnose-cluster k get --raw=/readyz
  tk_check 'Every node is Ready' empty '' 15 'Nodes that are not Ready.' diagnose-node ctpl '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}' nodes
  tk_check 'Every pod in kube-system is ready' empty '' 15 'System components that are not ready.' diagnose-cluster ctpl "${TPL_not_ready_pods}" pods --namespace=kube-system
  tk_check 'Every registered API is available' empty '' 15 'Aggregated APIs that do not answer.' check-metrics-api ctpl '{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Available") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}' apiservices
  tk_wcheck 'Every Deployment in the cluster has its replicas' empty '' 20 'Deployments with fewer ready replicas than wanted (namespace/name ready/wanted).' diagnose-deployment ctpl '{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}' deployments --all-namespaces
  tk_show Istio fn tk_component_state istio
  tk_show KEDA fn tk_component_state keda
  tk_show Keycloak fn tk_component_state keycloak
  tk_show Monitoring fn tk_component_state monitoring
  tk_show cert-manager fn tk_component_state cert-manager
  tk_endreport
}

tk_run main
