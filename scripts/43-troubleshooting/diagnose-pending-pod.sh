#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-pending-pod.sh - Diagnose pods that stay Pending - the scheduler's reason, unbound volumes, quotas, and the nodes' room.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-pending-pod.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-pending-pod'
TK_PURPOSE='Diagnose pods that stay Pending - the scheduler'\''s reason, unbound volumes, quotas, and the nodes'\'' room.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-pending-pod  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose pods that stay Pending - the scheduler's reason, unbound volumes,
  quotas, and the nodes' room.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-pending-pod.sh [OPTIONS]
  Windows       diagnose-pending-pod.bat [OPTIONS]
  PowerShell    .\diagnose-pending-pod.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --pod VALUE           Look at this pod only (default: every pod in the
                        namespace)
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
    ./diagnose-pending-pod.sh --namespace demo
    ./diagnose-pending-pod.sh --namespace demo --pod queue-worker-5c7d9f8b6-xyz12
  Windows
    diagnose-pending-pod.bat --namespace demo
    diagnose-pending-pod.bat --namespace demo --pod queue-worker-5c7d9f8b6-xyz12

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods [<sel>] -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get resourcequotas -o go-template=<fields>
  kubectl get nodes -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Adding replicas never adds nodes. On a laptop cluster lower the requests
  or the replica count; on AKS a cluster autoscaler can add nodes (which
  costs money).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods
  get, list persistentvolumeclaims
  get, list resourcequotas
  get, list nodes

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
  get-pending-pods, get-node-capacity, diagnose-storage,
  get-namespace-quota, diagnose-node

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
TK_HELP_EOF

tk_begin
tk_arg pod value '' 'k8sname' 0 'Look at this pod only (default: every pod in the namespace)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_pending <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .status.phase "Pending"}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pending="${TPL_pending%$'\n'}"

IFS= read -r -d '' TPL_unscheduled <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .status.phase "Pending"}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_unscheduled="${TPL_unscheduled%$'\n'}"

IFS= read -r -d '' TPL_pvc_unbound <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{with .spec.storageClassName}}{{.}}{{else}}default{{end}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_pvc_unbound="${TPL_pvc_unbound%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  local a
  OPT_SEL=''
  if [ -n "${OPT_POD}" ]; then
    OPT_SEL="--field-selector=metadata.name=${OPT_POD}"
  fi
  tk_report 'Pending pod diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  a=('Pending pods' tpl "${TPL_pending}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_evidence "${a[@]}"
  a=('The scheduler found a node for every pod' empty '' 15 'The message is the scheduler'\''s own explanation. '\''Insufficient cpu/memory'\'': the requests do not fit on any node. '\''node(s) had untolerated taint'\'': the pod may not run there. '\''didn'\''t match node selector/affinity'\'': no node has the wanted labels. '\''unbound immediate PersistentVolumeClaims'\'': a volume is missing.' 'get-node-capacity diagnose-storage check-deployment-resources' tpl "${TPL_unscheduled}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_check "${a[@]}"
  tk_check 'Every volume claim is Bound' empty '' 15 'A pod waits for these volumes.' diagnose-storage tpl "${TPL_pvc_unbound}" persistentvolumeclaims
  a=('Pods that have a node are not stuck creating containers' empty '' 20 'Scheduled, but the containers are not created: an image is still downloading, a volume cannot be mounted, or the network plugin failed. The events say which.' 'get-pod-events diagnose-image-pull' tpl '{{range .items}}{{if and (eq .status.phase "Pending") .spec.nodeName}}{{.metadata.name}} on {{.spec.nodeName}}{{"\n"}}{{end}}{{end}}' pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_wcheck "${a[@]}"
  tk_wcheck 'No resource quota is exhausted' empty '' 20 'A quota at its limit refuses new pods.' get-namespace-quota tpl '{{range .items}}{{$n := .metadata.name}}{{$u := .status.used}}{{range $k, $h := .status.hard}}{{if eq $h (index $u $k)}}{{$n}}: {{$k}} used {{index $u $k}} of {{$h}}{{"\n"}}{{end}}{{end}}{{end}}' resourcequotas
  tk_evidence 'Nodes (name: allocatable cpu, memory; taints)' ctpl '{{range .items}}{{.metadata.name}}: {{.status.allocatable.cpu}}, {{.status.allocatable.memory}}; {{range .spec.taints}}{{.key}}:{{.effect}} {{end}}{{"\n"}}{{end}}' nodes
  tk_wcheck 'No '\''FailedScheduling'\'' events' empty '' 20 'The scheduler'\''s recent messages.' get-namespace-events last 6 grep FailedScheduling tpl "${TPL_warn_events}" events --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
