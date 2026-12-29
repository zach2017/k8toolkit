#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# diagnose-certificate.sh - Diagnose a TLS Secret - readable, valid for a host, not expiring, chain complete - and cert-manager's state for it.
#
# Category  : 43-troubleshooting (Troubleshooting)
# Operation : read-only
# Help      : ./diagnose-certificate.sh --help
#
# Generated from registry/43-troubleshooting.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='diagnose-certificate'
TK_PURPOSE='Diagnose a TLS Secret - readable, valid for a host, not expiring, chain complete - and cert-manager'\''s state for it.'
TK_DEPS='openssl kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  diagnose-certificate  (version 1.0.0, category 43-troubleshooting)

PURPOSE
  Diagnose a TLS Secret - readable, valid for a host, not expiring, chain
  complete - and cert-manager's state for it.

SIMPLE EXPLANATION
  Troubleshooting is like a store detective's work: collect the evidence
  first, then explain what happened, and only then decide what to fix. This
  script gathers evidence about the problems, explains what it found in
  plain language and suggests what to check next. It never changes anything.

WHEN TO USE
  - Something is broken and you do not know why yet.
  - You want a report to share with a teammate.

USAGE
  Linux/macOS   ./diagnose-certificate.sh --secret VALUE [OPTIONS]
  Windows       diagnose-certificate.bat --secret VALUE [OPTIONS]
  PowerShell    .\diagnose-certificate.ps1 --secret VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --secret VALUE        TLS Secret to look at

OPTIONAL ARGUMENTS
  --host VALUE          Host name the certificate must be valid for
  --min-days VALUE      Fail when fewer days are left [default: 14]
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
    ./diagnose-certificate.sh --namespace istio-ingress --secret demo-tls --host shop.demo.local
    ./diagnose-certificate.sh --namespace demo --secret java-mtls-server-tls
  Windows
    diagnose-certificate.bat --namespace istio-ingress --secret demo-tls --host shop.demo.local
    diagnose-certificate.bat --namespace demo --secret java-mtls-server-tls

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get secret <secret> -o go-template=<fields>
  kubectl get secret <secret> -o jsonpath={.type}
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get certificates.cert-manager.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only public parts of the Secret are read (tls.crt, ca.crt); the private
  key is never requested.
  Browser says 'not trusted' although everything passes here: the browser
  does not know the CA. That is expected for a demonstration CA.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
  get, list secret
  get on the non-resource URL /version
  get, list customresourcedefinition
  get, list certificates

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): openssl, kubectl not found on PATH.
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
  check-certificate-chain, check-certificate-expiration,
  validate-tls-endpoint, get-certificates, renew-certificate,
  diagnose-istio-gateway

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
tk_arg secret value '' 'k8sname' 1 'TLS Secret to look at'
tk_arg host value '' 'str' 0 'Host name the certificate must be valid for'
tk_arg min-days value '14' 'posint' 0 'Fail when fewer days are left'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_secret_crt <<'TK_BLOCK_EOF' || true
{{with .data}}{{with index . "tls.crt"}}{{. | base64decode}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_secret_crt="${TPL_secret_crt%$'\n'}"

main() {
  local _i _k _v
  tk_write_to "$(tk_value 'TMP')/tls.crt" tpl "${TPL_secret_crt}" secret "${OPT_SECRET}"
  tk_write_to "$(tk_value 'TMP')/ca.crt" tpl '{{with .data}}{{with index . "ca.crt"}}{{. | base64decode}}{{end}}{{end}}' secret "${OPT_SECRET}"
  OPT_HASCA="$(tk_get fn tk_file_lines "$(tk_value 'TMP')/ca.crt")" || exit $?
  tk_report 'Certificate diagnostic report'
  tk_field Secret "$(tk_value 'NS')/${OPT_SECRET}"
  tk_check 'The Secret is of type kubernetes.io/tls' eq kubernetes.io/tls 8 'Gateways and most servers expect a TLS Secret with the keys tls.crt and tls.key.' 'create-gateway-tls-secret create-kubernetes-tls-secret' kn get secret "${OPT_SECRET}" -o 'jsonpath={.type}'
  tk_check 'tls.crt holds a readable certificate' ok '' 12 'tls.crt is empty or not a PEM certificate.' create-gateway-tls-secret fn tk_cert_days_left "$(tk_value 'TMP')/tls.crt"
  tk_evidence Certificate fn tk_cert_info "$(tk_value 'TMP')/tls.crt"
  tk_check "At least ${OPT_MIN_DAYS} day(s) are left" ge "${OPT_MIN_DAYS}" 12 'Expired or about to expire. Clients refuse an expired certificate.' 'renew-certificate check-certificate-expiration' fn tk_cert_days_left "$(tk_value 'TMP')/tls.crt"
  if [ -n "${OPT_HOST}" ]; then
    tk_check "The certificate is valid for ${OPT_HOST}" ok '' 12 'The host name is not among the subject alternative names: browsers show a name mismatch.' 'create-gateway-certificate create-server-certificate' fn tk_cert_has_san "$(tk_value 'TMP')/tls.crt" "${OPT_HOST}"
  fi
  if [ "${OPT_HASCA}" != 0 ]; then
    tk_check 'The chain leads to the CA stored in the Secret (ca.crt)' ok '' 12 'The certificate does not chain to ca.crt: an intermediate is missing, or the CA was replaced.' check-certificate-chain fn tk_cert_verify "$(tk_value 'TMP')/ca.crt" "$(tk_value 'TMP')/tls.crt"
  else
    tk_skip 'The chain leads to the CA stored in the Secret' 'The Secret has no ca.crt. Check a live address against a CA file with validate-tls-endpoint.'
  fi
  if tk_ok k get customresourcedefinition certificates.cert-manager.io -o name; then
    tk_evidence 'cert-manager Certificates that write this Secret (name: ready, not after)' tpl "{{range .items}}{{if eq .spec.secretName \"${OPT_SECRET}\"}}{{.metadata.name}}: {{range .status.conditions}}{{if eq .type \"Ready\"}}{{.status}} {{.message}}{{end}}{{end}}, {{.status.notAfter}}{{\"\\n\"}}{{end}}{{end}}" certificates.cert-manager.io
  else
    tk_skip 'cert-manager state' 'cert-manager is not installed; the Secret is maintained by hand.'
  fi
  tk_endreport
}

tk_run main
