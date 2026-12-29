#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-scaling-target.sh - Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : read-only
# Help      : ./check-scaling-target.sh --help
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-scaling-target'
TK_PURPOSE='Check that a Deployment is fit to be autoscaled - requests set, healthy, and ruled by exactly one autoscaler.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-scaling-target  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Check that a Deployment is fit to be autoscaled - requests set, healthy,
  and ruled by exactly one autoscaler.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script inspects the autoscaling
  rules and tells you PASS or FAIL for each thing it looked at. It only
  looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-scaling-target.sh --deployment VALUE [OPTIONS]
  Windows       check-scaling-target.bat --deployment VALUE [OPTIONS]
  PowerShell    .\check-scaling-target.ps1 --deployment VALUE [OPTIONS]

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
    ./check-scaling-target.sh --namespace demo --deployment grocery-api
    ./check-scaling-target.sh --namespace demo --deployment java-api-server --output json
  Windows
    check-scaling-target.bat --namespace demo --deployment grocery-api
    check-scaling-target.bat --namespace demo --deployment java-api-server --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o name
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get customresourcedefinition scaledobjects.keda.sh -o name
  kubectl get scaledobjects.keda.sh -o go-template=<fields>
  kubectl get horizontalpodautoscalers,scaledobjects.keda.sh -o go-template=<fields>
  kubectl get poddisruptionbudgets -o name

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A ScaledObject's own HPA (keda-hpa-NAME) is not a competitor: KEDA made it
  and controls it.
  A CPU percentage is a share of the CPU REQUEST. Set requests in your Helm
  values (resources.requests) before you add an autoscaler.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list horizontalpodautoscalers
  get, list customresourcedefinition
  get, list scaledobjects
  get, list horizontalpodautoscalers,scaledobjects
  get, list poddisruptionbudgets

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
  create-hpa, create-scaled-object, check-keda-scaler,
  check-deployment-resources, describe-hpa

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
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

main() {
  tk_report 'Scaling target check'
  tk_field Deployment "${OPT_DEPLOYMENT}"
  tk_check 'The Deployment exists' ok '' 6 'Not found in this namespace.' get-deployments kn get deployment "${OPT_DEPLOYMENT}" -o name
  tk_check 'Every container has a CPU request' empty '' 8 'Containers without a CPU request. A CPU percentage target is a share of the request; without one the autoscaler shows '\''<unknown>'\''.' check-deployment-resources tpl '{{range .spec.template.spec.containers}}{{$c := .name}}{{$has := false}}{{with .resources.requests}}{{with .cpu}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{$c}}{{"\n"}}{{end}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_wcheck 'Every container has a readiness probe' empty '' 20 'Containers without a readiness probe get traffic the moment they start. New replicas then answer with errors while the application is still starting.' check-deployment-readiness tpl '{{range .spec.template.spec.containers}}{{if not .readinessProbe}}{{.name}}{{"\n"}}{{end}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_check 'All wanted replicas are ready' empty '' 15 'The Deployment is not fully ready; scale a healthy workload.' get-deployment-status tpl '{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}ready {{or .status.readyReplicas 0}} of {{.spec.replicas}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_show 'HPAs that target it' tpl "{{range .items}}{{if eq .spec.scaleTargetRef.name \"${OPT_DEPLOYMENT}\"}}{{.metadata.name}} {{end}}{{end}}" horizontalpodautoscalers
  tk_check 'At most one HPA targets it' lines-le 1 17 'More than one HPA scales this Deployment. They overrule each other.' 'get-hpa delete-hpa' tpl "{{range .items}}{{if eq .spec.scaleTargetRef.name \"${OPT_DEPLOYMENT}\"}}{{.metadata.name}}{{\"\\n\"}}{{end}}{{end}}" horizontalpodautoscalers
  if tk_ok k get customresourcedefinition scaledobjects.keda.sh -o name; then
    tk_show 'ScaledObjects that target it' tpl "{{range .items}}{{if eq .spec.scaleTargetRef.name \"${OPT_DEPLOYMENT}\"}}{{.metadata.name}} {{end}}{{end}}" scaledobjects.keda.sh
    tk_check 'No separate HPA competes with a ScaledObject' empty '' 17 'A separate HPA and a KEDA ScaledObject both scale this Deployment. Keep one of them.' 'delete-hpa check-keda-scaler' tpl "{{range \$h := .items}}{{if and (eq \$h.kind \"HorizontalPodAutoscaler\") (eq \$h.spec.scaleTargetRef.name \"${OPT_DEPLOYMENT}\")}}{{\$keda := \"\"}}{{with \$h.metadata.labels}}{{with index . \"scaledobject.keda.sh/name\"}}{{\$keda = .}}{{end}}{{end}}{{if not \$keda}}{{range \$s := \$.items}}{{if and (eq \$s.kind \"ScaledObject\") (eq \$s.spec.scaleTargetRef.name \"${OPT_DEPLOYMENT}\")}}HPA {{\$h.metadata.name}} and ScaledObject {{\$s.metadata.name}}{{\"\\n\"}}{{end}}{{end}}{{end}}{{end}}{{end}}" 'horizontalpodautoscalers,scaledobjects.keda.sh'
  else
    tk_skip 'No separate HPA competes with a ScaledObject' 'KEDA is not installed in this cluster, so no ScaledObject can exist.'
  fi
  tk_wcheck 'The namespace has a PodDisruptionBudget' nonempty '' 20 'No PodDisruptionBudget exists in this namespace. Node maintenance may then take all replicas of a workload at once.' get-pod-disruption-budgets kn get poddisruptionbudgets -o name
  tk_endreport
}

tk_run main
