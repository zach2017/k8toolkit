#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-canary-route.sh - Create or update a canary release: a small share of requests goes to the new version of a Service.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./create-canary-route.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-canary-route'
TK_PURPOSE='Create or update a canary release: a small share of requests goes to the new version of a Service.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-canary-route  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update a canary release: a small share of requests goes to the
  new version of a Service.

SIMPLE EXPLANATION
  A canary release lets a few visitors try the new counter while everyone
  else uses the old one. If the new counter makes mistakes, only a few
  visitors noticed and you send everyone back.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-canary-route.sh --name VALUE --host VALUE --service VALUE --stable-version VALUE --canary-version VALUE [OPTIONS]
  Windows       create-canary-route.bat --name VALUE --host VALUE --service VALUE --stable-version VALUE --canary-version VALUE [OPTIONS]
  PowerShell    .\create-canary-route.ps1 --name VALUE --host VALUE --service VALUE --stable-version VALUE --canary-version VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the VirtualService
  --host VALUE          Host name the route answers for (repeatable)
  --service VALUE       Destination Service (a name in the namespace, or a
                        full name such as
                        keycloak.identity.svc.cluster.local)
  --stable-version VALUE
                        Value of the pod label 'version' of the current
                        version, for example v1
  --canary-version VALUE
                        Value of the pod label 'version' of the new version,
                        for example v2

OPTIONAL ARGUMENTS
  --gateway VALUE       Gateway to attach to, as NAMESPACE/NAME (default:
                        the shared gateway of the profile); 'mesh' for
                        traffic inside the mesh (repeatable)
  --port VALUE          Port of the destination Service [default: 8080]
  --canary-weight VALUE Percent of requests for the canary version (0-100)
                        [default: 10]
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
    ./create-canary-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2 --dry-run
    ./create-canary-route.sh --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2
  Windows
    create-canary-route.bat --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2 --dry-run
    create-canary-route.bat --namespace demo --name java-api-server --host api.demo.local --service java-api-server --stable-version v1 --canary-version v2

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: DestinationRule>
  kubectl apply -f <generated manifest: VirtualService>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Raise the weight in steps (10, 25, 50, 100) and watch the error rate
  between steps (check-istio-metrics, Grafana). --canary-weight 0 sends
  everything back to the stable version.
  Both versions must run as pods of the SAME Service, told apart by the
  label 'version' (helm/java-application sets it with podLabels.version).
  The script writes a DestinationRule with the two subsets and a
  VirtualService with the weights.
  A subset without ready pods answers HTTP 503: check with get-pods
  --selector version=VALUE before sending traffic to it.
  Keep ONE VirtualService per host on a gateway. Several are merged by
  Istio, and overlapping matches then apply in an order you cannot predict
  (check-route-conflicts).
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch destinationrule
  get, create, patch virtualservice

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
  create-traffic-split, get-virtual-services, get-destination-rules,
  check-gateway-backends, test-gateway-route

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
tk_arg name value '' 'k8sname' 1 'Name of the VirtualService'
tk_arg host multi '' 'host' 1 'Host name the route answers for (repeatable)'
tk_arg gateway multi '' 'str' 0 'Gateway to attach to, as NAMESPACE/NAME (default: the shared gateway of the profile); '\''mesh'\'' for traffic inside the mesh'
tk_arg service value '' 'host' 1 'Destination Service (a name in the namespace, or a full name such as keycloak.identity.svc.cluster.local)'
tk_arg port value '8080' 'port' 0 'Port of the destination Service'
tk_arg stable-version value '' 'str' 1 'Value of the pod label '\''version'\'' of the current version, for example v1'
tk_arg canary-version value '' 'str' 1 'Value of the pod label '\''version'\'' of the new version, for example v2'
tk_arg canary-weight value '10' 'int' 0 'Percent of requests for the canary version (0-100)'
tk_arg force flag '' '' 0 'Create the route even though the other routing API already serves this host'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_dr_two_subsets <<'TK_BLOCK_EOF' || true
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  host: %{service-a}
  subsets:
    - name: %{subset-a}
      labels:
        version: %{version-a|q}
    - name: %{subset-b}
      labels:
        version: %{version-b|q}
TK_BLOCK_EOF
TPL_dr_two_subsets="${TPL_dr_two_subsets%$'\n'}"

IFS= read -r -d '' TPL_vs_split <<'TK_BLOCK_EOF' || true
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  hosts:
    - %{item|q} #*host
  gateways:
    - %{item|q} #*gateway
  http:
    - name: split
      route:
        - destination:
            host: %{service-a}
            subset: %{subset-a} #?subset-a
            port:
              number: %{port|int}
          weight: %{weight-a|int}
        - destination:
            host: %{service-b}
            subset: %{subset-b} #?subset-b
            port:
              number: %{port|int}
          weight: %{weight-b|int}
TK_BLOCK_EOF
TPL_vs_split="${TPL_vs_split%$'\n'}"

main() {
  [ -z "${OPT_GATEWAY}" ] && OPT_GATEWAY="$(tk_value 'CFG.ISTIO_GATEWAY_NAMESPACE')/$(tk_value 'CFG.ISTIO_GATEWAY_NAME')"
  OPT_SERVICE_A="${OPT_SERVICE}"
  OPT_SERVICE_B="${OPT_SERVICE}"
  OPT_SUBSET_A=stable
  OPT_SUBSET_B=canary
  OPT_VERSION_A="${OPT_STABLE_VERSION}"
  OPT_VERSION_B="${OPT_CANARY_VERSION}"
  OPT_WEIGHT_A=0
  OPT_WEIGHT_B=0
  OPT_WEIGHT_B=$OPT_CANARY_WEIGHT
  [ "$OPT_WEIGHT_B" -ge 0 ] && [ "$OPT_WEIGHT_B" -le 100 ] || tk_die 2 "The weight must be between 0 and 100."; OPT_WEIGHT_A=$((100 - OPT_WEIGHT_B))
  tk_note "Route ${OPT_NAME}: stable (version ${OPT_VERSION_A}) ${OPT_WEIGHT_A}% / canary (version ${OPT_VERSION_B}) ${OPT_WEIGHT_B}%"
  tk_apply "${TPL_dr_two_subsets}"
  tk_apply "${TPL_vs_split}"
}

tk_run main
