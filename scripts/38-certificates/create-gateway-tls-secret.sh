#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-gateway-tls-secret.sh - Create or update the Istio gateway's TLS Secret from certificate and key files you already have (no cert-manager needed).
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : ./create-gateway-tls-secret.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-gateway-tls-secret'
TK_PURPOSE='Create or update the Istio gateway'\''s TLS Secret from certificate and key files you already have (no cert-manager needed).'
TK_DEPS='openssl kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-gateway-tls-secret  (version 1.0.0, category 38-certificates)

PURPOSE
  Create or update the Istio gateway's TLS Secret from certificate and key
  files you already have (no cert-manager needed).

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-gateway-tls-secret.sh --cert-file VALUE --key-file VALUE [OPTIONS]
  Windows       create-gateway-tls-secret.bat --cert-file VALUE --key-file VALUE [OPTIONS]
  PowerShell    .\create-gateway-tls-secret.ps1 --cert-file VALUE --key-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --cert-file VALUE     Certificate file (PEM): the server certificate
                        followed by any intermediate CA certificates
  --key-file VALUE      Private key file (PEM)

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Secret (the Gateway's credentialName)
                        [default: demo-tls]
  --ca-file VALUE       CA certificate to store as ca.crt (only needed when
                        the gateway checks client certificates)
  --namespace VALUE     Namespace of the component (default: profile value
                        ISTIO_GATEWAY_NAMESPACE)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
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
    ./create-gateway-tls-secret.sh --cert-file ./certificates/gateway-fullchain.crt --key-file ./certificates/gateway.key --dry-run
    ./create-gateway-tls-secret.sh --cert-file ./certificates/gateway-fullchain.crt --key-file ./certificates/gateway.key
  Windows
    create-gateway-tls-secret.bat --cert-file .\certificates/gateway-fullchain.crt --key-file .\certificates/gateway.key --dry-run
    create-gateway-tls-secret.bat --cert-file .\certificates/gateway-fullchain.crt --key-file .\certificates/gateway.key

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl create secret generic <name> --type=kubernetes.io/tls --from-file=tls.crt=<cert-file>
  --from-file=tls.key=<key-file> [--from-file=ca.crt=<ca-file>] --dry-run=client -o yaml | kubectl
  apply -f -

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  For the Istio gateway the Secret must be in the namespace of the gateway
  PODS (ISTIO_GATEWAY_NAMESPACE, by default istio-ingress), not next to the
  application.
  Create demonstration files with create-demo-ca and
  create-server-certificate; for a company CA use the files your CA team
  hands you.
  The key is read from the file by kubectl; it never appears on a command
  line or in the output.
  tls.crt must contain the full chain (server certificate first, then
  intermediates), or clients cannot build the chain.

REQUIRED DEPENDENCIES
  openssl, kubectl

REQUIRED PERMISSIONS
  get, create, patch secret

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  create-server-certificate, create-demo-ca, create-gateway-certificate,
  install-gateway-config, check-certificate-chain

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
tk_arg name value 'demo-tls' 'k8sname' 0 'Name of the Secret (the Gateway'\''s credentialName)'
tk_arg cert-file value '' 'file' 1 'Certificate file (PEM): the server certificate followed by any intermediate CA certificates'
tk_arg key-file value '' 'file' 1 'Private key file (PEM)'
tk_arg ca-file value '' 'file' 0 'CA certificate to store as ca.crt (only needed when the gateway checks client certificates)'
tk_arg namespace value '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a
  OPT_DAYS="$(tk_get_try fn tk_cert_days_left "${OPT_CERT_FILE}")"
  if [ -z "${OPT_DAYS}" ]; then
    tk_fail 12 "No readable certificate in ${OPT_CERT_FILE} (PEM expected)."
  fi
  a=("TLS Secret ${OPT_NAME}" secret generic "${OPT_NAME}" --type=kubernetes.io/tls "--from-file=tls.crt=${OPT_CERT_FILE}" "--from-file=tls.key=${OPT_KEY_FILE}")
  [ -n "${OPT_CA_FILE}" ] && a+=("--from-file=ca.crt=${OPT_CA_FILE}")
  tk_ensure "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Secret ${OPT_NAME} in namespace $(tk_value 'NS') holds a certificate with ${OPT_DAYS} day(s) left. Nothing renews it: put the date in your calendar (check-certificate-expiration)."
  fi
}

tk_run main
