#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-mtls-status.sh - Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : ./get-mtls-status.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-mtls-status'
TK_PURPOSE='Show the mutual TLS situation of a namespace - the mode in force, exceptions, sidecar coverage and client-side TLS settings.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-mtls-status  (version 1.0.0, category 23-mtls)

PURPOSE
  Show the mutual TLS situation of a namespace - the mode in force,
  exceptions, sidecar coverage and client-side TLS settings.

SIMPLE EXPLANATION
  This is the report card for 'do both sides show their badge here?'. It
  shows the rule that is in force, the exceptions, and who has no badge at
  all.

WHEN TO USE
  - You want to see the current mTLS settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-mtls-status.sh [OPTIONS]
  Windows       get-mtls-status.bat [OPTIONS]
  PowerShell    .\get-mtls-status.ps1 [OPTIONS]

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
    ./get-mtls-status.sh --namespace demo
    ./get-mtls-status.sh --namespace demo --output json
  Windows
    get-mtls-status.bat --namespace demo
    get-mtls-status.bat --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get peerauthentications.security.istio.io -o go-template=<fields>
  kubectl get pods -o go-template=<fields>
  kubectl get destinationrules.networking.istio.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Configuration only. verify-mtls adds controlled connection tests,
  certificates and telemetry.
  Order of precedence: a workload-level PeerAuthentication beats the
  namespace-level one, which beats the mesh-wide one in istio-system.
  Without any of them Istio is PERMISSIVE.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get on the non-resource URL /version
  get, list peerauthentications
  get, list pods
  get, list destinationrules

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
  verify-mtls, get-peer-authentication, enable-mtls-strict,
  get-destination-rule-tls, generate-mtls-report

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
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_no_sidecar_pods <<'TK_BLOCK_EOF' || true
{{range $p := .items}}{{if eq .status.phase "Running"}}{{$has := false}}{{range .spec.containers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{range .spec.initContainers}}{{if eq .name "istio-proxy"}}{{$has = true}}{{end}}{{end}}{{if not $has}}{{.metadata.name}}{{"\n"}}{{end}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_no_sidecar_pods="${TPL_no_sidecar_pods%$'\n'}"

main() {
  tk_report 'Mutual TLS status'
  tk_field Namespace "$(tk_value 'NS')"
  tk_show 'Mode in force for the namespace' fn tk_mtls_effective "$(tk_value 'NS')"
  tk_wcheck 'The namespace enforces mutual TLS (STRICT)' match '^STRICT' 20 'The namespace also accepts plain text (PERMISSIVE) or has mutual TLS switched off. Plain-text callers are then not refused.' 'enable-mtls-strict verify-mtls' fn tk_mtls_effective "$(tk_value 'NS')"
  tk_show 'Workload and port exceptions' tpl '{{range .items}}{{if .spec.selector}}{{.metadata.name}}: workload={{range $k, $v := .spec.selector.matchLabels}}{{$v}}{{end}} mode={{with .spec.mtls}}{{.mode}}{{end}} ports={{range $p, $m := .spec.portLevelMtls}}{{$p}}:{{$m.mode}} {{end}}{{"\n"}}{{end}}{{end}}' peerauthentications.security.istio.io
  tk_wcheck 'Every running pod has a sidecar' empty '' 20 'Pods without a sidecar cannot use mesh mutual TLS: STRICT workloads refuse them, and they accept plain text themselves.' 'check-sidecar-injection restart-injected-deployment' tpl "${TPL_no_sidecar_pods}" pods
  tk_wcheck 'No DestinationRule switches TLS off' empty '' 20 'These DestinationRules make callers send plain text (tls.mode DISABLE). STRICT destinations refuse such calls (HTTP 503).' get-destination-rule-tls tpl '{{range .items}}{{$n := .metadata.name}}{{with .spec.trafficPolicy}}{{with .tls}}{{if eq .mode "DISABLE"}}{{$n}}{{"\n"}}{{end}}{{end}}{{end}}{{end}}' destinationrules.networking.istio.io
  tk_endreport
}

tk_run main
