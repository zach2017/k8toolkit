#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-certificate-expiration.sh - Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : read-only
# Help      : ./check-certificate-expiration.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-certificate-expiration'
TK_PURPOSE='Check every TLS certificate of a namespace for expiry - TLS Secrets and cert-manager Certificates.'
TK_DEPS='openssl kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-certificate-expiration  (version 1.0.0, category 38-certificates)

PURPOSE
  Check every TLS certificate of a namespace for expiry - TLS Secrets and
  cert-manager Certificates.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script inspects the certificates
  and tells you PASS or FAIL for each thing it looked at. It only looks; it
  never fixes.

WHEN TO USE
  - Before you start work, to be sure the basics are in place.
  - After a change, to confirm nothing broke.

USAGE
  Linux/macOS   ./check-certificate-expiration.sh [OPTIONS]
  Windows       check-certificate-expiration.bat [OPTIONS]
  PowerShell    .\check-certificate-expiration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --min-days VALUE      Fail for certificates with fewer days left [default:
                        30]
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
    ./check-certificate-expiration.sh --namespace istio-ingress
    ./check-certificate-expiration.sh --namespace demo --min-days 60 --output json
  Windows
    check-certificate-expiration.bat --namespace istio-ingress
    check-certificate-expiration.bat --namespace demo --min-days 60 --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get certificates.cert-manager.io -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Run it regularly (a CI job or a CronJob on a schedule): an expired gateway
  certificate takes every HTTPS address down at once.
  The mesh's own workload certificates are not in Secrets; istiod renews
  them daily (get-proxy-certificates).
  Only tls.crt (public) is read from each Secret.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  get-certificate-expiration, check-certificate-chain, get-certificates,
  renew-certificate, get-proxy-certificates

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
  docs/30-Certificate-Management.md
  https://cert-manager.io/docs/
  https://cert-manager.io/docs/usage/certificate/
  https://cert-manager.io/docs/configuration/ca/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/secure-ingress/
============================================================
TK_HELP_EOF

tk_begin
tk_arg min-days value '30' 'posint' 0 'Fail for certificates with fewer days left'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_not_ready_certs <<'TK_BLOCK_EOF' || true
{{range .items}}{{$n := .metadata.name}}{{$r := "Unknown"}}{{$m := "no status yet"}}{{range .status.conditions}}{{if eq .type "Ready"}}{{$r = .status}}{{$m = .message}}{{end}}{{end}}{{if ne $r "True"}}{{$n}}: {{$m}}{{"\n"}}{{end}}{{end}}
TK_BLOCK_EOF
TPL_not_ready_certs="${TPL_not_ready_certs%$'\n'}"

main() {
  tk_report 'Certificate expiration check'
  tk_field Namespace "$(tk_value 'NS')"
  tk_field Limit "${OPT_MIN_DAYS} day(s)"
  tk_evidence 'TLS Secrets (secret, days left, valid until, subject, names)' fn tk_tls_secret_rows "$(tk_value 'NS')"
  tk_check "No TLS Secret expires within ${OPT_MIN_DAYS} day(s)" empty '' 12 'These certificates expire soon, have expired, or cannot be read (secret, days left, valid until).' 'renew-certificate create-gateway-tls-secret check-certificate-chain' fn tk_tls_secrets_expiring "$(tk_value 'NS')" "${OPT_MIN_DAYS}"
  if tk_ok k get customresourcedefinition certificates.cert-manager.io -o name; then
    tk_check 'Every cert-manager Certificate in the namespace is ready' empty '' 15 'cert-manager could not issue or renew these.' 'describe-certificate get-certificate-requests' tpl "${TPL_not_ready_certs}" certificates.cert-manager.io
  else
    tk_skip 'Every cert-manager Certificate in the namespace is ready' 'cert-manager is not installed; only TLS Secrets were checked.'
  fi
  tk_endreport
}

tk_run main
