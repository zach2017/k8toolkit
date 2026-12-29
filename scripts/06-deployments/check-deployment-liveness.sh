#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-deployment-liveness.sh - Check that a Deployment has liveness probes and that its containers are not being restarted.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : ./check-deployment-liveness.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-deployment-liveness'
TK_PURPOSE='Check that a Deployment has liveness probes and that its containers are not being restarted.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-deployment-liveness  (version 1.0.0, category 06-deployments)

PURPOSE
  Check that a Deployment has liveness probes and that its containers are
  not being restarted.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script inspects the deployments and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-deployment-liveness.sh --name VALUE [OPTIONS]
  Windows       check-deployment-liveness.bat --name VALUE [OPTIONS]
  PowerShell    .\check-deployment-liveness.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name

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
    ./check-deployment-liveness.sh --namespace demo --name grocery-api
    ./check-deployment-liveness.sh --namespace demo --name grocery-api --output json
  Windows
    check-deployment-liveness.bat --namespace demo --name grocery-api
    check-deployment-liveness.bat --namespace demo --name grocery-api --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get events --field-selector=type=Warning -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A liveness probe that is too strict restarts healthy but slow containers.
  Use a startup probe for slow starters such as Java applications.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list pods
  get, list events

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
  check-deployment-readiness, get-pod-restarts, diagnose-probe-failure,
  check-java-health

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
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Deployment name'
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

IFS= read -r -d '' TPL_probe_list <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{$c := .name}}{{with .startupProbe}}{{$c}} startup: {{with .httpGet}}HTTP {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}exec{{end}}{{with .grpc}}gRPC port {{.port}}{{end}}{{"\n"}}{{end}}{{with .readinessProbe}}{{$c}} readiness: {{with .httpGet}}HTTP {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}exec{{end}}{{with .grpc}}gRPC port {{.port}}{{end}}{{"\n"}}{{end}}{{with .livenessProbe}}{{$c}} liveness: {{with .httpGet}}HTTP {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}exec{{end}}{{with .grpc}}gRPC port {{.port}}{{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_probe_list="${TPL_probe_list%$'\n'}"

IFS= read -r -d '' TPL_liveness_missing <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{if not .livenessProbe}}{{.name}}: no livenessProbe{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_liveness_missing="${TPL_liveness_missing%$'\n'}"

main() {
  tk_report 'Deployment liveness check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Deployment "${OPT_NAME}"
  tk_check 'The Deployment exists' ok '' 6 'No Deployment with this name in the namespace.' get-deployments kn get deployment "${OPT_NAME}" -o name
  OPT_SEL="$(tk_get_try tpl "${TPL_selector_of}" deployment "${OPT_NAME}")"
  tk_evidence 'Configured probes' tpl "${TPL_probe_list}" deployment "${OPT_NAME}"
  tk_wcheck 'Every container has a liveness probe' empty '' 8 'Without a liveness probe a hung application is never restarted automatically.' get-pod-probes tpl "${TPL_liveness_missing}" deployment "${OPT_NAME}"
  if [ -n "${OPT_SEL}" ]; then
    tk_wcheck 'No container has restarted' empty '' 15 'Restarts mean the container crashed, ran out of memory, or failed its liveness probe.' 'get-pod-restarts get-previous-logs get-termination-reasons' tpl '{{range $p := .items}}{{range .status.containerStatuses}}{{if gt .restartCount 0}}{{$p.metadata.name}}/{{.name}}: {{.restartCount}} restart(s){{with .lastState.terminated}}, last reason {{.reason}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}' pods "--selector=${OPT_SEL}"
    tk_evidence 'Liveness or startup probe failures in recent events' tpl '{{range .items}}{{if eq .reason "Unhealthy"}}{{.involvedObject.name}}: {{printf "%.160s" .message}}{{"\n"}}{{end}}{{end}}' events --field-selector=type=Warning
  fi
  tk_endreport
}

tk_run main
