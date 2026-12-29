#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# check-image-upgrade-prerequisites.sh - Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : read-only
# Help      : ./check-image-upgrade-prerequisites.sh --help
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='check-image-upgrade-prerequisites'
TK_PURPOSE='Check that a service can be upgraded with two lanes - list entry, running Helm release, Istio, routes, test pod and room for high availability.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  check-image-upgrade-prerequisites  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Check that a service can be upgraded with two lanes - list entry, running
  Helm release, Istio, routes, test pod and room for high availability.

SIMPLE EXPLANATION
  Before a second checkout lane is opened, the manager checks a few things:
  is the lane on the plan, is there staff for it, do the signs at the
  entrance work, and is somebody free to try the new till first?

WHEN TO USE
  - Before the first upgrade of a service, to find what is missing.
  - upgrade-image runs it by itself as its first step.

USAGE
  Linux/macOS   ./check-image-upgrade-prerequisites.sh --name VALUE [OPTIONS]
  Windows       check-image-upgrade-prerequisites.bat --name VALUE [OPTIONS]
  PowerShell    .\check-image-upgrade-prerequisites.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --from-pod VALUE      Test pod that sends the test requests
                        (deploy-curl-test-pod; inside a mesh:
                        deploy-mesh-test-pod and --from-pod tk-mesh-test)
                        [default: profile TEST_POD_NAME]
  --skip-http-tests     Send no test requests from a test pod; only look at
                        the pods (use it when no test pod can reach the
                        service)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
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
    ./check-image-upgrade-prerequisites.sh --name java-api-server
    ./check-image-upgrade-prerequisites.sh --name java-api-server --from-pod tk-mesh-test
    ./check-image-upgrade-prerequisites.sh --name java-web-client --namespace demo --output json
  Windows
    check-image-upgrade-prerequisites.bat --name java-api-server
    check-image-upgrade-prerequisites.bat --name java-api-server --from-pod tk-mesh-test
    check-image-upgrade-prerequisites.bat --name java-web-client --namespace demo --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl get deployment <name> -o go-template=<fields>
  helm status <name> --namespace=<ns>
  kubectl get crd virtualservices.networking.istio.io -o name
  kubectl get pods --selector=app.kubernetes.io/instance=<name> -o go-template=<fields>
  kubectl get service <name> -o go-template=<fields>
  kubectl get pod <from-pod> -o go-template=<fields>

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Two lanes: the MAIN LANE is the Deployment and Service NAME with the
  version in use; the NEW LANE is NAME-candidate (its own Helm release) with
  the version on trial. The pods of the new lane are not behind the Service
  NAME, so a route nobody changed never reaches them.
  Istio moves requests that pass one of its proxies: the ingress gateway, or
  the sidecar of the calling pod. A caller without a sidecar goes straight
  to the Service and always reaches the current version.
  A warning does not stop an upgrade; a failed check does (upgrade-image
  stops before it changes anything).
  The new version needs room: during an upgrade the service runs with twice
  its pods.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Read deployments, pods, services, horizontal pod autoscalers and custom
  resource definitions; read VirtualServices in all namespaces; read Helm
  releases (Secrets) in the namespace.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - Helm failure (exit 13): the chart or release operation failed.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.

RELATED SCRIPTS
  upgrade-image, start-image-upgrade, deploy-mesh-test-pod,
  get-virtual-services, check-sidecar-injection, pause-scaled-object,
  resume-scaled-object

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
  docs/46-Image-List-and-Upgrades.md
  https://istio.io/latest/docs/concepts/traffic-management/
  https://istio.io/latest/docs/reference/config/networking/virtual-service/
  https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value '' 'k8sname' 1 'Service to work on: the name of its entry in the image list (also the name of its Helm release, Deployment and Service)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the test requests (deploy-curl-test-pod; inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test)'
tk_arg skip-http-tests flag '' '' 0 'Send no test requests from a test pod; only look at the pods (use it when no test pod can reach the service)'
tk_arg image-list value '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_ready_of <<'TK_BLOCK_EOF' || true
{{or .status.readyReplicas 0}}/{{or .spec.replicas 0}}
TK_BLOCK_EOF
TPL_ready_of="${TPL_ready_of%$'\n'}"

