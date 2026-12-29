#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# run-mtls-demo.sh - Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : ./run-mtls-demo.sh --help
#
# Generated from registry/46-demos.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='run-mtls-demo'
TK_PURPOSE='Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  run-mtls-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Switch on mutual TLS in the mesh step by step and deploy the two Java
  applications that do mutual TLS themselves.

SIMPLE EXPLANATION
  Mutual TLS means both sides show an ID card before they talk. In the mesh
  the guards in front of the rooms do that for the applications. The two
  Java applications show how it works when an application checks the ID
  cards itself.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-mtls-demo.sh [OPTIONS]
  Windows       run-mtls-demo.bat [OPTIONS]
  PowerShell    .\run-mtls-demo.ps1 [OPTIONS]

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
    ./run-mtls-demo.sh --namespace demo --profile kind --dry-run
    ./run-mtls-demo.sh --namespace demo --profile kind
    ./run-mtls-demo.sh --namespace demo --resume
  Windows
    run-mtls-demo.bat --namespace demo --profile kind --dry-run
    run-mtls-demo.bat --namespace demo --profile kind
    run-mtls-demo.bat --namespace demo --resume

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition peerauthentications.security.istio.io -o name
  step mesh-permissive: enable-mtls-permissive --namespace <ns>
  step mesh-status: get-mtls-status --namespace <ns>
  step mesh-strict: install-istio-security --namespace <ns> --stage mtls
  step mesh-pod: deploy-mesh-test-pod --namespace <ns>
  step mesh-verify: verify-mtls --namespace <ns>
  step java-ca: create-demo-ca --output-dir <dir> --common-name Java mTLS Demo CA
  step java-server-cert: create-server-certificate --name server --output-dir <dir> --ca-dir <dir>
  --dns-name java-mtls-server --dns-name java-mtls-server.<ns> --dns-name java-mtls-server.<ns>.svc
  --dns-name java-mtls-server.<ns>.svc.<domain> --dns-name localhost
  step java-client-cert: create-client-certificate --name client --common-name java-mtls-client
  --output-dir <dir> --ca-dir <dir>
  step java-secrets: configure-java-mtls --namespace <ns> --cert-dir <dir>
  step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>
  step push-<_>: push-java-docker-image --name <_> --tag <tag>
  step load-<_>: load-java-image-kind --name <_> --tag <tag>
  step deploy-java-mtls-server: deploy-java-mtls-server --namespace <ns> --tag <tag>
  ... and 4 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  --dry-run passes through every step: nothing is changed.
  STRICT is applied in stages (PERMISSIVE first, then a check, then STRICT),
  so that nobody is locked out by surprise.
  An HTTP 200 alone does not prove mutual TLS. verify-mtls and
  test-java-mtls prove it with calls that must fail.
  Private keys are created in certificates/java-mtls on this computer and
  stored as Kubernetes Secrets; they are never printed.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list customresourcedefinition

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
  run-istio-demo, run-complete-demo, verify-mtls, test-java-mtls,
  configure-java-mtls, test-mtls-rejection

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
  OPT_DIR="$(tk_value 'ROOT')/certificates/java-mtls"
  tk_steps_begin mtls
  if tk_ok k get customresourcedefinition peerauthentications.security.istio.io -o name; then
    tk_step mesh-permissive 'Mesh mutual TLS, stage 1: accept both (PERMISSIVE)' enable-mtls-permissive --namespace "$(tk_value 'NS')"
    tk_step mesh-status 'Show who talks with mutual TLS' get-mtls-status --namespace "$(tk_value 'NS')"
    tk_step mesh-strict 'Mesh mutual TLS, stage 2: require it (STRICT)' install-istio-security --namespace "$(tk_value 'NS')" --stage mtls
    tk_step mesh-pod 'Create a test pod with a sidecar' deploy-mesh-test-pod --namespace "$(tk_value 'NS')"
    tk_step mesh-verify 'Verify encrypted communication' verify-mtls --namespace "$(tk_value 'NS')"
  else
    tk_note 'Istio is not installed: the mesh part is skipped (run-istio-demo installs it). The Java part below works without a mesh.'
  fi
  if ! tk_ok fn tk_path_exists "${OPT_DIR}/ca.crt"; then
    tk_step java-ca 'Create a certificate authority for the Java applications' create-demo-ca --output-dir "${OPT_DIR}" --common-name 'Java mTLS Demo CA'
  fi
  if ! tk_ok fn tk_path_exists "${OPT_DIR}/server.key"; then
    tk_step java-server-cert 'Create the server certificate' create-server-certificate --name server --output-dir "${OPT_DIR}" --ca-dir "${OPT_DIR}" --dns-name java-mtls-server --dns-name "java-mtls-server.$(tk_value 'NS')" --dns-name "java-mtls-server.$(tk_value 'NS').svc" --dns-name "java-mtls-server.$(tk_value 'NS').svc.$(tk_value 'DOMAIN')" --dns-name localhost
  fi
  if ! tk_ok fn tk_path_exists "${OPT_DIR}/client.key"; then
    tk_step java-client-cert 'Create the client certificate' create-client-certificate --name client --common-name java-mtls-client --output-dir "${OPT_DIR}" --ca-dir "${OPT_DIR}"
  fi
  tk_step java-secrets 'Store the certificates as Secrets' configure-java-mtls --namespace "$(tk_value 'NS')" --cert-dir "${OPT_DIR}"
  if [ -z "${OPT_SKIP_BUILD}" ]; then
    OPT_APPS='java-mtls-server java-mtls-client'
    OPT_APPS="$(printf '%s' "$OPT_APPS" | tr ' ' '\n')"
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
  tk_step deploy-java-mtls-server 'Deploy java-mtls-server' deploy-java-mtls-server --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  tk_step deploy-java-mtls-client 'Deploy java-mtls-client' deploy-java-mtls-client --namespace "$(tk_value 'NS')" --tag "${OPT_TAG}"
  if tk_ok k get customresourcedefinition peerauthentications.security.istio.io -o name; then
    tk_step java-port-exception 'Let the application do its own TLS on port 8443' enable-workload-mtls --namespace "$(tk_value 'NS')" --app java-mtls-server --mode STRICT --port-mode 8443=DISABLE
  fi
  tk_step java-test-pod 'Create the test pod' deploy-curl-test-pod --namespace "$(tk_value 'NS')"
  tk_step java-test 'Test: one call must work, three must be refused' test-java-mtls --namespace "$(tk_value 'NS')"
  tk_steps_end
}

tk_run main
