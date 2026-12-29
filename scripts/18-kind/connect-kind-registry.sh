#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# connect-kind-registry.sh - Teach the nodes of a Kind cluster that localhost:5001 means the local registry container.
#
# Category  : 18-kind (Kind (local clusters))
# Operation : CHANGE (modifies resources)
# Help      : ./connect-kind-registry.sh --help
#
# Generated from registry/18-kind.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='connect-kind-registry'
TK_PURPOSE='Teach the nodes of a Kind cluster that localhost:5001 means the local registry container.'
TK_DEPS='docker kind kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  connect-kind-registry  (version 1.0.0, category 18-kind)

PURPOSE
  Teach the nodes of a Kind cluster that localhost:5001 means the local
  registry container.

SIMPLE EXPLANATION
  Inside a Kind node, 'localhost' means the node itself - not your computer.
  So when a node is asked to pull localhost:5001/app, it would look in the
  wrong place. This script leaves a note on every node: 'localhost:5001
  really lives at kind-registry:5000', and plugs the registry into the same
  Docker network as the nodes.

WHEN TO USE
  - A local registry must be reachable from the cluster nodes.

USAGE
  Linux/macOS   ./connect-kind-registry.sh [OPTIONS]
  Windows       connect-kind-registry.bat [OPTIONS]
  PowerShell    .\connect-kind-registry.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --cluster-name VALUE  Kind cluster name (as shown by list-kind-clusters)
                        [default: profile CLUSTER_NAME]
  --registry-name VALUE Name of the registry container [default:
                        kind-registry]
  --registry-port VALUE Port of the registry on this computer [default:
                        5001]
  --dry-run             Preview the change without applying it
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
    ./connect-kind-registry.sh --cluster-name demo-cluster
    ./connect-kind-registry.sh --cluster-name demo-cluster --dry-run
  Windows
    connect-kind-registry.bat --cluster-name demo-cluster
    connect-kind-registry.bat --cluster-name demo-cluster --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  docker inspect --type=container <registry-name> --format {{.Name}}
  kind get nodes --name=<cluster-name>
  docker exec <_> grep -q config_path /etc/containerd/config.toml
  docker exec <_> mkdir -p /etc/containerd/certs.d/localhost:<registry-port>
  docker cp <tmp>/hosts.toml <_>:/etc/containerd/certs.d/localhost:<registry-port>/hosts.toml
  docker network inspect kind --format {{range .Containers}}{{println .Name}}{{end}}
  docker network connect kind <registry-name>
  kubectl apply -f <generated manifest: ConfigMap>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Follows the official Kind local-registry guide: a hosts.toml per node, the
  registry attached to the 'kind' network, and the local-registry-hosting
  ConfigMap.
  It only works when the cluster's containerd reads /etc/containerd/certs.d.
  The script checks this on every node and tells you when it does not.
  The setting lives inside the node containers; run the script again after
  recreating the cluster.

REQUIRED DEPENDENCIES
  docker, kind, kubectl

REQUIRED PERMISSIONS
  create configmaps in kube-public (documents the registry for tools)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker, kind, kubectl not found on PATH.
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
  create-local-registry, check-kind-registry, load-image-into-kind,
  check-kind-network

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
  docs/07-Kind-Guide.md
  https://kind.sigs.k8s.io/docs/user/quick-start/
  https://kind.sigs.k8s.io/docs/user/local-registry/
  https://kind.sigs.k8s.io/docs/user/loadbalancer/
============================================================
TK_HELP_EOF

tk_begin
tk_arg cluster-name value '@CFG:CLUSTER_NAME' 'name' 0 'Kind cluster name (as shown by list-kind-clusters)'
tk_arg registry-name value 'kind-registry' 'name' 0 'Name of the registry container'
tk_arg registry-port value '5001' 'port' 0 'Port of the registry on this computer'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

IFS= read -r -d '' TPL_hosts_toml <<'TK_BLOCK_EOF' || true
[host."http://%{registry-name}:5000"]
TK_BLOCK_EOF
TPL_hosts_toml="${TPL_hosts_toml%$'\n'}"

IFS= read -r -d '' TPL_registry_configmap <<'TK_BLOCK_EOF' || true
apiVersion: v1
kind: ConfigMap
metadata:
  name: local-registry-hosting
  namespace: kube-public
data:
  localRegistryHosting.v1: |
    host: "localhost:%{registry-port}"
    help: "https://kind.sigs.k8s.io/docs/user/local-registry/"
TK_BLOCK_EOF
TPL_registry_configmap="${TPL_registry_configmap%$'\n'}"

main() {
  local _i _k _v
  tk_require cluster-name
  if ! tk_ok x docker inspect --type=container "${OPT_REGISTRY_NAME}" --format '{{.Name}}'; then
    tk_fail 6 "Registry container '${OPT_REGISTRY_NAME}' does not exist. Run create-local-registry first."
  fi
  OPT_NODES="$(tk_get x kind get nodes "--name=${OPT_CLUSTER_NAME}")" || exit $?
  if [ -z "${OPT_NODES}" ]; then
    tk_fail 6 "Kind cluster '${OPT_CLUSTER_NAME}' has no nodes (does it exist? see list-kind-clusters)."
  fi
  tk_render_to "$(tk_value 'TMP')/hosts.toml" "${TPL_hosts_toml}"
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    if ! tk_ok x docker exec "${_i}" grep -q config_path /etc/containerd/config.toml; then
      tk_warn "Node ${_i}: containerd is not configured to read /etc/containerd/certs.d (config_path is missing). This cluster was created without registry support; use load-image-into-kind instead, or recreate the cluster as described in docs/07-Kind-Guide.md."
    fi
    tk_exec docker exec "${_i}" mkdir -p "/etc/containerd/certs.d/localhost:${OPT_REGISTRY_PORT}"
    tk_exec docker cp "$(tk_value 'TMP')/hosts.toml" "${_i}:/etc/containerd/certs.d/localhost:${OPT_REGISTRY_PORT}/hosts.toml"
  done < <(tk_items "${OPT_NODES}")
  OPT_ATTACHED="$(tk_get_try grep "${OPT_REGISTRY_NAME}" x docker network inspect kind --format '{{range .Containers}}{{println .Name}}{{end}}')"
  if [ -z "${OPT_ATTACHED}" ]; then
    tk_exec docker network connect kind "${OPT_REGISTRY_NAME}"
  else
    tk_note "Registry '${OPT_REGISTRY_NAME}' is already attached to the 'kind' network."
  fi
  OPT_CONTEXT="kind-${OPT_CLUSTER_NAME}"
  tk_capply "${TPL_registry_configmap}"
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Done. Push with: docker push localhost:${OPT_REGISTRY_PORT}/NAME:TAG   and use the same name in your Deployment."
  fi
}

tk_run main
