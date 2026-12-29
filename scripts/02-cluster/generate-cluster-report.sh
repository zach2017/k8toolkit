#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-cluster-report.sh - Write a full cluster health report (version, nodes, workloads, storage, events and platform components).
#
# Category  : 02-cluster (Cluster Management)
# Operation : read-only
# Help      : ./generate-cluster-report.sh --help
#
# Generated from registry/02-cluster.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-cluster-report'
TK_PURPOSE='Write a full cluster health report (version, nodes, workloads, storage, events and platform components).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-cluster-report  (version 1.0.0, category 02-cluster)

PURPOSE
  Write a full cluster health report (version, nodes, workloads, storage,
  events and platform components).

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-cluster-report.sh [OPTIONS]
  Windows       generate-cluster-report.bat [OPTIONS]
  PowerShell    .\generate-cluster-report.ps1 [OPTIONS]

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
    ./generate-cluster-report.sh --output html --output-file ./reports/cluster.html
    ./generate-cluster-report.sh --output json --fail-on-warning
  Windows
    generate-cluster-report.bat --output html --output-file .\reports/cluster.html
    generate-cluster-report.bat --output json --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get --raw=/readyz
  kubectl get nodes -o go-template=<fields>
  kubectl top nodes
  kubectl get deployments --all-namespaces -o go-template=<fields>
  kubectl get pods --all-namespaces -o go-template=<fields>
  kubectl get persistentvolumes -o go-template=<fields>
  kubectl get events --all-namespaces --field-selector=type=Warning --sort-by=.lastTimestamp -o
  go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get on the non-resource URL /readyz
  get, list nodes
  get pods and nodes in metrics.k8s.io
  get, list deployments
  get, list pods
  get, list persistentvolumes
  get, list events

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
  get-cluster-status, get-cluster-health, generate-full-platform-report,
  generate-cluster-health-report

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
  https://kubernetes.io/docs/concepts/overview/components/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/
  https://kubernetes.io/docs/reference/using-api/health-checks/
============================================================
TK_HELP_EOF

tk_begin
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_one_per_item <<'TK_BLOCK_EOF' || true
{{range .items}}x{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_one_per_item="${TPL_one_per_item%$'\n'}"

IFS= read -r -d '' TPL_ready_nodes <<'TK_BLOCK_EOF' || true
{{range .items}}{{range .status.conditions}}{{if and (eq .type "Ready") (eq .status "True")}}x{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ready_nodes="${TPL_ready_nodes%$'\n'}"

IFS= read -r -d '' TPL_notready_nodes <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "Ready") (ne .status "True")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_notready_nodes="${TPL_notready_nodes%$'\n'}"

IFS= read -r -d '' TPL_node_capacity <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}: cpu {{.status.capacity.cpu}}, memory {{.status.capacity.memory}}, pods {{.status.capacity.pods}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_node_capacity="${TPL_node_capacity%$'\n'}"

IFS= read -r -d '' TPL_deploy_unavailable <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne (or .status.availableReplicas 0) (or .spec.replicas 0)}}{{.metadata.namespace}}/{{.metadata.name}} {{or .status.availableReplicas 0}}/{{or .spec.replicas 0}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_deploy_unavailable="${TPL_deploy_unavailable%$'\n'}"

IFS= read -r -d '' TPL_restarting <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 3}}{{$p.metadata.namespace}}/{{$p.metadata.name}} ({{.name}}: {{.restartCount}} restarts){{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_restarting="${TPL_restarting%$'\n'}"

IFS= read -r -d '' TPL_pv_status <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}} {{.status.phase}} {{.spec.capacity.storage}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_pv_status="${TPL_pv_status%$'\n'}"

IFS= read -r -d '' TPL_pv_bad <<'TK_BLOCK_EOF' || true
{{range .items}}{{if and (ne .status.phase "Bound") (ne .status.phase "Available")}}{{.metadata.name}} {{.status.phase}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pv_bad="${TPL_pv_bad%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}} {{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.120s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Cluster health report'
  tk_field 'Cluster name' "$(tk_value 'CFG.CLUSTER_NAME')"
  tk_field Generated "$(tk_value 'NOW')"
  tk_show 'Cluster address' fn tk_server_url
  tk_stat 'Kubernetes version' kubernetesVersion fn tk_k8s_server_version
  tk_check 'API server is available' ok '' 15 'The API server reports not ready.' check-api-server k get --raw=/readyz
  tk_section Nodes
  tk_stat 'Node count' nodes count ctpl "${TPL_one_per_item}" nodes
  tk_stat 'Ready nodes' readyNodes count ctpl "${TPL_ready_nodes}" nodes
  tk_stat 'NotReady nodes' notReadyNodes count ctpl "${TPL_notready_nodes}" nodes
  tk_check 'All nodes are Ready' empty '' 15 'At least one node is not Ready.' 'get-not-ready-nodes diagnose-node' ctpl "${TPL_notready_nodes}" nodes
  tk_evidence 'CPU, memory and pod capacity' ctpl "${TPL_node_capacity}" nodes
  tk_evidence 'CPU and memory utilization (needs Metrics Server)' k top nodes
  tk_section Workloads
  tk_stat 'Namespace count' namespaces count ctpl "${TPL_one_per_item}" namespaces
  tk_stat 'Deployment count' deployments count ctpl "${TPL_one_per_item}" deployments --all-namespaces
  tk_stat 'Running pods' runningPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Running
  tk_stat 'Pending pods' pendingPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Pending
  tk_stat 'Failed pods' failedPods count ctpl "${TPL_one_per_item}" pods --all-namespaces --field-selector=status.phase=Failed
  tk_wcheck 'No deployments are missing replicas' empty '' 15 'Some deployments have fewer available replicas than requested.' 'get-deployments diagnose-deployment' ctpl "${TPL_deploy_unavailable}" deployments --all-namespaces
  tk_wcheck 'No containers restart frequently' empty '' 15 'Containers with more than 3 restarts.' 'get-pod-restarts get-crashloop-pods' ctpl "${TPL_restarting}" pods --all-namespaces
  tk_section Storage
  tk_evidence 'Persistent volume status' ctpl "${TPL_pv_status}" persistentvolumes
  tk_wcheck 'No PersistentVolume is Released, Failed or Pending' empty '' 15 'These volumes are not usable right now.' get-persistent-volumes ctpl "${TPL_pv_bad}" persistentvolumes
  tk_section Events
  tk_stat 'Warning events' warningEvents count ctpl "${TPL_one_per_item}" events --all-namespaces --field-selector=type=Warning
  tk_evidence 'Recent warning events' ctpl "${TPL_warn_events}" events --all-namespaces --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_section 'Platform components'
  tk_show Istio fn tk_component_state istio
  tk_show KEDA fn tk_component_state keda
  tk_show Keycloak fn tk_component_state keycloak
  tk_show PostgreSQL fn tk_component_state postgresql
  tk_show Monitoring fn tk_component_state monitoring
  tk_endreport
}

tk_run main
