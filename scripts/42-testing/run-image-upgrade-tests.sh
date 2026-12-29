#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-image-upgrade-tests.sh - Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version.
#
# Category  : 42-testing (Testing and Script Catalog)
# Operation : CHANGE (modifies resources)
# Help      : ./run-image-upgrade-tests.sh --help
#
# Generated from registry/42-testing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-image-upgrade-tests'
TK_PURPOSE='Test the image upgrade from end to end on a TEST cluster - upgrade a service with two lanes, go back in the middle, upgrade completely and return to the first version.'
TK_DEPS='kubectl helm'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-image-upgrade-tests  (version 1.0.0, category 42-testing)

PURPOSE
  Test the image upgrade from end to end on a TEST cluster - upgrade a
  service with two lanes, go back in the middle, upgrade completely and
  return to the first version.

SIMPLE EXPLANATION
  A fire drill for upgrades: the store opens the extra checkout lane, moves
  the customers over, sends them back, does it once more for real and then
  returns to the old tills - on a quiet day, to be sure that everybody knows
  the way before it matters.

WHEN TO USE
  - Before you rely on upgrade-image in a cluster: prove on a test cluster
    that upgrade and rollback work with YOUR mesh, gateway and policies.
  - After a change to Istio, to the routes or to the chart.

USAGE
  Linux/macOS   ./run-image-upgrade-tests.sh --tag VALUE [OPTIONS]
  Windows       run-image-upgrade-tests.bat --tag VALUE [OPTIONS]
  PowerShell    .\run-image-upgrade-tests.ps1 --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --tag VALUE           A second image version that the cluster can pull
                        (for example the same build under another tag)

OPTIONAL ARGUMENTS
  --name VALUE          Service to upgrade and roll back: an entry of the
                        image list, installed with the chart
                        helm/java-application [default: java-api-server]
  --pause VALUE         Seconds to watch the new version after every step
                        [default: 5]
  --from-pod VALUE      Test pod that sends the test requests (inside a
                        mesh: tk-mesh-test) [default: profile TEST_POD_NAME]
  --skip-http-tests     Send no test requests from a test pod; only look at
                        the pods
  --image-list VALUE    Image list to start from (default: IMAGE_LIST_FILE
                        of the profile, else config/images.yaml)
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --fail-on-warning     Return exit code 20 when warnings are found
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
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
    ./run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --dry-run
    ./run-image-upgrade-tests.sh --namespace demo --tag 1.0.1 --yes
    ./run-image-upgrade-tests.sh --namespace demo --name java-web-client --tag 1.0.1 --from-pod tk-mesh-test --yes
  Windows
    run-image-upgrade-tests.bat --namespace demo --tag 1.0.1 --dry-run
    run-image-upgrade-tests.bat --namespace demo --tag 1.0.1 --yes
    run-image-upgrade-tests.bat --namespace demo --name java-web-client --tag 1.0.1 --from-pod tk-mesh-test --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  test: list-images --kind application --image-list <work>
  test: check-image-upgrade-prerequisites --name <name> --namespace <ns> --from-pod <from-pod>
  --image-list <work> [--skip-http-tests]
  test: upgrade-image --name <name> --tag <tag> --hold --pause <pause> --drain-seconds 5 --from-pod
  <from-pod> --namespace <ns> --image-list <work> [--skip-http-tests]
  test: test-image-candidate --name <name> --namespace <ns> --from-pod <from-pod> --image-list
  <work> [--skip-http-tests]
  test: get-image-upgrade-status --name <name> --namespace <ns> --image-list <work>
  test: rollback-image-upgrade --name <name> --drain-seconds 5 --namespace <ns> --image-list <work>
  test: upgrade-image --name <name> --tag <tag> --pause <pause> --drain-seconds 5 --from-pod
  <from-pod> --namespace <ns> --image-list <work> [--skip-http-tests]
  test: compare-images --namespace <ns> --image-list <work>
  test: rollback-image-upgrade --name <name> --yes --pause <pause> --drain-seconds 5 --from-pod
  <from-pod> --namespace <ns> --image-list <work> [--skip-http-tests]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None expected: that is what the suite proves. Still,
  never run it against production.
  Administrator permissions: not required.
  Use a test cluster (Kind, Docker Desktop, a dedicated cluster). The script
  prints the target context first.
  This suite CHANGES the cluster: it upgrades the service to --tag and back.
  At the end the service runs the version it started with. It asks before it
  starts (--yes answers).
  The image for --tag must be reachable for the cluster. For a drill, give
  the running build a second tag with tag-docker-image, then
  load-java-image-kind or push-java-docker-image.
  The suite works on a copy of the image list
  (output/test-results/image-upgrade-images.yaml). The list you keep is not
  changed.
  To see the requests move, watch a second terminal while it runs:
  get-image-upgrade-status, or the Kiali graph. With real traffic and
  Prometheus the share of failed requests is checked too.
  Results are written to output/test-results/SUITE.tsv; the complete output
  of every test is in output/test-results/SUITE/. generate-test-report
  prints them.
  Exit code 0: everything passed. 15: at least one test failed. 19: nothing
  failed, but some tests could not be carried out here (NOT RUN).

