#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-certificate.sh - Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : ./create-certificate.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-certificate'
TK_PURPOSE='Ask cert-manager for a certificate - creates a Certificate object; the result lands in a TLS Secret and is renewed automatically.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-certificate  (version 1.0.0, category 38-certificates)

PURPOSE
  Ask cert-manager for a certificate - creates a Certificate object; the
  result lands in a TLS Secret and is renewed automatically.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-certificate.sh --name VALUE --issuer VALUE [OPTIONS]
  Windows       create-certificate.bat --name VALUE --issuer VALUE [OPTIONS]
  PowerShell    .\create-certificate.ps1 --name VALUE --issuer VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the Certificate
  --issuer VALUE        Issuer or ClusterIssuer that signs it

OPTIONAL ARGUMENTS
  --secret-name VALUE   Secret to write the certificate and key to (default:
                        NAME-tls)
  --dns-name VALUE      DNS name the certificate is valid for (repeatable)
  --ip-address VALUE    IP address the certificate is valid for (repeatable)
  --common-name VALUE   Subject common name (optional; names belong in
                        --dns-name)
  --issuer-kind VALUE   Kind of the issuer [default: Issuer]
  --days VALUE          Lifetime of each certificate in days [default: 90]
  --renew-days VALUE    Renew this many days before expiry [default: 30]
  --key-algorithm VALUE Algorithm of the private key [default: ECDSA]
  --client              Also allow use as a client certificate (mutual TLS)
  --client-only         Use as a client certificate only
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run
    ./create-certificate.sh --namespace demo --name shop --dns-name shop.demo.local --dns-name www.shop.demo.local --issuer demo-ca
    ./create-certificate.sh --namespace demo --name java-mtls-client --common-name java-mtls-client --client-only --issuer platform-ca --issuer-kind ClusterIssuer --days 30 --renew-days 10
  Windows
    create-certificate.bat --namespace demo --name shop --dns-name shop.demo.local --issuer demo-ca --dry-run
    create-certificate.bat --namespace demo --name shop --dns-name shop.demo.local --dns-name www.shop.demo.local --issuer demo-ca
    create-certificate.bat --namespace demo --name java-mtls-client --common-name java-mtls-client --client-only --issuer platform-ca --issuer-kind ClusterIssuer --days 30 --renew-days 10

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition certificates.cert-manager.io -o name
  kubectl get clusterissuers.cert-manager.io <issuer> -o name
  kubectl get issuers.cert-manager.io <issuer> -o name
  kubectl apply -f <generated manifest: Certificate>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The Secret (type kubernetes.io/tls) holds tls.crt, tls.key and - for CA
  issuers - ca.crt. cert-manager renews it --renew-days before expiry and
  creates a NEW private key each time (rotationPolicy Always).
  Applications must reload the Secret after a renewal. The Istio gateway
  does that by itself; a Java application that reads a mounted keystore
  needs a restart or a reload mechanism.
  Browsers check the DNS names (SANs), never the common name.
  Needs cert-manager (install-cert-manager).
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, list clusterissuers
  get, list issuers
  get, create, patch certificate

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  get-certificates, describe-certificate, check-certificate-chain,
  renew-certificate, create-gateway-certificate, create-ca-issuer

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
tk_arg name value '' 'k8sname' 1 'Name of the Certificate'
tk_arg secret-name value '' 'k8sname' 0 'Secret to write the certificate and key to (default: NAME-tls)'
tk_arg dns-name multi '' 'str' 0 'DNS name the certificate is valid for (repeatable)'
tk_arg ip-address multi '' 'str' 0 'IP address the certificate is valid for (repeatable)'
tk_arg common-name value '' 'str' 0 'Subject common name (optional; names belong in --dns-name)'
tk_arg issuer value '' 'k8sname' 1 'Issuer or ClusterIssuer that signs it'
tk_arg issuer-kind value 'Issuer' 'enum:Issuer,ClusterIssuer' 0 'Kind of the issuer'
tk_arg days value '90' 'posint' 0 'Lifetime of each certificate in days'
tk_arg renew-days value '30' 'posint' 0 'Renew this many days before expiry'
tk_arg key-algorithm value 'ECDSA' 'enum:ECDSA,RSA' 0 'Algorithm of the private key'
tk_arg client flag '' '' 0 'Also allow use as a client certificate (mutual TLS)'
tk_arg client-only flag '' '' 0 'Use as a client certificate only'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_certificate <<'TK_BLOCK_EOF' || true
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  secretName: %{secret-name}
  commonName: %{common-name|q} #?common-name
  duration: %{duration}
  renewBefore: %{renew-before}
  privateKey:
    algorithm: %{key-algorithm}
    size: %{key-size|int}
    rotationPolicy: Always
  usages:
    - digital signature
    - key encipherment
    - server auth #?!client-only
    - client auth #?client|client-only
  dnsNames: #?dns-name
    - %{item|q} #*dns-name
  ipAddresses: #?ip-address
    - %{item|q} #*ip-address
  issuerRef:
    name: %{issuer}
    kind: %{issuer-kind}
    group: cert-manager.io
TK_BLOCK_EOF
TPL_certificate="${TPL_certificate%$'\n'}"

main() {
  if ! tk_ok k get customresourcedefinition certificates.cert-manager.io -o name; then
    tk_fail 6 'cert-manager is not installed (no Certificate CRD). Run install-cert-manager first.'
  fi
  if [ -z "${OPT_DNS_NAME}" ] && [ -z "${OPT_IP_ADDRESS}" ] && [ -z "${OPT_COMMON_NAME}" ]; then
    tk_fail 2 'Give at least one --dns-name (or --ip-address, or --common-name for a client certificate).'
  fi
  [ -z "${OPT_SECRET_NAME}" ] && OPT_SECRET_NAME="${OPT_NAME}-tls"
  tk_limit "${OPT_DAYS}" --days 3650 1
  tk_limit "${OPT_RENEW_DAYS}" --renew-days 3649 1
  OPT_DURATION=''
  OPT_RENEW_BEFORE=''
  [ "$OPT_RENEW_DAYS" -lt "$OPT_DAYS" ] || tk_die "$E_ARGS" "--renew-days (${OPT_RENEW_DAYS}) must be smaller than --days (${OPT_DAYS})."
  OPT_DURATION="$((OPT_DAYS * 24))h"; OPT_RENEW_BEFORE="$((OPT_RENEW_DAYS * 24))h"
  OPT_KEY_SIZE=256
  if [ "${OPT_KEY_ALGORITHM}" = RSA ]; then
    OPT_KEY_SIZE=2048
  fi
  if [ "${OPT_ISSUER_KIND}" = ClusterIssuer ]; then
    if ! tk_ok k get clusterissuers.cert-manager.io "${OPT_ISSUER}" -o name; then
      tk_warn "ClusterIssuer ${OPT_ISSUER} does not exist yet: the certificate stays pending until it does."
    fi
  else
    if ! tk_ok kn get issuers.cert-manager.io "${OPT_ISSUER}" -o name; then
      tk_warn "Issuer ${OPT_ISSUER} does not exist in namespace $(tk_value 'NS') yet: the certificate stays pending until it does."
    fi
  fi
  tk_apply "${TPL_certificate}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "cert-manager now issues it (seconds for a CA issuer). Check: get-certificates --namespace $(tk_value 'NS'), then check-certificate-chain --namespace $(tk_value 'NS') --secret ${OPT_SECRET_NAME}"
  fi
}

tk_run main
