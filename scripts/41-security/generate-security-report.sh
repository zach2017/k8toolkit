#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-security-report.sh - Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation).
#
# Category  : 41-security (Security Checks)
# Operation : read-only
# Help      : ./generate-security-report.sh --help
#
# Generated from registry/41-security.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-security-report'
TK_PURPOSE='Produce one security report for the whole cluster (risky workloads, RBAC, exposure, isolation).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-security-report  (version 1.0.0, category 41-security)

PURPOSE
  Produce one security report for the whole cluster (risky workloads, RBAC,
  exposure, isolation).

SIMPLE EXPLANATION
  A report is like the end-of-day summary for the manager: the important
  numbers on one page. This script collects information about the reports
  and writes a report you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-security-report.sh [OPTIONS]
  Windows       generate-security-report.bat [OPTIONS]
  PowerShell    .\generate-security-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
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
    ./generate-security-report.sh
    ./generate-security-report.sh --output html --output-file ./output/security-report.html
    ./generate-security-report.sh --output json --fail-on-warning
  Windows
    generate-security-report.bat
    generate-security-report.bat --output html --output-file .\output/security-report.html
    generate-security-report.bat --output json --fail-on-warning

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get pods -o go-template=<fields>
  kubectl get clusterrolebindings -o go-template=<fields>
  kubectl get clusterroles -o go-template=<fields>
  kubectl get services -o go-template=<fields>
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Counts for system namespaces are included: privileged pods in kube-system
  are normal.
  Run check-namespace-security for a per-namespace view.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  list pods, services, networkpolicies in all namespaces
  list clusterroles, clusterrolebindings
  list Istio security objects (optional; shown as UNKNOWN otherwise)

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
  check-namespace-security, check-public-services,
  get-cluster-security-summary, check-pod-security-standards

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
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_names <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.name}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_names="${TPL_names%$'\n'}"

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

