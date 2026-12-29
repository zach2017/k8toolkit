#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-service-entry.sh - Create or update a ServiceEntry so that the mesh knows a destination outside the cluster.
#
# Category  : 21-istio-routing (Istio gateway and traffic management)
# Operation : CHANGE (modifies resources)
# Help      : ./create-service-entry.sh --help
#
# Generated from registry/21-istio-routing.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-service-entry'
TK_PURPOSE='Create or update a ServiceEntry so that the mesh knows a destination outside the cluster.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-service-entry  (version 1.0.0, category 21-istio-routing)

PURPOSE
  Create or update a ServiceEntry so that the mesh knows a destination
  outside the cluster.

SIMPLE EXPLANATION
  A ServiceEntry adds an outside address to the mesh's phone book. With the
  outbound policy REGISTRY_ONLY, a sidecar only calls numbers in that book.

WHEN TO USE
  - You need a new routing rule.

USAGE
  Linux/macOS   ./create-service-entry.sh --name VALUE --host VALUE [OPTIONS]
  Windows       create-service-entry.bat --name VALUE --host VALUE [OPTIONS]
  PowerShell    .\create-service-entry.ps1 --name VALUE --host VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the object
  --host VALUE          Host name the route answers for (repeatable)

OPTIONAL ARGUMENTS
  --port VALUE          Port of the outside service [default: 443]
  --protocol VALUE      Protocol on that port [default: HTTPS]
  --resolution VALUE    How the address is found [default: DNS]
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
    ./create-service-entry.sh --namespace demo --name login-microsoft --host login.microsoftonline.com --dry-run
    ./create-service-entry.sh --namespace demo --name partner-api --host api.partner.example.com --port 443 --protocol HTTPS
  Windows
    create-service-entry.bat --namespace demo --name login-microsoft --host login.microsoftonline.com --dry-run
    create-service-entry.bat --namespace demo --name partner-api --host api.partner.example.com --port 443 --protocol HTTPS

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: ServiceEntry>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Needed when the mesh only allows registered destinations
  (outboundTrafficPolicy REGISTRY_ONLY), and useful anyway: traffic to the
  host then appears in metrics by name.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.
  Running it again with the same name updates the object (kubectl apply).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch serviceentry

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
  get-service-entries, check-gateway-backends, create-destination-rule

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
tk_arg port value '443' 'port' 0 'Port of the outside service'
tk_arg protocol value 'HTTPS' 'enum:HTTP,HTTPS,TCP,TLS' 0 'Protocol on that port'
tk_arg resolution value 'DNS' 'enum:DNS,STATIC,NONE' 0 'How the address is found'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_se <<'TK_BLOCK_EOF' || true
apiVersion: networking.istio.io/v1
kind: ServiceEntry
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  hosts:
    - %{item|q} #*host
  location: MESH_EXTERNAL
  resolution: %{resolution}
  ports:
    - number: %{port|int}
      name: %{protocol|lower}-%{port}
      protocol: %{protocol}
TK_BLOCK_EOF
TPL_se="${TPL_se%$'\n'}"

main() {
  tk_apply "${TPL_se}"
}

tk_run main
