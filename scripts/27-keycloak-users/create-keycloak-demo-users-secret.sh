#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-keycloak-demo-users-secret.sh - Generate a random password for each demonstration user and store them in a Kubernetes Secret.
#
# Category  : 27-keycloak-users (Keycloak users, passwords and sessions)
# Operation : CHANGE (modifies resources)
# Help      : ./create-keycloak-demo-users-secret.sh --help
#
# Generated from registry/27-keycloak-users.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-keycloak-demo-users-secret'
TK_PURPOSE='Generate a random password for each demonstration user and store them in a Kubernetes Secret.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-keycloak-demo-users-secret  (version 1.0.0, category 27-keycloak-users)

PURPOSE
  Generate a random password for each demonstration user and store them in a
  Kubernetes Secret.

SIMPLE EXPLANATION
  Instead of printing demo passwords in a manual (where they would be the
  same for everyone, forever), the script rolls dice for each installation
  and locks the results in the safe.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-keycloak-demo-users-secret.sh [OPTIONS]
  Windows       create-keycloak-demo-users-secret.bat [OPTIONS]
  PowerShell    .\create-keycloak-demo-users-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Secret name [default: keycloak-demo-users]
  --user VALUE          User to generate a password for (repeatable;
                        default: admin, developer, user1, viewer)
  --generate VALUE      Length of each generated password [default: 20]
  --force               Replace passwords that already exist in the Secret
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
    ./create-keycloak-demo-users-secret.sh --dry-run
    ./create-keycloak-demo-users-secret.sh
    ./create-keycloak-demo-users-secret.sh --user admin --user developer --user user1 --user viewer
  Windows
    create-keycloak-demo-users-secret.bat --dry-run
    create-keycloak-demo-users-secret.bat
    create-keycloak-demo-users-secret.bat --user admin --user developer --user user1 --user viewer

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get secret <name> -o name
  kubectl create secret generic <name> --from-literal=purpose=demonstration-user-passwords
  --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret <name> -o go-template=<fields>
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/user-password.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Each user gets a DIFFERENT random password of letters and digits from the
  operating system's secure random source.
  Existing passwords are kept unless --force is given. Changing the Secret
  later does not change a password inside Keycloak: use
  reset-keycloak-password --from-secret for that.
  These are demonstration accounts. Delete them, or the whole realm, before
  anything real goes on the cluster.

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  install-keycloak-realm, export-demo-user-credentials,
  reset-keycloak-password, create-keycloak-user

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
  https://www.keycloak.org/docs/latest/server_admin/#assembly-managing-users_server_administration_guide
  https://www.keycloak.org/docs/latest/server_admin/#managing-user-sessions
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'keycloak-demo-users' 'k8sname' 0 'Secret name'
tk_arg user multi '' 'name' 0 'User to generate a password for (repeatable; default: admin, developer, user1, viewer)'
tk_arg generate value '20' 'posint' 0 'Length of each generated password'
tk_arg force flag '' '' 0 'Replace passwords that already exist in the Secret'
tk_arg namespace value '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local _i _k _v
  OPT_VALUE_FILE=''
  OPT_KEEP_NEWLINE=''
  if [ -z "${OPT_USER}" ]; then
    OPT_USER="admin${TK_NL}developer${TK_NL}user1${TK_NL}viewer"
  fi
  OPT_EXISTS=''
  if tk_ok kn get secret "${OPT_NAME}" -o name; then
    OPT_EXISTS=true
  fi
  tk_ensure "Create or update secret/${OPT_NAME} (label only; passwords follow)" secret generic "${OPT_NAME}" --from-literal=purpose=demonstration-user-passwords
  while IFS= read -r _i; do
    [ -z "$_i" ] && continue
    _k="${_i%%=*}"; _v="${_i#*=}"
    OPT_HAS=''
    if [ -n "${OPT_EXISTS}" ]; then
      OPT_HAS="$(tk_get_try tpl "{{with index .data \"${_i}\"}}yes{{end}}" secret "${OPT_NAME}")"
    fi
    if [ -n "${OPT_HAS}" ] && [ -z "${OPT_FORCE}" ]; then
      tk_note "User ${_i}: a password already exists in the Secret and is kept."
    else
      if [ -n "${OPT_DRY_RUN}" ] && [ -z "${OPT_EXISTS}" ]; then
        tk_note "PREVIEW: a password for ${_i} would be generated and stored (value hidden)."
      else
        tk_secret_patch_file "$(tk_value 'TMP')/user-password.json" "${_i}"
        tk_mutate "Store a generated password for ${_i} in secret/${OPT_NAME} (value hidden)" patch secret "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/user-password.json"
      fi
    fi
  done < <(tk_items "${OPT_USER}")
  if [ -z "${OPT_DRY_RUN}" ]; then
    tk_note 'Stored. Nobody has seen the passwords. install-keycloak-realm gives them to the users when it creates them.'
    tk_note 'To sign in as a demonstration user, export the passwords on purpose: export-demo-user-credentials'
  fi
}

tk_run main
