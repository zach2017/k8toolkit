#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-namespace-security.sh - Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : ./check-namespace-security.sh --help
#
# Generated from registry/41-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-namespace-security'
TK_PURPOSE='Review the security settings of one namespace (pod security, network isolation, quotas, service accounts, plain-text secrets).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-namespace-security  (version 1.0.0, category 41-security)

PURPOSE
  Review the security settings of one namespace (pod security, network
  isolation, quotas, service accounts, plain-text secrets).

SIMPLE EXPLANATION
  Security checks are like the evening walk-through of the store: are the
  doors locked, is the safe closed, is anyone where they should not be? This
  script inspects the security settings and tells you PASS or FAIL for each
  thing it looked at. It only looks; it never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-namespace-security.sh [OPTIONS]
  Windows       check-namespace-security.bat [OPTIONS]
  PowerShell    .\check-namespace-security.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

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
    ./check-namespace-security.sh --namespace demo
    ./check-namespace-security.sh --namespace demo --output json
    ./check-namespace-security.sh --namespace demo --fail-on-warning
  Windows
    check-namespace-security.bat --namespace demo
    check-namespace-security.bat --namespace demo --output json
    check-namespace-security.bat --namespace demo --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get networkpolicies -o go-template=<fields>
  kubectl get resourcequotas -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Warnings are recommendations; failures are settings an application should
  never need.
  Variable values are never printed, only their names.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list namespace
  get, list pods
  get, list networkpolicies
  get, list resourcequotas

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
  check-pod-security-standards, check-network-isolation,
  generate-security-report, get-namespace-quota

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
  docs/32-Security-Best-Practices.md
  https://kubernetes.io/docs/concepts/security/pod-security-standards/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
  https://kubernetes.io/docs/concepts/security/security-checklist/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_psa_labels <<'TK_BLOCK_EOF' || true
{{with .metadata.labels}}enforce={{or (index . "pod-security.kubernetes.io/enforce") "(not set)"}} audit={{or (index . "pod-security.kubernetes.io/audit") "(not set)"}} warn={{or (index . "pod-security.kubernetes.io/warn") "(not set)"}}{{else}}enforce=(not set) audit=(not set) warn=(not set){{end}}
TK_BLOCK_EOF
TPL_psa_labels="${TPL_psa_labels%$'\n'}"

