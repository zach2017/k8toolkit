#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-deployment-resources.sh - Check that every container of a Deployment declares CPU and memory requests and a memory limit.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : read-only
# Help      : ./check-deployment-resources.sh --help
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-deployment-resources'
TK_PURPOSE='Check that every container of a Deployment declares CPU and memory requests and a memory limit.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-deployment-resources  (version 1.0.0, category 06-deployments)

PURPOSE
  Check that every container of a Deployment declares CPU and memory
  requests and a memory limit.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: it says how many
  employees should be working and which uniform (image) they wear. This
  script inspects the deployments and tells you PASS or FAIL for each thing
  it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-deployment-resources.sh --name VALUE [OPTIONS]
  Windows       check-deployment-resources.bat --name VALUE [OPTIONS]
  PowerShell    .\check-deployment-resources.ps1 --name VALUE [OPTIONS]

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
    ./check-deployment-resources.sh --namespace demo --name grocery-api
    ./check-deployment-resources.sh --namespace demo --name grocery-api --output json
  Windows
    check-deployment-resources.bat --namespace demo --name grocery-api
    check-deployment-resources.bat --namespace demo --name grocery-api --output json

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

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  A CPU limit is optional on purpose: CPU limits cause throttling. A CPU
  request is what matters for scheduling and autoscaling.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list deployment
  get, list pods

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
  get-pods-without-limits, get-pod-resource-usage, diagnose-oom,
  get-namespace-quota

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

IFS= read -r -d '' TPL_resources_list <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{.name}}: requests cpu={{.resources.requests.cpu}} memory={{.resources.requests.memory}}; limits cpu={{.resources.limits.cpu}} memory={{.resources.limits.memory}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_resources_list="${TPL_resources_list%$'\n'}"

IFS= read -r -d '' TPL_resources_missing <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{$c := .name}}{{if not .resources.requests}}{{$c}}: no resource requests{{"\n"}}{{else}}{{if not .resources.requests.cpu}}{{$c}}: no CPU request{{"\n"}}{{end}}{{if not .resources.requests.memory}}{{$c}}: no memory request{{"\n"}}{{end}}{{end}}{{if not .resources.limits}}{{$c}}: no resource limits{{"\n"}}{{else}}{{if not .resources.limits.memory}}{{$c}}: no memory limit{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_resources_missing="${TPL_resources_missing%$'\n'}"

IFS= read -r -d '' TPL_selector_of <<'TK_BLOCK_EOF' || true
{{$first := true}}{{range $k, $v := .spec.selector.matchLabels}}{{if not $first}},{{end}}{{$k}}={{$v}}{{$first = false}}{{end}}
TK_BLOCK_EOF
TPL_selector_of="${TPL_selector_of%$'\n'}"

main() {
  tk_report 'Deployment resource check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Deployment "${OPT_NAME}"
  tk_check 'The Deployment exists' ok '' 6 'No Deployment with this name in the namespace.' get-deployments kn get deployment "${OPT_NAME}" -o name
  tk_evidence 'Requests and limits' tpl "${TPL_resources_list}" deployment "${OPT_NAME}"
  tk_wcheck 'Requests and a memory limit are set on every container' empty '' 8 'Without requests the scheduler cannot place pods sensibly and autoscaling on CPU or memory does not work. Without a memory limit one container can exhaust a node.' 'create-deployment get-pods-without-limits set-namespace-limit-range' tpl "${TPL_resources_missing}" deployment "${OPT_NAME}"
  OPT_SEL="$(tk_get_try tpl "${TPL_selector_of}" deployment "${OPT_NAME}")"
  if [ -n "${OPT_SEL}" ]; then
    tk_wcheck 'No container was killed for using too much memory' empty '' 15 'OOMKilled means the memory limit is too low for what the application needs.' 'diagnose-oom get-pod-memory' tpl '{{range $p := .items}}{{range .status.containerStatuses}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$p.metadata.name}}: OOMKilled{{"\n"}}{{end}}{{end}}{{end}}{{end}}' pods "--selector=${OPT_SEL}"
  fi
  tk_endreport
}

tk_run main