IFS= read -r -d '' TPL_no_mem_limit <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if ne $p.status.phase "Succeeded"}}{{range $p.spec.containers}}{{if not .resources.limits.memory}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{.name}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_mem_limit="${TPL_no_mem_limit%$'\n'}"

IFS= read -r -d '' TPL_env_secret_like <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{range $p.spec.containers}}{{$c := .name}}{{range .env}}{{if .value}}{{$n := printf "%s" .name}}{{if or (eq (printf "%.8s" $n) "PASSWORD") (eq $n "DB_PASSWORD" "SECRET" "CLIENT_SECRET" "API_KEY" "TOKEN" "SPRING_DATASOURCE_PASSWORD" "KC_DB_PASSWORD" "KEYCLOAK_ADMIN_PASSWORD" "KC_BOOTSTRAP_ADMIN_PASSWORD" "POSTGRES_PASSWORD")}}{{$p.metadata.namespace}}/{{$p.metadata.name}}/{{$c}}: {{$n}} is a plain-text value{{"\n"}}{{end}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_env_secret_like="${TPL_env_secret_like%$'\n'}"

IFS= read -r -d '' TPL_cluster_admins <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .roleRef.name "cluster-admin"}}{{$b := .metadata.name}}{{range .subjects}}{{if ne (printf "%.7s" .name) "system:"}}{{.kind}} {{if .namespace}}{{.namespace}}/{{end}}{{.name}} (binding {{$b}}){{"\n"}}{{end}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_cluster_admins="${TPL_cluster_admins%$'\n'}"

IFS= read -r -d '' TPL_wildcard_roles <<'TK_BLOCK_EOF' || true
{{range .items}}{{if ne (printf "%.7s" .metadata.name) "system:"}}{{$n := .metadata.name}}{{$w := false}}{{range .rules}}{{range .verbs}}{{if eq . "*"}}{{range $.items}}{{end}}{{$w = true}}{{end}}{{end}}{{end}}{{if and $w (ne $n "cluster-admin") (ne $n "admin") (ne $n "edit")}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_wildcard_roles="${TPL_wildcard_roles%$'\n'}"

IFS= read -r -d '' TPL_public_lb <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "LoadBalancer"}}{{$int := ""}}{{with .metadata.annotations}}{{$int = index . "service.beta.kubernetes.io/azure-load-balancer-internal"}}{{end}}{{if ne (printf "%v" $int) "true"}}{{.metadata.namespace}}/{{.metadata.name}}: {{range .status.loadBalancer.ingress}}{{or .ip .hostname}} {{end}}ports {{range .spec.ports}}{{.port}} {{end}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_public_lb="${TPL_public_lb%$'\n'}"

IFS= read -r -d '' TPL_nodeports <<'TK_BLOCK_EOF' || true
{{range .items}}{{if eq .spec.type "NodePort"}}{{.metadata.namespace}}/{{.metadata.name}}: node ports {{range .spec.ports}}{{.nodePort}} {{end}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_nodeports="${TPL_nodeports%$'\n'}"

IFS= read -r -d '' TPL_peer_auth <<'TK_BLOCK_EOF' || true
{{range .items}}{{.metadata.namespace}}/{{.metadata.name}}: mode {{or .spec.mtls.mode "(inherited)"}}{{if .spec.selector}} (workload-specific){{end}}{{"\n"}}{{end}}
TK_BLOCK_EOF
TPL_peer_auth="${TPL_peer_auth%$'\n'}"

main() {
  local _i _k _v
  OPT_ALL_NAMESPACES=true
  tk_report 'Cluster security report'
  tk_field Cluster "$(tk_value 'SERVER')"
  tk_section Workloads
  tk_stat Pods pods count tpl "${TPL_names}" pods
  tk_stat 'Privileged containers' privileged_containers count tpl "${TPL_privileged}" pods
  tk_stat 'Pods with host network, PID or IPC' host_access_pods count tpl "${TPL_host_access}" pods
  tk_stat 'hostPath mounts' hostpath_mounts count tpl "${TPL_host_paths}" pods
  tk_stat 'Containers that may run as root' may_run_as_root count tpl "${TPL_may_run_as_root}" pods
  tk_stat 'Containers without a memory limit' no_memory_limit count tpl "${TPL_no_mem_limit}" pods
  tk_evidence 'Privileged containers (expected only in system namespaces)' tpl "${TPL_privileged}" pods
  tk_wcheck 'No password-like environment variable holds a plain-text value' empty '' 8 'Secrets written into pod specifications are visible to everyone who may view pods. Only variable names are shown.' 'check-namespace-security create-secret-from-env' tpl "${TPL_env_secret_like}" pods
  tk_section 'Kubernetes RBAC'
  tk_wcheck 'cluster-admin is granted to few, known subjects' lines-le 3 8 'Every subject listed can do anything in the cluster. Review the list and remove what is not needed.' get-cluster-role-bindings ctpl "${TPL_cluster_admins}" clusterrolebindings
  tk_evidence 'Custom ClusterRoles that use wildcard verbs' ctpl "${TPL_wildcard_roles}" clusterroles
  tk_section Exposure
  tk_wcheck 'No unexpected public load balancers' lines-le 1 8 'More than one Service has a public address. Normally only the ingress gateway does.' check-public-services tpl "${TPL_public_lb}" services
  tk_evidence 'NodePort Services' tpl "${TPL_nodeports}" services
  tk_section Isolation
  tk_stat NetworkPolicies network_policies count tpl "${TPL_names}" networkpolicies
  tk_stat 'Istio PeerAuthentication objects' peer_authentications count tpl "${TPL_names}" peerauthentications.security.istio.io
  tk_stat 'Istio AuthorizationPolicy objects' authorization_policies count tpl "${TPL_names}" authorizationpolicies.security.istio.io
  tk_evidence 'Mesh-wide and namespace mTLS modes' tpl "${TPL_peer_auth}" peerauthentications.security.istio.io
  tk_section Reminders
  tk_infoline 'Kubernetes Secrets are base64 encoded, not encrypted. Check encryption at rest with your platform (AKS: enabled by default for etcd).'
  tk_infoline 'This report reads configuration. It does not scan images for vulnerabilities and it does not test the network. Use an image scanner and verify-mtls / check-network-isolation for that.'
  tk_endreport
}

tk_run main
