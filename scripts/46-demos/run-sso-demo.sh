#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-sso-demo.sh - Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : ./run-sso-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-sso-demo'
TK_PURPOSE='Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-sso-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Build and deploy the Java applications with single sign-on and test the
  sign-in (needs Keycloak; run-keycloak-demo provides it).

SIMPLE EXPLANATION
  Now the school opens: every classroom (application) accepts the hall
  passes of the front office. One pass is enough for all rooms - that is
  single sign-on.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-sso-demo.sh [OPTIONS]
  Windows       run-sso-demo.bat [OPTIONS]
  PowerShell    .\run-sso-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag of the Java applications [default: 1.0.0]
  --build-mode VALUE    Where the applications are compiled: inside Docker
                        (needs only Docker) or on this computer (needs a JDK
                        25) [default: docker]
  --skip-build          Do not build images (they exist already with this
                        tag)
  --registry VALUE      Container registry to push to, for example
                        myregistry (Azure) or registry.example.com. Without
                        it images are loaded into Kind or used locally
                        [default: profile AZURE_CONTAINER_REGISTRY]
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./run-sso-demo.sh --namespace demo --profile kind --dry-run
    ./run-sso-demo.sh --namespace demo --profile kind
    ./run-sso-demo.sh --namespace demo --profile aks --registry myregistry --skip-build
  Windows
    run-sso-demo.bat --namespace demo --profile kind --dry-run
    run-sso-demo.bat --namespace demo --profile kind
    run-sso-demo.bat --namespace demo --profile aks --registry myregistry --skip-build

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get statefulset keycloak --namespace=<keycloak_namespace> -o name
  step sso: configure-sso --namespace <ns>
  step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>
  step push-<_>: push-java-docker-image --name <_> --tag <tag>
  step load-<_>: load-java-image-kind --name <_> --tag <tag>
  step deploy-java-home: deploy-java-home --namespace <ns> --tag <tag>
  step deploy-java-api-server: deploy-java-api-server --namespace <ns> --tag <tag>
  step deploy-java-web-client: deploy-java-web-client --namespace <ns> --tag <tag>
  step deploy-java-admin: deploy-java-admin --namespace <ns> --tag <tag>
  step deploy-java-service-client: deploy-java-service-client --namespace <ns> --tag <tag>
  step test-pod: deploy-curl-test-pod --namespace <ns>
  step test-api: test-java-api --namespace <ns>
  step test-machine: test-client-credentials --namespace <ns>
  step test-sso: test-sso-login --namespace <ns>
  ... and 1 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  --dry-run passes through every step: nothing is changed.
  Passwords, client secrets and private keys are generated in the cluster or
  on this computer and never printed. See export-demo-user-credentials for
  the passwords of the demonstration users.
  Inside a mesh with STRICT mutual TLS the tests need a test pod with a
  sidecar: run the test scripts with --from-pod tk-mesh-test
  (deploy-mesh-test-pod).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulset

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  run-keycloak-demo, run-complete-demo, configure-sso, test-sso-login,
  test-role-access, generate-sso-report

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
TK_HELP_EOF

tk_begin
tk_arg tag value '1.0.0' 'name' 0 'Image tag of the Java applications'
tk_arg build-mode value 'docker' 'enum:docker,host' 0 'Where the applications are compiled: inside Docker (needs only Docker) or on this computer (needs a JDK 25)'
tk_arg skip-build flag '' '' 0 'Do not build images (they exist already with this tag)'
tk_arg registry value '@CFG:AZURE_CONTAINER_REGISTRY' 'str' 0 'Container registry to push to, for example myregistry (Azure) or registry.example.com. Without it images are loaded into Kind or used locally'
tk_arg start-at value '' 'name' 0 'Begin at this step id'
tk_arg stop-after value '' 'name' 0 'Stop after this step id'
tk_arg skip value '' 'str' 0 'Comma-separated step ids to skip'
tk_arg resume flag '' '' 0 'Skip steps that already completed'
tk_arg namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg yes flag '' '' 0 'Confirm an authorized change without prompting'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local _i _k _v
  OPT_PLAT="$(tk_value 'CFG.PLATFORM')"
  if [ -n "${OPT_REGISTRY:-}" ]; then case "$OPT_REGISTRY" in *.*|*:*) TK_REGISTRY_HOST="$OPT_REGISTRY" ;; *) TK_REGISTRY_HOST="${OPT_REGISTRY}.azurecr.io" ;; esac; export TK_REGISTRY_HOST; fi
  if ! tk_ok k get statefulset keycloak "--namespace=$(tk_value 'CFG.KEYCLOAK_NAMESPACE')" -o name; then
    tk_fail 6 "Keycloak is not installed in namespace $(tk_value 'CFG.KEYCLOAK_NAMESPACE'). Run run-keycloak-demo first."
  fi
  tk_steps_begin sso
  tk_step sso 'Client secrets, user passwords and the realm' configure-sso --namespace "$(tk_value 'NS')"
  OPT_APPS='java-home java-api-server java-web-client java-admin java-service-client'
  OPT_APPS="$(printf '%s' "$OPT_APPS" | tr ' ' '\n')"
  if [ -z "${OPT_SKIP_BUILD}" ]; then
    while IFS= read -r _i; do
      [ -z "$_i" ] && continue
      _k="${_i%%=*}"; _v="${_i#*=}"
      tk_step "build-${_i}" "Build the image of ${_i}" build-java-docker-image --name "${_i}" --tag "${OPT_TAG}" --build-mode "${OPT_BUILD_MODE}"
      if [ -n "${OPT_REGISTRY}" ]; then
        tk_step "push-${_i}" "Push the image of ${_i}" push-java-docker-image --name "${_i}" --tag "${OPT_TAG}"
      elif [ "${OPT_PLAT}" = kind ]; then
        tk_step "load-${_i}" "Load the image of ${_i} into Kind" load-java-image-kind --name "${_i}" --tag "${OPT_TAG}"
      fi
    done < <(tk_items "${OPT_APPS}")
  fi
  tk_step deploy-java-home 'Deploy java-home' deploy-java-home --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step deploy-java-api-server 'Deploy java-api-server' deploy-java-api-server --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step deploy-java-web-client 'Deploy java-web-client' deploy-java-web-client --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step deploy-java-admin 'Deploy java-admin' deploy-java-admin --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step deploy-java-service-client 'Deploy java-service-client' deploy-java-service-client --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step test-pod 'Create the test pod' deploy-curl-test-pod --namespace "$(tk_value 'NS')"
  tk_step test-api 'Test the API' test-java-api --namespace "$(tk_value 'NS')"
  tk_step test-machine 'Test the sign-in of a program' test-client-credentials --namespace "$(tk_value 'NS')"
  tk_step test-sso 'Test the sign-in of a user' test-sso-login --namespace "$(tk_value 'NS')"
  tk_step test-roles 'Test the role table' test-role-access --namespace "$(tk_value 'NS')"
  tk_steps_end
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Try it in a browser: https://$(tk_value 'CFG.HOME_HOST') -> Sign in (needs the gateway: run-istio-demo, and the host names: configure-demo-hosts)."
  fi
}

tk_run main
