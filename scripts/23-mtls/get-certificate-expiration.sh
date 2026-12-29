#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# get-certificate-expiration.sh - List the TLS Secrets of a namespace with the expiry date and days left of their certificates.
#
# Category  : 23-mtls (Mutual TLS (Istio-managed and Java-managed))
# Operation : read-only
# Help      : ./get-certificate-expiration.sh --help
#
# Generated from registry/23-mtls.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='get-certificate-expiration'
TK_PURPOSE='List the TLS Secrets of a namespace with the expiry date and days left of their certificates.'
TK_DEPS='kubectl openssl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  get-certificate-expiration  (version 1.0.0, category 23-mtls)

PURPOSE
  List the TLS Secrets of a namespace with the expiry date and days left of
  their certificates.

SIMPLE EXPLANATION
  mTLS is like two employees who both show their staff badges before they
  hand anything over, and then speak in a code nobody else understands. This
  script reads the current mTLS settings and shows them, so you can see what
  exists and how it is doing.

WHEN TO USE
  - You want to see the current mTLS settings.
  - Something looks wrong and you need facts before changing anything.

USAGE
  Linux/macOS   ./get-certificate-expiration.sh [OPTIONS]
  Windows       get-certificate-expiration.bat [OPTIONS]
  PowerShell    .\get-certificate-expiration.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --warn-days VALUE     Mark certificates with fewer days left than this
                        [default: 30]
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: table, json, csv, yaml, markdown,
                        html, text (default: profile value, else table)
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
    ./get-certificate-expiration.sh --namespace istio-ingress
    ./get-certificate-expiration.sh --namespace demo --warn-days 60 --output json
  Windows
    get-certificate-expiration.bat --namespace istio-ingress
    get-certificate-expiration.bat --namespace demo --warn-days 60 --output json

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Only the public certificate (tls.crt) is read. The private key (tls.key)
  is never requested.
  Mesh workload certificates are not Kubernetes Secrets; see
  get-proxy-certificates for those.

REQUIRED DEPENDENCIES
  kubectl, openssl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, openssl not found on PATH.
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
  verify-certificate-expiration, check-certificate-expiration,
  get-proxy-certificates, rotate-certificate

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
tk_arg warn-days value '30' 'posint' 0 'Mark certificates with fewer days left than this'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:table,json,csv,yaml,markdown,html,text' 0 'Output format: table, json, csv, yaml, markdown, html, text (default: profile value, else table)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_table 'SECRET,DAYS-LEFT,VALID-UNTIL,SUBJECT,NAMES' fn tk_tls_secret_rows "$(tk_value 'NS')"
  OPT_SOON="$(tk_get_try fn tk_tls_secret_rows "$(tk_value 'NS')")"
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    d="$(printf '%s' "$_i" | cut -f2)"; case "$d" in ''|*[!0-9-]*) ;; *) if [ "$d" -lt "$OPT_WARN_DAYS" ]; then tk_warn "Secret $(printf '%s' "$_i" | cut -f1): ${d} day(s) left (limit ${OPT_WARN_DAYS})."; fi ;; esac
  done < <(tk_items "${OPT_SOON}")
}

tk_run main
