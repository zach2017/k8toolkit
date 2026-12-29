#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-postgresql.sh - Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-postgresql.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-postgresql'
TK_PURPOSE='Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-postgresql  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose PostgreSQL - pod, volume, Secret, readiness and restarts.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-postgresql.sh [OPTIONS]
  Windows       diagnose-postgresql.bat [OPTIONS]
  PowerShell    .\diagnose-postgresql.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        POSTGRES_NAMESPACE)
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
    ./diagnose-postgresql.sh
    ./diagnose-postgresql.sh --output json
  Windows
    diagnose-postgresql.bat
    diagnose-postgresql.bat --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get statefulsets --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get pods --selector=app.kubernetes.io/name=postgresql -o go-template=<fields>
  kubectl get persistentvolumeclaims -o go-template=<fields>
  kubectl get secret postgresql-auth -o name
  kubectl get events --field-selector=type=Warning --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  To test a real connection and query use check-postgresql-connectivity; to
  see who is connected get-postgresql-connections.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list statefulsets
  get, list pods
  get, list persistentvolumeclaims
  get, list secret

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
  get-postgresql-status, check-postgresql-readiness,
  check-postgresql-connectivity, get-postgresql-errors, diagnose-storage,
  diagnose-keycloak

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
tk_arg namespace value '@CFG:POSTGRES_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value POSTGRES_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_sts_not_ready <<'TK_BLOCK_EOF' || true
{{if not .items}}none found{{"\n"}}{{end}}{{range .items}}{{if ne (or .status.readyReplicas 0) (or .spec.replicas 0)}}{{.metadata.name}} {{or .status.readyReplicas 0}}/{{.spec.replicas}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_sts_not_ready="${TPL_sts_not_ready%$'\n'}"

IFS= read -r -d '' TPL_waiting <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_waiting="${TPL_waiting%$'\n'}"

IFS= read -r -d '' TPL_pvc_unbound <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Bound"}}{{.metadata.name}}: {{.status.phase}} (class {{with .spec.storageClassName}}{{.}}{{else}}default{{end}}, {{.spec.resources.requests.storage}}){{"\n"}}{{end}}{{end}}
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
  tk_report 'PostgreSQL diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_check 'PostgreSQL is installed and every replica is ready' empty '' 15 'PostgreSQL is missing or not ready.' 'get-postgresql-status get-postgresql-logs' tpl "${TPL_sts_not_ready}" statefulsets --selector=app.kubernetes.io/name=postgresql
  tk_check 'No PostgreSQL container is blocked' empty '' 15 'CreateContainerConfigError: Secret postgresql-auth is missing. CrashLoopBackOff: read the previous log - a data directory from another major version, or no space left.' 'create-postgresql-secret get-previous-logs' tpl "${TPL_waiting}" pods --selector=app.kubernetes.io/name=postgresql
  tk_check 'Its volume claim is Bound' empty '' 15 'The database has no disk.' 'diagnose-storage get-postgresql-storage' tpl "${TPL_pvc_unbound}" persistentvolumeclaims
  tk_check 'Secret postgresql-auth exists' ok '' 6 'The database credentials are missing.' create-postgresql-secret kn get secret postgresql-auth -o name
  tk_wcheck 'PostgreSQL did not restart often' empty '' 20 'Restarts of a database are never routine: out of memory, a full disk, or a failing liveness probe.' 'diagnose-oom get-previous-logs' tpl "${TPL_restarts}" pods --selector=app.kubernetes.io/name=postgresql
  tk_wcheck 'The pods have no Istio sidecar (as the toolkit intends)' empty '' 20 'The database namespace is meant to stay outside the mesh. A sidecar here changes how clients must connect.' check-sidecar-injection tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}' pods --selector=app.kubernetes.io/name=postgresql
  tk_wcheck 'No recent warning events' empty '' 20 'Warnings in the database namespace.' get-postgresql-errors last 8 tpl "${TPL_warn_events}" events --field-selector=type=Warning --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
