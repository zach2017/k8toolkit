#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-gateway-api-route.sh - Optional Kubernetes Gateway API: create or update an HTTPRoute that sends a host (and path) to a Service.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./create-gateway-api-route.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-gateway-api-route'
TK_PURPOSE='Optional Kubernetes Gateway API: create or update an HTTPRoute that sends a host (and path) to a Service.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-gateway-api-route  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Optional Kubernetes Gateway API: create or update an HTTPRoute that sends
  a host (and path) to a Service.

SIMPLE EXPLANATION
  The Gateway API is the newer, vendor-neutral way to describe the same
  thing as an Istio VirtualService. Istio understands both; pick one per
  host.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-gateway-api-route.sh --name VALUE --host VALUE --service VALUE [OPTIONS]
  Windows       create-gateway-api-route.bat --name VALUE --host VALUE --service VALUE [OPTIONS]
  PowerShell    .\create-gateway-api-route.ps1 --name VALUE --host VALUE --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the object
  --host VALUE          Host name the route answers for (repeatable)
  --service VALUE       Destination Service (a name in the namespace, or a
                        full name such as
                        keycloak.identity.svc.cluster.local)

OPTIONAL ARGUMENTS
  --port VALUE          Port of the destination Service [default: 8080]
  --path-prefix VALUE   Path prefix to match [default: /]
  --gateway-name VALUE  Gateway API Gateway to attach to [default: profile
                        ISTIO_GATEWAY_NAME]
  --gateway-namespace VALUE
                        Namespace of that Gateway [default: profile
                        ISTIO_GATEWAY_NAMESPACE]
  --force               Create the route even though the other routing API
                        already serves this host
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
    ./create-gateway-api-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run
    ./create-gateway-api-route.sh --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api
  Windows
    create-gateway-api-route.bat --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --dry-run
    create-gateway-api-route.bat --namespace demo --name shop --host shop.demo.local --service shop --port 8080 --path-prefix /api

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition httproutes.gateway.networking.k8s.io -o name
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<fields>
  kubectl apply -f <generated manifest: HTTPRoute>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs a Gateway API Gateway (install-gateway-config --api gateway-api)
  that allows routes from this namespace.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition
  get, create, patch httproute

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
  get-http-routes, get-gateways, install-gateway-config,
  check-route-conflicts, create-virtual-service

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
tk_arg service value '' 'host' 1 'Destination Service (a name in the namespace, or a full name such as keycloak.identity.svc.cluster.local)'
tk_arg port value '8080' 'port' 0 'Port of the destination Service'
tk_arg path-prefix value '/' 'path-abs' 0 'Path prefix to match'
tk_arg gateway-name value '@CFG:ISTIO_GATEWAY_NAME' 'k8sname' 0 'Gateway API Gateway to attach to'
tk_arg gateway-namespace value '@CFG:ISTIO_GATEWAY_NAMESPACE' 'label' 0 'Namespace of that Gateway'
tk_arg force flag '' '' 0 'Create the route even though the other routing API already serves this host'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_httproute <<'TK_BLOCK_EOF' || true
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  parentRefs:
    - name: %{gateway-name}
      namespace: %{gateway-namespace}
  hostnames:
    - %{item|q} #*host
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: %{path-prefix|q}
      backendRefs:
        - name: %{service}
          port: %{port|int}
TK_BLOCK_EOF
TPL_httproute="${TPL_httproute%$'\n'}"

main() {
  local _i _k _v
  if ! tk_ok k get customresourcedefinition httproutes.gateway.networking.k8s.io -o name; then
    tk_fail 6 'The Kubernetes Gateway API CRDs are not installed (install-gateway-api-crds).'
  fi
  if [ -z "${OPT_FORCE}" ]; then
    while IFS= read -r _i; do
      [ -z "$_i" ] && continue
      _k="${_i%%=*}"; _v="${_i#*=}"
      OPT_HIT="$(tk_get_try grep "^${_i}=" ctpl '{{range .items}}{{$n := .metadata.name}}{{$ns := .metadata.namespace}}{{range .spec.hosts}}{{.}}={{$ns}}/{{$n}}{{"\n"}}{{end}}{{end}}' virtualservices.networking.istio.io --all-namespaces)"
      if [ -n "${OPT_HIT}" ]; then
        tk_fail 17 "Host ${_i} is already served by an Istio VirtualService (${OPT_HIT}). Use one routing API per host, or pass --force."
      fi
    done < <(tk_items "${OPT_HOST}")
  fi
  tk_apply "${TPL_httproute}"
}

tk_run main
