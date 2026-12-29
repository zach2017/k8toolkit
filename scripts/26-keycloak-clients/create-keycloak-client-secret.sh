#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-keycloak-client-secret.sh - Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application's namespace.
#
# Category  : 26-keycloak-clients (Keycloak clients, scopes and mappers)
# Operation : CHANGE (modifies resources)
# Help      : ./create-keycloak-client-secret.sh --help
#
# Generated from registry/26-keycloak-clients.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-keycloak-client-secret'
TK_PURPOSE='Generate a client secret and store it as a Kubernetes Secret in the Keycloak namespace and in the application'\''s namespace.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-keycloak-client-secret  (version 1.0.0, category 26-keycloak-clients)

PURPOSE
  Generate a client secret and store it as a Kubernetes Secret in the
  Keycloak namespace and in the application's namespace.

SIMPLE EXPLANATION
  A client secret is the password of an APPLICATION. Two parties must know
  it: Keycloak and the application. This script makes one, puts a copy into
  each party's safe (namespace) and shows it to nobody.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-keycloak-client-secret.sh --client VALUE [OPTIONS]
  Windows       create-keycloak-client-secret.bat --client VALUE [OPTIONS]
  PowerShell    .\create-keycloak-client-secret.ps1 --client VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --client VALUE        Client ID

OPTIONAL ARGUMENTS
  --name VALUE          Name of the Secret (default: CLIENT-oidc)
  --app-namespace VALUE Namespace of the application that uses the client
                        [default: profile DEMO_NAMESPACE]
  --value-file VALUE    File that holds the secret (default: generate one)
  --generate VALUE      Length of the generated secret [default: 48]
  --keep-newline        Store the file byte for byte (by default trailing
                        line breaks are removed)
  --force               Replace the value of an existing Secret
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./create-keycloak-client-secret.sh --client java-web-client --dry-run
    ./create-keycloak-client-secret.sh --client java-web-client
    ./create-keycloak-client-secret.sh --client java-service-client --app-namespace demo
  Windows
    create-keycloak-client-secret.bat --client java-web-client --dry-run
    create-keycloak-client-secret.bat --client java-web-client
    create-keycloak-client-secret.bat --client java-service-client --app-namespace demo

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name
  kubectl create secret generic <name> --from-literal=client-id=<client> --dry-run=client -o yaml |
  kubectl apply -f -
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/client-secret.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Keys of the Secret: client-id and client-secret. The toolkit's Helm charts
  read them (oidc.existingSecret).
  The value exists in two namespaces because Kubernetes Secrets cannot be
  shared across namespaces.
  An existing Secret keeps its value unless --force is given; with --force
  use sync-keycloak-client-secret afterwards and restart the application.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list secret
  get, create, patch secret
  patch secret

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
  install-keycloak-realm, sync-keycloak-client-secret,
  rotate-keycloak-client-secret, create-keycloak-client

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
  docs/20-Keycloak-Realm-Configuration.md
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-clients_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#_protocol-mappers
  https://datatracker.ietf.org/doc/html/rfc7636
  https://datatracker.ietf.org/doc/html/rfc9700
============================================================
TK_HELP_EOF

tk_begin
tk_arg client value '' 'name' 1 'Client ID'
tk_arg name value '' 'k8sname' 0 'Name of the Secret (default: CLIENT-oidc)'
tk_arg app-namespace value '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the application that uses the client'
tk_arg value-file value '' 'file' 0 'File that holds the secret (default: generate one)'
tk_arg generate value '48' 'posint' 0 'Length of the generated secret'
tk_arg keep-newline flag '' '' 0 'Store the file byte for byte (by default trailing line breaks are removed)'
tk_arg force flag '' '' 0 'Replace the value of an existing Secret'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  [ -z "${OPT_NAME}" ] && OPT_NAME="${OPT_CLIENT}-oidc"
  OPT_EXISTS=''
  if tk_ok kn get secret "${OPT_NAME}" -o name; then
    OPT_EXISTS=true
  fi
  if [ -n "${OPT_EXISTS}" ] && [ -z "${OPT_FORCE}" ]; then
    tk_note "Secret ${OPT_NAME} already exists in namespace $(tk_value 'NS'); its value is kept (client secrets are never replaced by accident)."
  else
    if [ -n "${OPT_VALUE_FILE}" ]; then
      OPT_GENERATE=''
    fi
    tk_ensure "Create or update secret/${OPT_NAME} (client ID only; the secret follows)" secret generic "${OPT_NAME}" "--from-literal=client-id=${OPT_CLIENT}"
    if [ -n "${OPT_DRY_RUN}" ] && [ -z "${OPT_EXISTS}" ]; then
      tk_note 'PREVIEW: the client secret would then be stored in the new Secret (value hidden).'
    else
      tk_secret_patch_file "$(tk_value 'TMP')/client-secret.json" client-secret
      tk_mutate "Store the client secret in secret/${OPT_NAME} (value hidden)" patch secret "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/client-secret.json"
    fi
  fi
  if [ -n "${OPT_DRY_RUN}" ] && [ -z "${OPT_EXISTS}" ]; then
    tk_note "PREVIEW: secret/${OPT_NAME} would then be copied to namespace ${OPT_APP_NAMESPACE}."
  else
    tk_secret_copy "${OPT_NAME}" "$(tk_value 'NS')" "${OPT_APP_NAMESPACE}"
  fi
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note "Next: install-keycloak-realm (or sync-keycloak-client-secret --client ${OPT_CLIENT}) tells Keycloak this secret."
  fi
}

tk_run main