IFS= read -r -d '' TPL_psa_enforce <<'TK_BLOCK_EOF' || true
{{with .metadata.labels}}{{with index . "pod-security.kubernetes.io/enforce"}}{{.}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_psa_enforce="${TPL_psa_enforce%$'\n'}"

IFS= read -r -d '' TPL_privileged <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range $p.spec.initContainers}}{{if .securityContext.privileged}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}} (init){{"\n"}}{{end}}{{end}}{{range $p.spec.containers}}{{if .securityContext.privileged}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_privileged="${TPL_privileged%$'\n'}"

IFS= read -r -d '' TPL_host_access <<'TK_BLOCK_EOF' || true
{{range .items}}{{if or .spec.hostNetwork .spec.hostPID .spec.hostIPC}}{{.metadata.namespace}}/{{.metadata.name}}:{{if .spec.hostNetwork}} hostNetwork{{end}}{{if .spec.hostPID}} hostPID{{end}}{{if .spec.hostIPC}} hostIPC{{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_host_access="${TPL_host_access%$'\n'}"

IFS= read -r -d '' TPL_may_run_as_root <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{$cu := printf "%v" .securityContext.runAsUser}}{{$safe := false}}{{if .securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if and (ne $cu "<nil>") (ne $cu "<no value>") (ne $cu "0")}}{{$safe = true}}{{end}}{{if or (eq $cu "<nil>") (eq $cu "<no value>")}}{{if $p.spec.securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if $p.spec.securityContext.runAsUser}}{{$safe = true}}{{end}}{{end}}{{if not $safe}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_may_run_as_root="${TPL_may_run_as_root%$'\n'}"

IFS= read -r -d '' TPL_no_mem_limit <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{if not .resources.limits.memory}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_mem_limit="${TPL_no_mem_limit%$'\n'}"

IFS= read -r -d '' TPL_default_deny_ingress <<'TK_BLOCK_EOF' || true
{{range .items}}{{if and (not .spec.podSelector.matchLabels) (not .spec.podSelector.matchExpressions) (not .spec.ingress)}}{{range .spec.policyTypes}}{{if eq . "Ingress"}}x{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_deny_ingress="${TPL_default_deny_ingress%$'\n'}"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

IFS= read -r -d '' TPL_default_sa_token <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne .status.phase "Succeeded"}}{{if eq (or .spec.serviceAccountName "default") "default"}}{{if ne (printf "%v" .spec.automountServiceAccountToken) "false"}}{{.metadata.namespace}}/{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_default_sa_token="${TPL_default_sa_token%$'\n'}"

IFS= read -r -d '' TPL_env_secret_like <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range $p.spec.containers}}{{$c := .name}}{{range .env}}{{if .value}}{{$n := printf "%s" .name}}{{if or (eq (printf "%.8s" $n) "PASSWORD") (eq $n "DB_PASSWORD" "SECRET" "CLIENT_SECRET" "API_KEY" "TOKEN" "SPRING_DATASOURCE_PASSWORD" "KC_DB_PASSWORD" "KEYCLOAK_ADMIN_PASSWORD" "KC_BOOTSTRAP_ADMIN_PASSWORD" "POSTGRES_PASSWORD")}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{$c}}: {{$n}} is a plain-text value{{"\n"}}{{end}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_env_secret_like="${TPL_env_secret_like%$'\n'}"

main() {
  local _i _k _v
  tk_report 'Namespace security check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'Pod Security Admission labels' ctpl "${TPL_psa_labels}" namespace "$(tk_value 'NS')"
  tk_wcheck 'The namespace enforces a Pod Security level' nonempty '' 8 'No '\''enforce'\'' label is set.' 'check-pod-security-standards label-namespace' ctpl "${TPL_psa_enforce}" namespace "$(tk_value 'NS')"
  tk_check 'No privileged containers' empty '' 8 'Privileged containers have full access to the node.' get-privileged-pods tpl "${TPL_privileged}" pods
  tk_check 'No host network, PID or IPC' empty '' 8 'These pods share namespaces with the node.' get-host-network-pods tpl "${TPL_host_access}" pods
  tk_wcheck 'Every container is forced to run as non-root' empty '' 8 'Nothing stops these containers from running as root.' get-root-containers tpl "${TPL_may_run_as_root}" pods
  tk_wcheck 'Every container has a memory limit' empty '' 8 'A container without a memory limit can exhaust its node.' 'get-pods-without-limits set-namespace-limit-range' tpl "${TPL_no_mem_limit}" pods
  tk_wcheck 'A default-deny NetworkPolicy for incoming traffic exists' nonempty '' 8 'Every pod here accepts connections from the whole cluster.' 'create-network-policy check-network-isolation' tpl "${TPL_default_deny_ingress}" networkpolicies
  tk_wcheck 'A ResourceQuota exists' nonempty '' 8 'Nothing limits how much CPU, memory or how many pods this namespace may use.' 'set-namespace-quota get-namespace-quota' tpl "${TPL_names}" resourcequotas
  tk_wcheck 'No pod uses the default ServiceAccount with an API token' empty '' 8 'These pods share one identity and carry a Kubernetes API token they probably do not need. Give each application its own ServiceAccount and switch token mounting off.' 'create-service-account get-pod-service-account' tpl "${TPL_default_sa_token}" pods
  tk_wcheck 'No password-like environment variable holds a plain-text value' empty '' 8 'A secret written directly into a pod specification can be read by everyone who may view pods. Use a Secret (create-secret-from-env) and reference it. Only the variable NAMES are shown here.' 'create-secret-from-env get-pod-yaml' tpl "${TPL_env_secret_like}" pods
  tk_endreport
}

tk_run main
