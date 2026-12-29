#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# generate-mtls-report.sh - Write a mutual TLS report for a namespace - policies, identities and client-side TLS settings (for reviews and audits).
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : ./generate-mtls-report.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='generate-mtls-report'
TK_PURPOSE='Write a mutual TLS report for a namespace - policies, identities and client-side TLS settings (for reviews and audits).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  generate-mtls-report  (version 1.0.0, category 23-mtls)

PURPOSE
  Write a mutual TLS report for a namespace - policies, identities and
  client-side TLS settings (for reviews and audits).

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script collects information about the mTLS settings and writes a report
  you can save or share.

WHEN TO USE
  - You need a status report.
  - You want a record of the state before or after a change.

USAGE
  Linux/macOS   ./generate-mtls-report.sh [OPTIONS]
  Windows       generate-mtls-report.bat [OPTIONS]
  PowerShell    .\generate-mtls-report.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --fail-on-warning     Return exit code 20 when warnings are found
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: markdown, html, text, json, yaml, csv
                        (default: profile value, else markdown)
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
    ./generate-mtls-report.sh --namespace demo --output markdown --output-file ./reports/mtls-demo.md
    ./generate-mtls-report.sh --namespace demo --output html --output-file ./reports/mtls-demo.html
  Windows
    generate-mtls-report.bat --namespace demo --output markdown --output-file .\reports/mtls-demo.md
    generate-mtls-report.bat --namespace demo --output html --output-file .\reports/mtls-demo.html

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>
  kubectl get pods -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  The report lists configuration and identities. It contains no keys and no
  certificates.
  For evidence that traffic IS encrypted, attach the result of verify-mtls
  --service ... --output json.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list peerauthentications
  get, list destinationrules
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
  verify-mtls, get-mtls-status, generate-authorization-report,
  generate-security-report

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
  docs/18-mTLS-Explained.md
  https://istio.io/latest/docs/concepts/security/#mutual-tls-authentication
  https://istio.io/latest/docs/reference/config/security/peer_authentication/
  https://istio.io/latest/docs/tasks/security/authentication/mtls-migration/
  https://docs.spring.io/spring-boot/reference/features/ssl.html
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:markdown,html,text,json,yaml,csv' 0 'Output format: markdown, html, text, json, yaml, csv (default: profile value, else markdown)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_no_sidecar_pods <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_sidecar_pods="${TPL_no_sidecar_pods%$'\n'}"

main() {
  tk_report 'Mutual TLS report'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Generated "$(tk_value 'NOW')"
  tk_show 'Mode in force for the namespace' fn tk_mtls_effective "$(tk_value 'NS')"
  tk_stat 'Running pods without a sidecar' podsWithoutSidecar count tpl "${TPL_no_sidecar_pods}" pods
  tk_evidence 'PeerAuthentications (name, workload, mode, port exceptions)' tpl '{{range .items}}{{.metadata.name}}  workload={{with .spec.selector}}{{range $k, $v := .matchLabels}}{{$v}}{{end}}{{else}}(all){{end}}  mode={{with .spec.mtls}}{{.mode}}{{end}}  ports={{range $p, $m := .spec.portLevelMtls}}{{$p}}:{{$m.mode}} {{end}}{{"\n"}}{{end}}' peerauthentications.security.istio.io
  tk_evidence 'DestinationRules with a TLS mode (name, host, mode)' tpl '{{range .items}}{{$n := .metadata.name}}{{$h := .spec.host}}{{with .spec.trafficPolicy}}{{with .tls}}{{$n}}  {{$h}}  {{.mode}}{{"\n"}}{{end}}{{end}}{{end}}' destinationrules.networking.istio.io
  tk_evidence 'Workload identities (pod, service account, sidecar)' tpl '{{range .items}}{{.metadata.name}}  sa={{or .spec.serviceAccountName "default"}}  sidecar={{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if $has}}yes{{else}}no{{end}}{{"\n"}}{{end}}' pods
  tk_evidence 'Pods without a sidecar' tpl "${TPL_no_sidecar_pods}" pods
  tk_endreport
}

tk_run main