REQUIRED DEPENDENCIES
  kubectl, helm

REQUIRED PERMISSIONS
  Everything upgrade-image and rollback-image-upgrade need.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl, helm not found on PATH.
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
  upgrade-image, rollback-image-upgrade, get-image-upgrade-status,
  check-image-upgrade-prerequisites, run-integration-tests, run-all-tests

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
  docs/37-Testing-Guide.md
  https://www.shellcheck.net/wiki/Home
  https://bats-core.readthedocs.io/en/stable/
  https://pester.dev/docs/quick-start
  https://helm.sh/docs/helm/helm_lint/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'java-api-server' 'k8sname' 0 'Service to upgrade and roll back: an entry of the image list, installed with the chart helm/java-application'
tk_arg tag value '' 'name' 1 'A second image version that the cluster can pull (for example the same build under another tag)'
tk_arg pause value '5' 'int' 0 'Seconds to watch the new version after every step'
tk_arg from-pod value '@CFG:TEST_POD_NAME' 'k8sname' 0 'Test pod that sends the test requests (inside a mesh: tk-mesh-test)'
tk_arg skip-http-tests flag '' '' 0 'Send no test requests from a test pod; only look at the pods'
tk_arg image-list value '' 'file' 0 'Image list to start from (default: IMAGE_LIST_FILE of the profile, else config/images.yaml)'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  local a _i _k _v
  tk_note "Target context: $(tk_value 'CTX')   Namespace: $(tk_value 'NS')"
  if [ -n "${OPT_DRY_RUN}" ]; then
    tk_note "PREVIEW ONLY: this suite would upgrade ${OPT_NAME} to version ${OPT_TAG}, go back, upgrade again and return to the first version. A dry run starts none of it."
  else
    tk_confirm "This suite changes the cluster of context $(tk_value 'CTX'): it upgrades ${OPT_NAME} in namespace $(tk_value 'NS') to version ${OPT_TAG} and back, twice. Use a test cluster."
    OPT_WORK="$(tk_get fn tk_images_copy "$(tk_value 'ROOT')/output/test-results/image-upgrade-images.yaml")" || exit $?
    tk_suite_begin image-upgrade 'Image upgrade tests (the cluster is changed and put back)'
    tk_suite_test 'The image list can be read' list-images --kind application --image-list "${OPT_WORK}"
    a=("${OPT_NAME} can be upgraded" check-image-upgrade-prerequisites --name "${OPT_NAME}" --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    a=("Upgrade to ${OPT_TAG} and hold: all requests on the new lane, old version still running" upgrade-image --name "${OPT_NAME}" --tag "${OPT_TAG}" --hold --pause "${OPT_PAUSE}" --drain-seconds 5 --from-pod "${OPT_FROM_POD}" --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    a=('While it is held, the new lane is running and passes its tests' test-image-candidate --name "${OPT_NAME}" --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    tk_suite_test 'The status can be read during the upgrade' get-image-upgrade-status --name "${OPT_NAME}" --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}"
    tk_suite_test 'Go back while the old version still runs' rollback-image-upgrade --name "${OPT_NAME}" --drain-seconds 5 --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}"
    a=("Upgrade to ${OPT_TAG} completely" upgrade-image --name "${OPT_NAME}" --tag "${OPT_TAG}" --pause "${OPT_PAUSE}" --drain-seconds 5 --from-pod "${OPT_FROM_POD}" --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    tk_suite_test 'List and cluster agree after the upgrade' compare-images --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}"
    a=('Return to the first version after the upgrade was finished' rollback-image-upgrade --name "${OPT_NAME}" --yes --pause "${OPT_PAUSE}" --drain-seconds 5 --from-pod "${OPT_FROM_POD}" --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    tk_suite_test 'The service runs its first version again' compare-images --namespace "$(tk_value 'NS')" --image-list "${OPT_WORK}"
    a=('No lane and no route to a lane is left behind' check-image-upgrade-prerequisites --name "${OPT_NAME}" --namespace "$(tk_value 'NS')" --from-pod "${OPT_FROM_POD}" --image-list "${OPT_WORK}")
    [ -n "${OPT_SKIP_HTTP_TESTS}" ] && a+=(--skip-http-tests)
    tk_suite_test "${a[@]}"
    tk_suite_end
  fi
}

tk_run main
