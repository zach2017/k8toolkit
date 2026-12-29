#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-istio-routing.sh - Install the routes of the demonstration applications (one VirtualService per host) with the toolkit's Helm chart.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./install-istio-routing.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-istio-routing'
TK_PURPOSE='Install the routes of the demonstration applications (one VirtualService per host) with the toolkit'\''s Helm chart.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  install-istio-routing  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Install the routes of the demonstration applications (one VirtualService
  per host) with the toolkit's Helm chart.

SIMPLE EXPLANATION
  Routing rules are like the signs above the aisles: they decide which
  department a customer is sent to. This script installs the pinned version
  of the routing rules with Helm and waits until it is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-istio-routing.sh [OPTIONS]
  Windows       install-istio-routing.bat [OPTIONS]
  PowerShell    .\install-istio-routing.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --release VALUE       Helm release name [default: istio-routing]
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
  --timeout VALUE       Time limit, for example 120 or 5m [default: profile
                        DEFAULT_TIMEOUT]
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
    ./install-istio-routing.sh --dry-run
    ./install-istio-routing.sh
    ./install-istio-routing.sh --namespace demo --values ./my-routes.yaml
  Windows
    install-istio-routing.bat --dry-run
    install-istio-routing.bat
    install-istio-routing.bat --namespace demo --values .\my-routes.yaml

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm upgrade --install <release> <root>/helm/istio-routing --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Hosts, the gateway and the Keycloak address come from your profile.
  Advanced routes (canary weights, subsets, circuit breakers) go into a
  values file passed with --values; see helm/istio-routing/README.md.
  The Keycloak route blocks /admin, /metrics and /health: the administration
  console stays off the public route.
  Keep ONE VirtualService per host on a gateway. Several are merged by
  Istio, and overlapping matches then apply in an order you cannot predict
  (check-route-conflicts).

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-gateway-config, check-gateway-routes, check-gateway-backends,
  test-gateway-route, uninstall-istio-routing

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
tk_arg release value 'istio-routing' 'k8sname' 0 'Helm release name'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg values multi '' 'file' 0 'Helm values file (repeatable)'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_routes_values <<'TK_BLOCK_EOF' || true
gateway: %{CFG.ISTIO_GATEWAY_NAMESPACE}/%{CFG.ISTIO_GATEWAY_NAME}
routes:
  - {name: java-home, host: %{CFG.HOME_HOST}, service: java-home, port: 8080}
  - {name: java-web-client, host: %{CFG.APPLICATION_HOST}, service: java-web-client, port: 8080}
  - {name: java-api-server, host: %{CFG.API_HOST}, service: java-api-server, port: 8080}
  - {name: java-admin, host: %{CFG.ADMIN_HOST}, service: java-admin, port: 8080}
  - name: keycloak
    host: %{CFG.KEYCLOAK_HOST}
    service: keycloak.%{CFG.KEYCLOAK_NAMESPACE}.svc.%{DOMAIN}
    port: 8080
    timeout: 30s
    blockPrefixes: ["/admin", "/metrics", "/health"]
TK_BLOCK_EOF
TPL_routes_values="${TPL_routes_values%$'\n'}"

main() {
  local _i _k _v
  tk_render_to "$(tk_value 'TMP')/routes.yaml" "${TPL_routes_values}"
  tk_helm_install "${OPT_RELEASE}" "$(tk_value 'ROOT')/helm/istio-routing" "$(tk_value 'NS')" '' "--values=$(tk_value 'TMP')/routes.yaml"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Next: check-gateway-routes, check-gateway-backends and test-gateway-route.'
  fi
}

tk_run main
