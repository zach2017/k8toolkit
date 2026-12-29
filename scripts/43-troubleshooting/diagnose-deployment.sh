#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-deployment.sh - Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-deployment.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-deployment'
TK_PURPOSE='Diagnose one Deployment - rollout, pods, images, probes, Service match and sidecar.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-deployment  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose one Deployment - rollout, pods, images, probes, Service match and
  sidecar.

SIMPLE EXPLANATION
  A Deployment that is not ready is like a shop counter with no cashier:
  this script asks, in order, whether a cashier was hired (scheduled), has
  arrived (image), keeps fainting (crash loop), and has opened the till
  (ready).

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-deployment.sh --deployment VALUE [OPTIONS]
  Windows       diagnose-deployment.bat --deployment VALUE [OPTIONS]
  PowerShell    .\diagnose-deployment.ps1 --deployment VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --deployment VALUE    Deployment to look at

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
    ./diagnose-deployment.sh --namespace demo --deployment java-api-server
    ./diagnose-deployment.sh --namespace demo --deployment grocery-api --output json
  Windows
    diagnose-deployment.bat --namespace demo --deployment java-api-server
    diagnose-deployment.bat --namespace demo --deployment grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get services -o go-template=<fields>
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The 'A Service selects these pods' line lists every Service with its
  selector; compare it with the pod selector shown at the top.
  For Java applications continue with diagnose-java-startup and
  check-java-health.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list namespace
  get on the non-resource URL /version
  get, list pods
  get, list services

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-deployment-status, get-deployment-errors, diagnose-pod,
  diagnose-probe-failure, diagnose-java-startup, diagnose-service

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
tk_arg deployment value '' 'k8sname' 1 'Deployment to look at'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_selector_of <<'TK_BLOCK_EOF' || true
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
TK_BLOCK_EOF
TPL_selector_of="${TPL_selector_of%$'\n'}"

