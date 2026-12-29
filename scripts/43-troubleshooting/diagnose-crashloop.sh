#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-crashloop.sh - Diagnose containers that crash again and again - exit code, reason, restarts and what to read next.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-crashloop.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-crashloop'
TK_PURPOSE='Diagnose containers that crash again and again - exit code, reason, restarts and what to read next.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-crashloop  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose containers that crash again and again - exit code, reason,
  restarts and what to read next.

SIMPLE EXPLANATION
  A crash loop is a cashier who faints every time the shop opens. Sending in
  the same cashier again does not help - find out why: no breakfast (out of
  memory), a missing key (configuration), or the door hit them (a liveness
  probe that is too strict).

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-crashloop.sh [OPTIONS]
  Windows       diagnose-crashloop.bat [OPTIONS]
  PowerShell    .\diagnose-crashloop.ps1 [OPTIONS]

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
    ./diagnose-crashloop.sh --namespace demo
    ./diagnose-crashloop.sh --namespace demo --pod java-api-server-7d9c8b6f5d-abcde
  Windows
    diagnose-crashloop.bat --namespace demo
    diagnose-crashloop.bat --namespace demo --pod java-api-server-7d9c8b6f5d-abcde

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods [<sel>] -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Exit code 1: the application reported an error - read get-previous-logs.
  137: killed, almost always memory. 143: stopped by Kubernetes, usually by
  a failing liveness probe. 127 or 126: the command does not exist or may
  not be executed.
  Java: an application that needs 40 seconds to start with a liveness probe
  after 10 seconds is restarted forever. Use a startup probe (the toolkit's
  chart does).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list pods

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
  get-crashloop-pods, get-previous-logs, get-restart-history, diagnose-oom,
  diagnose-probe-failure, diagnose-java-startup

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

IFS= read -r -d '' TPL_crashloop <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .state.waiting}}{{if eq .reason "CrashLoopBackOff"}}{{$n}}/{{$c}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_crashloop="${TPL_crashloop%$'\n'}"

IFS= read -r -d '' TPL_last_term <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{$n}}/{{$c}}: {{.reason}}, exit code {{.exitCode}}, at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_last_term="${TPL_last_term%$'\n'}"

IFS= read -r -d '' TPL_oom <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.containerStatuses}}{{$c := .name}}{{$r := .restartCount}}{{with .lastState.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}} (restarts: {{$r}}){{"\n"}}{{end}}{{end}}{{with .state.terminated}}{{if eq .reason "OOMKilled"}}{{$n}}/{{$c}}: killed at {{.finishedAt}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_oom="${TPL_oom%$'\n'}"

IFS= read -r -d '' TPL_waiting <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_waiting="${TPL_waiting%$'\n'}"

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
  tk_report 'Crash loop diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  a=('No container is in a crash loop' empty '' 15 'The program starts and exits, Kubernetes restarts it with growing pauses (10 s, 20 s ... up to 5 min). The exit code and the previous log tell why.' 'get-previous-logs get-pod-events' tpl "${TPL_crashloop}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_check "${a[@]}"
  a=('How containers last ended (pod/container: reason, exit code, time, restarts)' tpl "${TPL_last_term}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_evidence "${a[@]}"
  a=('No container was killed for memory' empty '' 20 'OOMKilled (exit code 137): the memory limit is lower than what the application needs.' diagnose-oom tpl "${TPL_oom}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_wcheck "${a[@]}"
  a=('No container is blocked by missing configuration' empty '' 20 'CreateContainerConfigError: a ConfigMap, Secret or key that the pod refers to does not exist.' 'check-secret-exists get-configmaps' grep CreateContainerConfigError tpl "${TPL_waiting}" pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_wcheck "${a[@]}"
  a=('Liveness probes (a probe that is too impatient kills a slow starter)' tpl '{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{with .livenessProbe}}{{$n}}: initial delay {{.initialDelaySeconds}}s, every {{.periodSeconds}}s, fails after {{.failureThreshold}} misses{{"\n"}}{{end}}{{end}}{{end}}' pods)
  [ -n "${OPT_POD}" ] && a+=("${OPT_SEL}")
  tk_evidence "${a[@]}"
  tk_wcheck 'No '\''Killing'\'' or '\''BackOff'\'' events' empty '' 20 'Recent kubelet events about restarts.' get-pod-events last 8 grep '(BackOff|Killing|Unhealthy)' tpl "${TPL_warn_events}" events --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
