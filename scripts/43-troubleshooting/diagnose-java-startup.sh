#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-java-startup.sh - Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-java-startup.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-java-startup'
TK_PURPOSE='Diagnose a Java (Spring Boot) Deployment that does not start - crashes, memory, probes, missing configuration and Secrets.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-java-startup  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a Java (Spring Boot) Deployment that does not start - crashes,
  memory, probes, missing configuration and Secrets.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-java-startup.sh --deployment VALUE [OPTIONS]
  Windows       diagnose-java-startup.bat --deployment VALUE [OPTIONS]
  PowerShell    .\diagnose-java-startup.ps1 --deployment VALUE [OPTIONS]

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
    ./diagnose-java-startup.sh --namespace demo --deployment java-api-server
    ./diagnose-java-startup.sh --namespace demo --deployment java-web-client --output markdown
  Windows
    diagnose-java-startup.bat --namespace demo --deployment java-api-server
    diagnose-java-startup.bat --namespace demo --deployment java-web-client --output markdown

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <deployment> -o go-template=<fields>
  kubectl get pods --selector=<sel> -o go-template=<fields>
  kubectl get events --sort-by=.lastTimestamp -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Typical first error lines and what they mean are listed in
  docs/34-Common-Errors.md (for example 'Unable to resolve the Configuration
  with the provided Issuer': the application cannot reach or does not trust
  Keycloak's address).
  With a sidecar the application must wait until the proxy is up; the
  toolkit sets holdApplicationUntilProxyStarts for that.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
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
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-java-logs, get-previous-logs, check-java-health, check-java-readiness,
  diagnose-probe-failure, diagnose-oom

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

IFS= read -r -d '' TPL_imagepull <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{$i := .image}}{{with .state.waiting}}{{if or (eq .reason "ImagePullBackOff") (eq .reason "ErrImagePull") (eq .reason "InvalidImageName") (eq .reason "ErrImageNeverPull")}}{{$n}}/{{$c}}: {{.reason}} for {{$i}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_imagepull="${TPL_imagepull%$'\n'}"

IFS= read -r -d '' TPL_waiting <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .status.initContainerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}} (init): {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{range .status.containerStatuses}}{{$c := .name}}{{with .state.waiting}}{{if and (ne .reason "PodInitializing") (ne .reason "ContainerCreating")}}{{$n}}/{{$c}}: {{.reason}}{{with .message}} - {{printf "%.200s" .}}{{end}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_waiting="${TPL_waiting%$'\n'}"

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

IFS= read -r -d '' TPL_mem_limits <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{range .spec.containers}}{{$n}}/{{.name}}: request {{with .resources.requests}}{{with .memory}}{{.}}{{end}}{{end}} limit {{with .resources.limits}}{{with .memory}}{{.}}{{end}}{{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_mem_limits="${TPL_mem_limits%$'\n'}"

IFS= read -r -d '' TPL_probes <<'TK_BLOCK_EOF' || true
{{range .spec.template.spec.containers}}{{.name}}:{{with .startupProbe}} startup {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (up to {{.failureThreshold}} x {{.periodSeconds}}s);{{end}}{{with .readinessProbe}} readiness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}};{{end}}{{with .livenessProbe}} liveness {{with .httpGet}}GET {{.path}} port {{.port}}{{end}}{{with .tcpSocket}}TCP port {{.port}}{{end}}{{with .exec}}command{{end}} (initial delay {{.initialDelaySeconds}}s){{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_probes="${TPL_probes%$'\n'}"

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
  tk_report 'Java start-up diagnostic report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Deployment "${OPT_DEPLOYMENT}"
  tk_check 'The image can be downloaded' empty '' 15 'The image cannot be pulled.' 'diagnose-image-pull load-java-image-kind' tpl "${TPL_imagepull}" pods "--selector=${OPT_SEL}"
  tk_check 'Configuration and Secrets the pod refers to exist' empty '' 15 'CreateContainerConfigError: a ConfigMap, Secret or key named in the pod does not exist - for the toolkit'\''s applications typically the client secret NAME-oidc or a TLS Secret.' 'sync-keycloak-client-secret check-secret-exists get-pod-events' grep CreateContainerConfigError tpl "${TPL_waiting}" pods "--selector=${OPT_SEL}"
  tk_check 'The application does not crash at start' empty '' 15 'The JVM exits during start-up. The first '\''ERROR'\'' or '\''Caused by:'\'' in the previous log names the reason - very often an unreachable issuer address, a bad property, or a port already in use.' 'get-previous-logs get-java-logs' tpl "${TPL_crashloop}" pods "--selector=${OPT_SEL}"
  tk_evidence 'How containers last ended' tpl "${TPL_last_term}" pods "--selector=${OPT_SEL}"
  tk_check 'No container was killed for memory' empty '' 15 'The memory limit is too small for the JVM plus its non-heap memory.' diagnose-oom tpl "${TPL_oom}" pods "--selector=${OPT_SEL}"
  tk_evidence 'Memory requests and limits' tpl "${TPL_mem_limits}" pods "--selector=${OPT_SEL}"
  tk_evidence Probes tpl "${TPL_probes}" deployment "${OPT_DEPLOYMENT}"
  tk_wcheck 'A startup probe protects the slow start' empty '' 20 'No startup probe. A JVM that needs 30 to 60 seconds can be killed by its liveness probe before it is up.' diagnose-probe-failure tpl '{{range .spec.template.spec.containers}}{{if and .livenessProbe (not .startupProbe)}}{{.name}}{{"\n"}}{{end}}{{end}}' deployment "${OPT_DEPLOYMENT}"
  tk_check 'Every running container is ready' empty '' 15 'The application runs but reports '\''not ready'\'' (/actuator/health/readiness on port 8081): it waits for something - Keycloak, another service, a database.' 'check-java-readiness check-java-health' tpl '{{range .items}}{{$n := .metadata.name}}{{if eq .status.phase "Running"}}{{range .status.containerStatuses}}{{if not .ready}}{{$n}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' pods "--selector=${OPT_SEL}"
  tk_wcheck 'No '\''Unhealthy'\'' events' empty '' 20 'What the kubelet got back from the probes.' get-pod-events last 6 grep Unhealthy tpl "${TPL_warn_events}" events --sort-by=.lastTimestamp
  tk_endreport
}

tk_run main