main() {
  local _i _k _v
  tk_images_use "${OPT_NAME}"
  OPT_STRATEGY="$(tk_get fn tk_images_get "${OPT_NAME}" strategy)" || exit $?
  OPT_LISTED="$(tk_get fn tk_images_get "${OPT_NAME}" current)" || exit $?
  OPT_IMAGE="$(tk_get fn tk_images_get "${OPT_NAME}" image)" || exit $?
  tk_report "Can ${OPT_NAME} be upgraded?"
  tk_field Service "${OPT_NAME} in namespace $(tk_value 'NS')"
  tk_field 'Image list' "${OPT_IMAGE}, version ${OPT_LISTED}, strategy ${OPT_STRATEGY}"
  tk_check "The service is deployed (Deployment ${OPT_NAME})" ok '' 6 "There is no Deployment ${OPT_NAME} in this namespace. Deploy the service first; an upgrade needs a running version." 'list-helm-releases get-deployment-status' kn get deployment "${OPT_NAME}" -o name
  tk_check 'It was installed with the chart helm/java-application' match '^java-application-' 16 'The upgrade copies a Helm release of that chart. A workload installed in another way needs its own upgrade.' list-helm-releases tpl '{{if .metadata.labels}}{{index .metadata.labels "helm.sh/chart"}}{{end}}' deployment "${OPT_NAME}"
  tk_check "The Helm release ${OPT_NAME} exists" ok '' 6 "The upgrade reads the settings of the Helm release ${OPT_NAME}." 'list-helm-releases get-helm-release-status' h status "${OPT_NAME}" "--namespace=$(tk_value 'NS')"
  tk_check "No other upgrade of ${OPT_NAME} is in progress" fail '' 17 'A new-version lane exists already. Finish it with promote-image-upgrade or undo it with rollback-image-upgrade.' 'get-image-upgrade-status rollback-image-upgrade' fn tk_lane_exists "${OPT_NAME}"
  tk_wcheck 'High availability: two or more pods of the current version are Ready' match '^([2-9]|[1-9][0-9]+)/' 20 'With one pod there is no spare when a pod crashes or a node is emptied. Run the service with two or more pods.' 'upgrade-java-application get-deployment-status' tpl "${TPL_ready_of}" deployment "${OPT_NAME}"
  if [ "${OPT_STRATEGY}" = rolling ]; then
    tk_field 'How it is upgraded' 'rolling update: the pods are replaced one by one, Helm undoes the change when the new pods do not become Ready'
  else
    tk_field 'How it is upgraded' 'two lanes: new version next to the old one, requests moved by Istio'
    tk_check 'Istio is installed (the cluster knows VirtualServices)' ok '' 16 'Requests are moved between the versions with Istio VirtualServices. Install Istio, or write strategy: rolling into the entry of this service in the image list.' 'detect-istio-installation install-istiod' k get crd virtualservices.networking.istio.io -o name
    tk_wcheck "The pods of ${OPT_NAME} have an Istio sidecar" match istio-proxy 20 'The pods have no istio-proxy container. Callers inside the cluster that have no sidecar go straight to the Service and keep reaching the current version; only routes at the gateway are moved. (In ambient mode a waypoint proxy does this work.)' 'check-sidecar-injection enable-sidecar-injection' tpl '{{range .items}}{{range .spec.initContainers}}{{.name}} {{end}}{{range .spec.containers}}{{.name}} {{end}}{{end}}' pods "--selector=app.kubernetes.io/instance=${OPT_NAME}"
    tk_wcheck "No autoscaler changes the size of ${OPT_NAME} during the upgrade" empty '' 20 'An autoscaler sets the number of pods of the main lane by its load. While the new lane takes the requests the main lane has none, so the autoscaler makes it smaller (KEDA with a minimum of 0: down to no pod). When the requests come back - at the end of the upgrade, or when you go back - the main lane has to grow again first. The new lane is not autoscaled: it keeps the number of pods it starts with (--replicas). For the time of the upgrade hold the size: pause-scaled-object and afterwards resume-scaled-object, or raise the minimum of a plain autoscaler with update-hpa.' 'pause-scaled-object resume-scaled-object get-hpa update-hpa' fn tk_lane_autoscalers "${OPT_NAME}"
    tk_check "No route still names a new lane of ${OPT_NAME}" match '^0?$' 17 "Routes still send requests to ${OPT_NAME}-candidate although no upgrade is in progress (an upgrade was interrupted, or the lane was removed by hand). Put the routes back with rollback-image-upgrade." 'rollback-image-upgrade get-image-upgrade-status' fn tk_lane_weight "${OPT_NAME}"
    tk_wcheck "Every route to ${OPT_NAME} is a plain route the toolkit can change" empty '' 20 'These routes have several destinations, subsets or settings per destination. They are left alone during an upgrade; set their weights by hand.' 'get-virtual-services describe-virtual-service create-traffic-split' grep 'not a plain route' fn tk_lane_routes "${OPT_NAME}"
    tk_wcheck "Every port of the Service ${OPT_NAME} says its protocol" empty '' 20 'Istio reads the protocol of a port from its name (http-..., grpc-..., tcp-...) or from appProtocol. For the ports shown it has to guess, and the route the toolkit writes for callers inside the mesh does not cover them. Give the ports of the Service a name that starts with the protocol.' 'get-service-ports describe-service' grepv '^[0-9]+ (http|http2|https|grpc|grpc-web|tcp|tls|mongo|mysql|redis|udp)(-.*)?$' tpl '{{range .spec.ports}}{{if not .appProtocol}}{{.port}} {{.name}}{{"\n"}}{{end}}{{end}}' service "${OPT_NAME}"
    tk_evidence "Routes to ${OPT_NAME} now (VirtualService, route, applies to, main lane %, new lane %, changed by)" fn tk_lane_routes "${OPT_NAME}"
    if [ -n "${OPT_SKIP_HTTP_TESTS}" ]; then
      tk_skip 'The test pod is Ready' '--skip-http-tests was given'
    else
      tk_check "The test pod ${OPT_FROM_POD} is Ready" eq True 6 'The tests send their requests from a test pod inside the cluster. Create it with deploy-curl-test-pod (inside a mesh: deploy-mesh-test-pod and --from-pod tk-mesh-test), or pass --skip-http-tests.' 'deploy-curl-test-pod deploy-mesh-test-pod' tpl '{{range .status.conditions}}{{if eq .type "Ready"}}{{.status}}{{end}}{{end}}' pod "${OPT_FROM_POD}"
    fi
  fi
  tk_endreport
}

tk_run main
