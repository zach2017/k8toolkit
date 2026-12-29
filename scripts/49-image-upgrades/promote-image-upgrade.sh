#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# promote-image-upgrade.sh - Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : ./promote-image-upgrade.sh --help
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='promote-image-upgrade'
TK_PURPOSE='Make the new version the current one (step 4 of an upgrade) - all requests go to it, the main release is upgraded, the extra lane is removed and the image list is updated.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  promote-image-upgrade  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Make the new version the current one (step 4 of an upgrade) - all requests
  go to it, the main release is upgraded, the extra lane is removed and the
  image list is updated.

SIMPLE EXPLANATION
  The new checkout lane has proven itself. Now the old lane gets the new
  till software too, the customers go back to the main lane, and the
  temporary lane is closed. Last, the stock book is corrected: new version
  in, old version noted as the one before.

WHEN TO USE
  - shift-image-traffic reached its last step and the new version is
    healthy.
  - After upgrade-image --hold, when you are sure about the new version.

USAGE
  Linux/macOS   ./promote-image-upgrade.sh --name VALUE [OPTIONS]
  Windows       promote-image-upgrade.bat --name VALUE [OPTIONS]
  PowerShell    .\promote-image-upgrade.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --max-error-rate VALUE
                        Highest share of failed requests (HTTP 5xx, in
                        percent, measured by Prometheus) that still counts
                        as healthy; off skips this check [default: 5]
  --drain-seconds VALUE Seconds to wait before the lane without requests is
                        removed, so that requests on their way can finish
                        [default: 20]
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --image-list VALUE    Image list to use (default: IMAGE_LIST_FILE of the
                        profile, else config/images.yaml)
  --dry-run             Preview the change without applying it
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
    ./promote-image-upgrade.sh --name java-api-server --dry-run
    ./promote-image-upgrade.sh --name java-api-server
    ./promote-image-upgrade.sh --name java-api-server --drain-seconds 60 --timeout 10m
  Windows
    promote-image-upgrade.bat --name java-api-server --dry-run
    promote-image-upgrade.bat --name java-api-server
    promote-image-upgrade.bat --name java-api-server --drain-seconds 60 --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  helm status <name>-candidate --namespace=<ns>
  kubectl get deployment <name>-candidate -o go-template=<wanted and Ready pods, image>
  kubectl get deployment <name> -o go-template=<wanted and Ready pods, image>
  kubectl get pods --selector=app.kubernetes.io/instance=<name>-candidate -o go-template=<restarts>
  Prometheus query (PROMETHEUS_URL, or the service proxy of the monitoring namespace): share of HTTP
  5xx answers of <name>-candidate in the last minute (istio_requests_total); skipped with
  --max-error-rate off
  kubectl get virtualservices.networking.istio.io --all-namespaces -o go-template=<routes to the
  service>
  kubectl get service <name>-candidate -o name
  kubectl get service <name> -o go-template=<ports>   (only when the route for callers inside the
  mesh is written)
  kubectl patch virtualservices.networking.istio.io <route> --namespace=<its namespace> --type=json
  --patch-file=<destinations and weights>   (adds --dry-run=server with --dry-run)
  kubectl apply -f <generated manifest: VirtualService <name>-lanes>   (only when no route inside
  the mesh exists yet)
  helm upgrade --install <name> helm/java-application --namespace=<ns> --reuse-values
  --set-string=image.repository=<image> --set-string=image.tag=<tag> --set-string=image.digest=
  --wait --timeout=<timeout>s --rollback-on-failure   (Helm 3: --atomic; adds --dry-run=server with
  --dry-run)
  kubectl delete virtualservices.networking.istio.io
  --selector=tk.toolkit/image-upgrade=route,app.kubernetes.io/name=<name> --ignore-not-found   (at
  0%: the route written for the upgrade)
  helm uninstall <name>-candidate --namespace=<ns> --wait --timeout=<timeout>s
  ... and 1 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. The main release is upgraded while all requests
  go to the new-version lane; they come back only when it is Ready.
  Administrator permissions: not required.
  Order: (1) all requests to the new lane, (2) main release upgraded with a
  rolling update - Helm undoes it by itself when the new pods do not become
  Ready, (3) requests back to the main release, (4) wait --drain-seconds,
  remove the extra lane, (5) image list: previous = old version, current =
  new version.
  If step 2 fails, all requests stay on the new-version lane and the main
  release is back on the old version. Nothing is lost: run the script again,
  or go back with rollback-image-upgrade.
  Before step 3 the script looks at the pods of the main release. With no
  Ready pod (an autoscaler or somebody scaled it to zero) it stops with exit
  code 15 and all requests stay on the new-version lane, which still runs.
  Start the main release, then run the script again.
  Until this script has run, the old version is still running: going back
  takes seconds. Afterwards going back means rolling the previous version
  out again (rollback-image-upgrade does that).
  The image list is a file on this computer. Commit it to version control
  after an upgrade.
  --dry-run checks every change with the API server and with Helm; nothing
  is changed and the image list is not written.
  Tested with the Kubernetes API of a simulated cluster (the route objects
  really change). The effect on live traffic was not tested with a real
  Istio mesh - see TEST-RESULTS.md.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Like set-image-traffic; upgrade the Helm release of the service; uninstall
  the Helm release NAME-candidate.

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
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  upgrade-image, shift-image-traffic, rollback-image-upgrade,
  get-image-upgrade-status, compare-images, list-images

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
tk_arg max-error-rate value '5' 'str' 0 'Highest share of failed requests (HTTP 5xx, in percent, measured by Prometheus) that still counts as healthy; off skips this check'
tk_arg drain-seconds value '20' 'int' 0 'Seconds to wait before the lane without requests is removed, so that requests on their way can finish'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
tk_arg image-list value '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local _i _k _v
  tk_images_use "${OPT_NAME}"
  if ! tk_ok fn tk_lane_exists "${OPT_NAME}"; then
    tk_fail 6 "No upgrade of ${OPT_NAME} is in progress in namespace $(tk_value 'NS'): there is no new-version lane. Start one with start-image-upgrade, or run the whole process with upgrade-image."
  fi
  OPT_TAG="$(tk_get fn tk_lane_tag "${OPT_NAME}" candidate)" || exit $?
  if [ -z "${OPT_TAG}" ]; then
    tk_fail 15 "The new-version lane of ${OPT_NAME} has no Deployment (its installation did not finish). Remove it with rollback-image-upgrade and start again."
  fi
  OPT_OLD="$(tk_get fn tk_lane_tag "${OPT_NAME}" current)" || exit $?
  OPT_PROBLEMS="$(tk_get_try grep '^PROBLEM' fn tk_lane_gate "${OPT_NAME}")"
  if [ -n "${OPT_PROBLEMS}" ]; then
    tk_note "${OPT_PROBLEMS}"
    tk_fail 15 "The new version of ${OPT_NAME} is not healthy (see the lines above), so it was not made the current one. Fix it, or go back with rollback-image-upgrade."
  fi
  tk_note "Promote ${OPT_NAME}: version ${OPT_OLD} -> ${OPT_TAG}"
  tk_note '1/4 All requests go to the new version.'
  tk_lane_weights "${OPT_NAME}" 100
  tk_note "2/4 The main release ${OPT_NAME} is upgraded to ${OPT_TAG} (rolling update; it gets no requests meanwhile)."
  tk_lane_promote "${OPT_NAME}" "${OPT_TAG}"
  tk_note "3/4 The requests go back to the main release, which runs ${OPT_TAG} now."
  tk_lane_weights "${OPT_NAME}" 0
  tk_note '4/4 The extra lane is removed.'
  tk_lane_remove "${OPT_NAME}" "${OPT_DRAIN_SECONDS}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    if [ -n "${OPT_OLD}" ] && [ "${OPT_OLD}" != "${OPT_TAG}" ]; then
      tk_images_set "${OPT_NAME}" previous "${OPT_OLD}"
    fi
    tk_images_set "${OPT_NAME}" current "${OPT_TAG}"
    tk_note "Done: ${OPT_NAME} runs version ${OPT_TAG}. To return to ${OPT_OLD}: rollback-image-upgrade --name ${OPT_NAME}"
  fi
}

tk_run main