IFS= read -r -d '' TPL_ns_injection <<'TK_BLOCK_EOF' || true
{{with .metadata.labels}}{{with index . "istio-injection"}}{{.}}{{end}}{{with index . "istio.io/rev"}}rev={{.}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_ns_injection="${TPL_ns_injection%$'\n'}"

IFS= read -r -d '' TPL_unscheduled <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .status.phase "Pending"}}{{$n := .metadata.name}}{{range .status.conditions}}{{if and (eq .type "PodScheduled") (eq .status "False")}}{{$n}}: {{printf "%.300s" .message}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_unscheduled="${TPL_unscheduled%$'\n'}"

IFS= read -r -d '' TPL_imagepull <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_imagepull="${TPL_imagepull%$'\n'}"

IFS= read -r -d '' TPL_crashloop <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}/{{$c}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_crashloop="${TPL_crashloop%$'\n'}"

IFS= read -r -d '' TPL_waiting <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_waiting="${TPL_waiting%$'\n'}"

IFS= read -r -d '' TPL_oom <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_oom="${TPL_oom%$'\n'}"

IFS= read -r -d '' TPL_images_of <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{.name}}={{.image}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_images_of="${TPL_images_of%$'\n'}"

IFS= read -r -d '' TPL_probes <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{.name}}:{{with .startupProbe}} startup {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (up to {{.failureThreshold}} x {{.periodSeconds}}s);{{end}}{{with .readinessProbe}} readiness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}};{{end}}{{with .livenessProbe}} liveness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (initial delay {{.initialDelaySeconds}}s){{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_probes="${TPL_probes%$'\n'}"

IFS= read -r -d '' TPL_no_readiness <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{if not .readinessProbe}}{{.name}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_readiness="${TPL_no_readiness%$'\n'}"

IFS= read -r -d '' TPL_no_sidecar <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .status.phase "Running"}}{{$n := .metadata.name}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_sidecar="${TPL_no_sidecar%$'\n'}"

IFS= read -r -d '' TPL_warn_events <<'TK_BLOCK_EOF' || true
{{range .items}}{{.involvedObject.kind}}/{{.involvedObject.name}} {{.reason}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_warn_events="${TPL_warn_events%$'\n'}"

main() {
  local _i _k _v
  OPT_SEL="$(tk_get_try tpl "${TPL_selector_of}" deployment "${OPT_DEPLOYMENT}")"
  if [ -z "${OPT_SEL}" ]; then
    tk_fail 6 "Deployment ${OPT_DEPLOYMENT} was not found in namespace $(tk_value 'NS') (or it has no label selector)."
  fi
  OPT_INJ="$(tk_get_try ctpl "${TPL_ns_injection}" namespace "$(tk_value 'NS')")"
  tk_report 'Deployment diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Deployment "${OPT_DEPLOYMENT}"
  tk_field 'Pod selector' "${OPT_SEL}"
  tk_check 'All wanted replicas are ready' empty '' 15 'Fewer replicas are ready than wanted.' 'get-deployment-status get-pods' tpl '{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}ready {{or .status.readyReplicas 0}} of {{.spec.replicas}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_check 'The rollout is not stuck' empty '' 15 'The rollout did not finish in time (ProgressDeadlineExceeded): the new pods never became ready, so the old ones were kept.' 'get-deployment-history rollback-deployment' tpl '{{range .status.conditions}}{{if and (eq .type "Progressing") (eq .status "False")}}{{.reason}}: {{.message}}{{"\n"}}{{end}}{{if and (eq .type "ReplicaFailure") (eq .status "True")}}{{.reason}}: {{.message}}{{"\n"}}{{end}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_check 'The scheduler placed every pod' empty '' 15 'Pods without a node.' diagnose-pending-pod tpl "${TPL_unscheduled}" pods "--selector=${OPT_SEL}"
  tk_check 'Every image can be downloaded' empty '' 15 'An image cannot be pulled: wrong name or tag, a private registry without credentials, or (on Kind) an image that was not loaded into the cluster.' diagnose-image-pull tpl "${TPL_imagepull}" pods "--selector=${OPT_SEL}"
  tk_check 'No container is in a crash loop' empty '' 15 'The application starts and exits again. The reason is in its previous log.' 'diagnose-crashloop get-previous-logs' tpl "${TPL_crashloop}" pods "--selector=${OPT_SEL}"
  tk_check 'No container is blocked for another reason' empty '' 15 'A container cannot be created - typically a ConfigMap, Secret or key that the pod refers to does not exist.' 'get-pod-events check-secret-exists' tpl "${TPL_waiting}" pods "--selector=${OPT_SEL}"
  tk_wcheck 'No container was killed for memory' empty '' 20 'The memory limit is too low for the application (or it leaks).' diagnose-oom tpl "${TPL_oom}" pods "--selector=${OPT_SEL}"
  tk_evidence Images tpl "${TPL_images_of}" deployment "${OPT_DEPLOYMENT}"
  tk_evidence Probes tpl "${TPL_probes}" deployment "${OPT_DEPLOYMENT}"
  tk_wcheck 'Every container has a readiness probe' empty '' 20 'Without a readiness probe a pod receives traffic the moment it starts, ready or not.' check-deployment-readiness tpl "${TPL_no_readiness}" deployment "${OPT_DEPLOYMENT}"
  tk_wcheck 'A Service selects these pods' nonempty '' 20 'No Service in the namespace has a selector that is part of this pod selector. Other workloads cannot reach the pods by a stable name.' 'get-service-selectors create-clusterip-service' tpl '{{range .items}}{{$s := .metadata.name}}{{range $k, $v := .spec.selector}}{{$k}}={{$v}} {{end}}{{if .spec.selector}}<- {{$s}}{{"\n"}}{{end}}{{end}}' services
  if [ -n "${OPT_INJ}" ]; then
    tk_check 'Every running pod has its Istio sidecar' empty '' 8 'The namespace injects sidecars, but these pods have none: they were started before injection was switched on, or they opt out.' 'restart-injected-deployment diagnose-sidecar' tpl "${TPL_no_sidecar}" pods "--selector=${OPT_SEL}"
  else
    tk_skip 'Every running pod has its Istio sidecar' 'The namespace is not labelled for sidecar injection.'
  fi
  tk_wcheck 'No recent warning events for its pods' empty '' 20 'The latest warnings in the namespace (all objects).' get-namespace-events last 8 tpl "${TPL_warn_events}" events --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
