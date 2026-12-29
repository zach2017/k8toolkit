#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# start-image-upgrade.sh - Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet.
#
# Category  : 49-image-upgrades (Image List and Upgrades)
# Operation : CHANGE (modifies resources)
# Help      : ./start-image-upgrade.sh --help
#
# Generated from registry/49-image-upgrades.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='start-image-upgrade'
TK_PURPOSE='Start the new version of a service next to the running one (step 1 of an upgrade) - it gets no requests yet.'
TK_DEPS='helm kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  start-image-upgrade  (version 1.0.0, category 49-image-upgrades)

PURPOSE
  Start the new version of a service next to the running one (step 1 of an
  upgrade) - it gets no requests yet.

SIMPLE EXPLANATION
  The store opens a second checkout lane with the new till software, right
  next to the old lane. No customer is sent there yet: the lane is only
  switched on and staffed.

WHEN TO USE
  - You want to drive an upgrade by hand, step by step.
  - You want to look at a new version inside the cluster before anybody uses
    it.

USAGE
  Linux/macOS   ./start-image-upgrade.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       start-image-upgrade.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\start-image-upgrade.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Service to work on: the name of its entry in the
                        image list (also the name of its Helm release,
                        Deployment and Service)
  --tag VALUE           New version (image tag) to try

OPTIONAL ARGUMENTS
  --replicas VALUE      Pods for the new version (default: as many as the
                        current version wants, at least 2)
  --namespace VALUE     Namespace of the service (default: the namespace of
                        its entry in the image list)
  --no-wait             Return right away instead of waiting for readiness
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
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1 --dry-run
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1
    ./start-image-upgrade.sh --name java-api-server --tag 1.0.1 --replicas 3 --timeout 10m
  Windows
    start-image-upgrade.bat --name java-api-server --tag 1.0.1 --dry-run
    start-image-upgrade.bat --name java-api-server --tag 1.0.1
    start-image-upgrade.bat --name java-api-server --tag 1.0.1 --replicas 3 --timeout 10m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  The image list (config/images.yaml or --image-list) is read; no tool is started for that.
  helm status <name>-candidate --namespace=<ns>
  kubectl get deployment <name> -o go-template=<chart, labels, service account, wanted pods>
  helm get values <name> --namespace=<ns> -o yaml
  helm upgrade --install <name>-candidate helm/java-application --namespace=<ns> --values=<values of
  the release <name>> --values=<settings of the new lane> --wait --timeout=<timeout>s   (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None. The current version is not touched.
  Administrator permissions: not required.
  Two lanes: the MAIN LANE is the Deployment and Service NAME with the
  version in use; the NEW LANE is NAME-candidate (its own Helm release) with
  the version on trial. The pods of the new lane are not behind the Service
  NAME, so a route nobody changed never reaches them.
  The new lane is a second Helm release NAME-candidate of the same chart. It
  gets every setting of the current release, the image from the image list
  with the new tag, the same service account (so the mesh sees the same
  identity) and at least two pods spread over the nodes.
  The image must be reachable for the cluster: on Kind run
  load-java-image-kind first; with a registry run push-java-docker-image.
  Helm waits until the new pods are Ready (--timeout). When they do not
  become Ready the script ends with an error and the current version keeps
  serving; look with get-image-upgrade-status and remove the lane with
  rollback-image-upgrade.
  Running it again with the same tag is safe. A different tag is refused
  while an upgrade is in progress.
  This step changes the image version only. To change settings as well, use
  the deploy script of the service.
  --dry-run lets Helm render the new lane and the API server check it;
  nothing is created.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  Install a Helm release in the namespace (create deployments, services and
  what else the chart holds); read the current release.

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
  test-image-candidate, shift-image-traffic, promote-image-upgrade,
  rollback-image-upgrade, upgrade-image, get-image-upgrade-status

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
tk_arg tag value '' 'name' 1 'New version (image tag) to try'
tk_arg replicas value '' 'posint' 0 'Pods for the new version (default: as many as the current version wants, at least 2)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace of the service (default: the namespace of its entry in the image list)'
tk_arg no-wait flag '' '' 0 'Return right away instead of waiting for readiness'
tk_arg image-list value '' 'file' 0 'Image list to use (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local _i _k _v
  if [ "${OPT_TAG}" = latest ]; then
    tk_fail 2 'The tag '\''latest'\'' is not a version. Give a fixed tag such as 1.0.1, so that you always know which build is running.'
  fi
  tk_images_use "${OPT_NAME}"
  OPT_STRATEGY="$(tk_get fn tk_images_get "${OPT_NAME}" strategy)" || exit $?
  if [ "${OPT_STRATEGY}" = rolling ]; then
    tk_fail 16 "${OPT_NAME} has strategy: rolling in the image list: its pods are replaced one by one, without a second lane. Run upgrade-image --name ${OPT_NAME} --tag ${OPT_TAG}."
  fi
  OPT_RUNNING="$(tk_get_try fn tk_lane_tag "${OPT_NAME}" candidate)"
  if [ -n "${OPT_RUNNING}" ] && [ "${OPT_RUNNING}" != "${OPT_TAG}" ]; then
    tk_fail 17 "An upgrade of ${OPT_NAME} to version ${OPT_RUNNING} is in progress already. Finish it with promote-image-upgrade or undo it with rollback-image-upgrade before you start another one."
  fi
  tk_lane_start "${OPT_NAME}" "${OPT_TAG}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Next: test-image-candidate --name ${OPT_NAME}  then  shift-image-traffic --name ${OPT_NAME}. Undo at any time: rollback-image-upgrade --name ${OPT_NAME}"
  fi
}

tk_run main
