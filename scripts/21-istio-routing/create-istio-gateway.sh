#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-istio-gateway.sh - Create or update an Istio Gateway - the listener configuration of the ingress gateway for a set of hosts.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./create-istio-gateway.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-istio-gateway'
TK_PURPOSE='Create or update an Istio Gateway - the listener configuration of the ingress gateway for a set of hosts.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-istio-gateway  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update an Istio Gateway - the listener configuration of the
  ingress gateway for a set of hosts.

SIMPLE EXPLANATION
  A Gateway is the sign on the store's front door: which shop names are
  behind this door, and that visitors must use the secure entrance. It does
  not say where each visitor goes next; routes (VirtualServices) do that.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-istio-gateway.sh --name VALUE --host VALUE [OPTIONS]
  Windows       create-istio-gateway.bat --name VALUE --host VALUE [OPTIONS]
  PowerShell    .\create-istio-gateway.ps1 --name VALUE --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the object
  --host VALUE          Host name the route answers for (repeatable)

OPTIONAL ARGUMENTS
  --credential-name VALUE
                        TLS Secret in this namespace; adds an HTTPS listener
                        on port 443
  --no-http             Do not listen on port 80 at all
  --no-redirect         Serve plain HTTP on port 80 instead of redirecting
                        it to HTTPS
  --gateway-label VALUE Label of the gateway pods (default:
                        ISTIO_GATEWAY_SELECTOR of the profile) (repeatable)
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
    ./create-istio-gateway.sh --name shop-gateway --host shop.demo.local --credential-name demo-tls --dry-run
    ./create-istio-gateway.sh --name shop-gateway --host shop.demo.local --host api.shop.demo.local --credential-name demo-tls
  Windows
    create-istio-gateway.bat --name shop-gateway --host shop.demo.local --credential-name demo-tls --dry-run
    create-istio-gateway.bat --name shop-gateway --host shop.demo.local --host api.shop.demo.local --credential-name demo-tls

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <credential-name> -o name
  kubectl apply -f <generated manifest: Gateway>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Create it in the namespace of the gateway pods (the default namespace of
  this script), next to the TLS Secret.
  The catch-all host '*' is refused: a gateway that answers for every name
  also answers for names you never meant to publish.
  With a TLS Secret, port 80 only redirects to HTTPS unless --no-redirect is
  given.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  get, create, patch gateway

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
  get-istio-gateways, create-gateway-tls-secret, create-virtual-service,
  check-gateway-listeners, delete-istio-gateway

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
  docs/16-Istio-Routing.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/reference/config/networking/destination-rule/
  https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Name of the object'
tk_arg host multi '' 'host' 1 'Host name the route answers for (repeatable)'
tk_arg credential-name value '' 'k8sname' 0 'TLS Secret in this namespace; adds an HTTPS listener on port 443'
tk_arg no-http flag '' '' 0 'Do not listen on port 80 at all'
tk_arg no-redirect flag '' '' 0 'Serve plain HTTP on port 80 instead of redirecting it to HTTPS'
tk_arg gateway-label multi '' 'kv' 0 'Label of the gateway pods (default: ISTIO_GATEWAY_SELECTOR of the profile)'
tk_arg namespace value '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value ISTIO_GATEWAY_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_gateway <<'TK_BLOCK_EOF' || true
apiVersion: networking.istio.io/v1
kind: Gateway
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  selector:
    %{k}: %{v|q} #*gateway-label
  servers:
    - port: #?!no-http
        number: 80 #?!no-http
        name: http #?!no-http
        protocol: HTTP #?!no-http
      hosts: #?!no-http
        - %{item|q} #*host #?!no-http
      tls: #?redirect
        httpsRedirect: true #?redirect
    - port: #?credential-name
        number: 443 #?credential-name
        name: https #?credential-name
        protocol: HTTPS #?credential-name
      hosts: #?credential-name
        - %{item|q} #*host #?credential-name
      tls: #?credential-name
        mode: SIMPLE #?credential-name
        credentialName: %{credential-name} #?credential-name
        minProtocolVersion: TLSV1_2 #?credential-name
TK_BLOCK_EOF
TPL_gateway="${TPL_gateway%$'\n'}"

main() {
  [ -z "${OPT_GATEWAY_LABEL}" ] && OPT_GATEWAY_LABEL="$(tk_value 'CFG.ISTIO_GATEWAY_SELECTOR')"
  if [ -n "${OPT_NO_HTTP}" ]; then
    if [ -z "${OPT_CREDENTIAL_NAME}" ]; then
      tk_fail 2 'Nothing to serve: --no-http was given without --credential-name (HTTPS).'
    fi
  else
    if [ -n "${OPT_CREDENTIAL_NAME}" ]; then
      if [ -z "${OPT_NO_REDIRECT}" ]; then
        OPT_REDIRECT=true
      fi
    fi
  fi
  if [ -n "${OPT_CREDENTIAL_NAME}" ]; then
    if ! tk_ok kn get secret "${OPT_CREDENTIAL_NAME}" -o name; then
      tk_warn "TLS Secret ${OPT_CREDENTIAL_NAME} does not exist in namespace $(tk_value 'NS') yet. The HTTPS listener stays inactive until it does (create-gateway-tls-secret)."
    fi
  else
    tk_warn 'No --credential-name: this Gateway serves plain HTTP only. Passwords and tokens must never travel over it.'
  fi
  tk_apply "${TPL_gateway}"
}

tk_run main
