#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-pod-security-standards.sh - Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : ./check-pod-security-standards.sh --help
#
# Generated from registry/41-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-pod-security-standards'
TK_PURPOSE='Compare the pods of a namespace with the Kubernetes Pod Security Standards (baseline and restricted).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-pod-security-standards  (version 1.0.0, category 41-security)

PURPOSE
  Compare the pods of a namespace with the Kubernetes Pod Security Standards
  (baseline and restricted).

SIMPLE EXPLANATION
  The Pod Security Standards are three levels of house rules for pods:
  privileged (anything goes), baseline (no obviously dangerous settings) and
  restricted (current best practice). A namespace can enforce a level with a
  label, and Kubernetes then refuses pods that break the rules.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-pod-security-standards.sh [OPTIONS]
  Windows       check-pod-security-standards.bat [OPTIONS]
  PowerShell    .\check-pod-security-standards.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --level VALUE         Level to test the existing pods against [default:
                        restricted]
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
    ./check-pod-security-standards.sh --namespace demo
    ./check-pod-security-standards.sh --namespace demo --level baseline
    ./check-pod-security-standards.sh --namespace demo --output json --fail-on-warning
  Windows
    check-pod-security-standards.bat --namespace demo
    check-pod-security-standards.bat --namespace demo --level baseline
    check-pod-security-standards.bat --namespace demo --output json --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get namespace <ns> -o go-template=<fields>
  kubectl label --dry-run=server --overwrite namespace <ns>
  pod-security.kubernetes.io/enforce=<level>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The dry run asks the API server to pretend to set the enforce label. Its
  warnings name the pods that would violate the level. Nothing is changed.
  Namespaces with Istio sidecars need the Istio CNI plugin (or ambient mode)
  to meet the restricted level, because the classic init container needs
  NET_ADMIN.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get namespaces
  list pods
  patch namespaces (only for the server-side dry run; without it that check
  is reported as UNKNOWN)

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
  check-namespace-security, get-privileged-pods, get-root-containers,
  label-namespace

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
tk_arg level value 'restricted' 'enum:baseline,restricted' 0 'Level to test the existing pods against'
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

IFS= read -r -d '' TPL_host_paths <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range $p.spec.volumes}}{{with .hostPath}}{{$p.metadata.namespace}}/{{$p.metadata.name}}: {{.path}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_host_paths="${TPL_host_paths%$'\n'}"

IFS= read -r -d '' TPL_may_run_as_root <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{$cu := printf "%v" .securityContext.runAsUser}}{{$safe := false}}{{if .securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if and (ne $cu "<nil>") (ne $cu "<no value>") (ne $cu "0")}}{{$safe = true}}{{end}}{{if or (eq $cu "<nil>") (eq $cu "<no value>")}}{{if $p.spec.securityContext.runAsNonRoot}}{{$safe = true}}{{end}}{{if $p.spec.securityContext.runAsUser}}{{$safe = true}}{{end}}{{end}}{{if not $safe}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_may_run_as_root="${TPL_may_run_as_root%$'\n'}"

IFS= read -r -d '' TPL_priv_escalation <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{if ne (printf "%v" .securityContext.allowPrivilegeEscalation) "false"}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_priv_escalation="${TPL_priv_escalation%$'\n'}"

IFS= read -r -d '' TPL_added_caps <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range $p.spec.containers}}{{if .securityContext.capabilities.add}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}: {{range .securityContext.capabilities.add}}{{.}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_added_caps="${TPL_added_caps%$'\n'}"

main() {
  tk_report 'Pod Security Standards check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field 'Level tested' "${OPT_LEVEL}"
  tk_show 'Pod Security Admission labels of the namespace' ctpl "${TPL_psa_labels}" namespace "$(tk_value 'NS')"
  tk_wcheck 'The namespace enforces a Pod Security level' nonempty '' 8 'No '\''enforce'\'' label: any pod, even a privileged one, can be created here. Add one with label-namespace or create-namespace --pod-security.' 'label-namespace create-namespace describe-namespace' ctpl "${TPL_psa_enforce}" namespace "$(tk_value 'NS')"
  tk_section 'What the API server says (server-side dry run, nothing is changed)'
  tk_wcheck "Existing pods satisfy the '${OPT_LEVEL}' level" nomatch violat 8 'The API server reports that existing pods would violate this level. The pods are named below.' 'get-privileged-pods get-root-containers get-unrestricted-capabilities' witherr k label --dry-run=server --overwrite namespace "$(tk_value 'NS')" "pod-security.kubernetes.io/enforce=${OPT_LEVEL}"
  tk_section 'Baseline rules (must never be broken by an application)'
  tk_check 'No privileged containers' empty '' 8 'Privileged containers have full access to the node.' get-privileged-pods tpl "${TPL_privileged}" pods
  tk_check 'No host network, PID or IPC' empty '' 8 'These pods share namespaces with the node.' get-host-network-pods tpl "${TPL_host_access}" pods
  tk_check 'No hostPath volumes' empty '' 8 'These pods mount folders of the node.' get-host-path-volumes tpl "${TPL_host_paths}" pods
  tk_section 'Restricted rules (recommended for applications)'
  tk_wcheck 'Every container is forced to run as non-root' empty '' 8 'Nothing stops these containers from running as root.' get-root-containers tpl "${TPL_may_run_as_root}" pods
  tk_wcheck 'Privilege escalation is blocked everywhere' empty '' 8 'allowPrivilegeEscalation is not set to false for these containers.' get-unrestricted-capabilities tpl "${TPL_priv_escalation}" pods
  tk_wcheck 'No container adds capabilities' empty '' 8 'These containers add Linux capabilities.' get-unrestricted-capabilities tpl "${TPL_added_caps}" pods
  tk_endreport
}

tk_run main
