#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-namespace.sh - Create a namespace, optionally with Istio injection and a Pod Security level.
#
# Category  : 04-namespaces (Namespace Management)
# Operation : CHANGE (modifies resources)
# Help      : ./create-namespace.sh --help
#
# Generated from registry/04-namespaces.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-namespace'
TK_PURPOSE='Create a namespace, optionally with Istio injection and a Pod Security level.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-namespace  (version 1.0.0, category 04-namespaces)

PURPOSE
  Create a namespace, optionally with Istio injection and a Pod Security
  level.

SIMPLE EXPLANATION
  A namespace is like one department of the store (bakery, dairy): the same
  building, but its own shelves and its own staff list. This script creates
  new namespaces from the options you give it.

WHEN TO USE
  - You need a new namespace.

USAGE
  Linux/macOS   ./create-namespace.sh --namespace VALUE [OPTIONS]
  Windows       create-namespace.bat --namespace VALUE [OPTIONS]
  PowerShell    .\create-namespace.ps1 --namespace VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --namespace VALUE     Name of the namespace to create [default: profile
                        DEFAULT_NAMESPACE]

OPTIONAL ARGUMENTS
  --istio-injection     Label the namespace for Istio sidecar injection
  --pod-security VALUE  Pod Security Admission level to enforce
  --label VALUE         Label as KEY=VALUE (repeatable)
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
    ./create-namespace.sh --namespace demo --istio-injection --pod-security restricted
    ./create-namespace.sh --namespace demo --label team=grocery --dry-run
  Windows
    create-namespace.bat --namespace demo --istio-injection --pod-security restricted
    create-namespace.bat --namespace demo --label team=grocery --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: Namespace>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Running it again is safe: an existing namespace is updated with the labels
  you asked for.
  With Pod Security 'restricted', pods must run as non-root, drop all
  capabilities and use a seccomp profile. The toolkit's own charts do.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch namespace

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
  list-namespaces, enable-istio-injection, set-namespace-quota,
  delete-namespace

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/
  https://kubernetes.io/docs/concepts/policy/resource-quotas/
  https://kubernetes.io/docs/concepts/security/pod-security-admission/
============================================================
TK_HELP_EOF

tk_begin
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 1 'Name of the namespace to create'
tk_arg istio-injection flag '' '' 0 'Label the namespace for Istio sidecar injection'
tk_arg pod-security value '' 'enum:privileged,baseline,restricted' 0 'Pod Security Admission level to enforce'
tk_arg label multi '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_ns_manifest <<'TK_BLOCK_EOF' || true
apiVersion: v1
kind: Namespace
metadata:
  name: %{namespace}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    istio-injection: enabled                                     #?istio-injection
    pod-security.kubernetes.io/enforce: %{pod-security}          #?pod-security
    pod-security.kubernetes.io/warn: %{pod-security}             #?pod-security
    %{k}: %{v|q}                                                 #*label
TK_BLOCK_EOF
TPL_ns_manifest="${TPL_ns_manifest%$'\n'}"

main() {
  tk_explicit namespace
  tk_capply "${TPL_ns_manifest}"
}

tk_run main
