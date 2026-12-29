#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-gateway-certificate.sh - Ask cert-manager for the Istio gateway's certificate - a Certificate in the gateway's namespace whose Secret the Gateway resource names as credentialName.
#
# Category  : 38-certificates (Certificates and cert-manager)
# Operation : CHANGE (modifies resources)
# Help      : ./create-gateway-certificate.sh --help
#
# Generated from registry/38-certificates.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-gateway-certificate'
TK_PURPOSE='Ask cert-manager for the Istio gateway'\''s certificate - a Certificate in the gateway'\''s namespace whose Secret the Gateway resource names as credentialName.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-gateway-certificate  (version 1.0.0, category 38-certificates)

PURPOSE
  Ask cert-manager for the Istio gateway's certificate - a Certificate in
  the gateway's namespace whose Secret the Gateway resource names as
  credentialName.

SIMPLE EXPLANATION
  A certificate is like a staff badge printed by head office: it proves who
  you are, and it has an expiry date. This script creates new certificates
  from the options you give it.

WHEN TO USE
  - You need a new certificate.

USAGE
  Linux/macOS   ./create-gateway-certificate.sh --host VALUE --issuer VALUE [OPTIONS]
  Windows       create-gateway-certificate.bat --host VALUE --issuer VALUE [OPTIONS]
  PowerShell    .\create-gateway-certificate.ps1 --host VALUE --issuer VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --host VALUE          Host name the gateway serves, for example
                        shop.demo.local (repeatable; a wildcard such as
                        *.demo.local is allowed)
  --issuer VALUE        Issuer or ClusterIssuer that signs it

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Certificate [default: demo-gateway]
  --secret-name VALUE   Secret the Gateway refers to (credentialName)
                        [default: demo-tls]
  --issuer-kind VALUE   Kind of the issuer [default: ClusterIssuer]
  --days VALUE          Lifetime of each certificate in days [default: 90]
  --renew-days VALUE    Renew this many days before expiry [default: 30]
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
    ./create-gateway-certificate.sh --host shop.demo.local --host keycloak.demo.local --issuer platform-ca --dry-run
    ./create-gateway-certificate.sh --host '*.demo.local' --issuer platform-ca
  Windows
    create-gateway-certificate.bat --host shop.demo.local --host keycloak.demo.local --issuer platform-ca --dry-run
    create-gateway-certificate.bat --host '*.demo.local' --issuer platform-ca

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: create-certificate --namespace <ns> --name <name> --secret-name <secret-name>
  [--dns-name=<_>] --issuer <issuer> --issuer-kind <issuer-kind> --days <days> --renew-days
  <renew-days> [--dry-run] [--context=<ctx>]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  For the Istio gateway the Secret must be in the namespace of the gateway
  PODS (ISTIO_GATEWAY_NAMESPACE, by default istio-ingress), not next to the
  application.
  The gateway picks up a renewed Secret by itself, without a restart.
  For names that browsers on the internet must trust, use a public ACME
  issuer (for example Let's Encrypt); that needs a real domain and is
  outside this demonstration.
  Needs cert-manager (install-cert-manager).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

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
  create-certificate, create-gateway-tls-secret, install-gateway-config,
  check-certificate-chain, validate-tls-endpoint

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
tk_arg name value 'demo-gateway' 'k8sname' 0 'Name of the Certificate'
tk_arg secret-name value 'demo-tls' 'k8sname' 0 'Secret the Gateway refers to (credentialName)'
tk_arg host multi '' 'str' 1 'Host name the gateway serves, for example shop.demo.local (repeatable; a wildcard such as *.demo.local is allowed)'
tk_arg issuer value '' 'k8sname' 1 'Issuer or ClusterIssuer that signs it'
tk_arg issuer-kind value 'ClusterIssuer' 'enum:Issuer,ClusterIssuer' 0 'Kind of the issuer'
tk_arg days value '90' 'posint' 0 'Lifetime of each certificate in days'
tk_arg renew-days value '30' 'posint' 0 'Renew this many days before expiry'
tk_arg namespace value '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  if [ "${OPT_ISSUER_KIND}" = Issuer ]; then
    tk_note "An Issuer must live in the same namespace as the Certificate: $(tk_value 'NS')."
  fi
  a=(create-certificate --namespace "$(tk_value 'NS')" --name "${OPT_NAME}" --secret-name "${OPT_SECRET_NAME}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--dns-name=${_i}"); done < <(tk_items "${OPT_HOST}")
  a+=(--issuer)
  a+=("${OPT_ISSUER}")
  a+=(--issuer-kind)
  a+=("${OPT_ISSUER_KIND}")
  a+=(--days)
  a+=("${OPT_DAYS}")
  a+=(--renew-days)
  a+=("${OPT_RENEW_DAYS}")
  [ -n "${OPT_DRY_RUN}" ] && a+=(--dry-run)
  true && a+=("--context=$(tk_value 'CTX')")
  tk_call "${a[@]}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Use it in the Gateway: credentialName ${OPT_SECRET_NAME} (install-gateway-config reads tls.credentialName from its values)."
  fi
}

tk_run main
