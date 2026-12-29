#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# create-grafana-admin-secret.sh - Create the Secret with Grafana's administrator (user name and a generated or given password).
#
# Category  : 35-grafana (Grafana dashboards)
# Operation : CHANGE (modifies resources)
# Help      : ./create-grafana-admin-secret.sh --help
#
# Generated from registry/35-grafana.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='create-grafana-admin-secret'
TK_PURPOSE='Create the Secret with Grafana'\''s administrator (user name and a generated or given password).'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  create-grafana-admin-secret  (version 1.0.0, category 35-grafana)

PURPOSE
  Create the Secret with Grafana's administrator (user name and a generated
  or given password).

SIMPLE EXPLANATION
  A Secret is like the safe in the back office: it holds keys and codes. In
  Kubernetes the contents are only encoded (base64), not encrypted, so treat
  access to it like access to the safe. This script creates new Secrets from
  the options you give it.

WHEN TO USE
  - You need a new Secret.

USAGE
  Linux/macOS   ./create-grafana-admin-secret.sh [OPTIONS]
  Windows       create-grafana-admin-secret.bat [OPTIONS]
  PowerShell    .\create-grafana-admin-secret.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Secret name [default: grafana-admin]
  --username VALUE      Administrator user name [default: admin]
  --value-file VALUE    File that holds the password (default: generate one)
  --generate VALUE      Length of the generated password [default: 28]
  --keep-newline        Store the file byte for byte (by default trailing
                        line breaks are removed)
  --force               Replace the password of an existing Secret
  --namespace VALUE     Namespace of the component (default: profile value
                        MONITORING_NAMESPACE)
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
    ./create-grafana-admin-secret.sh --dry-run
    ./create-grafana-admin-secret.sh
    ./create-grafana-admin-secret.sh --value-file ./secrets/grafana-admin-password.txt
  Windows
    create-grafana-admin-secret.bat --dry-run
    create-grafana-admin-secret.bat
    create-grafana-admin-secret.bat --value-file .\secrets/grafana-admin-password.txt

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <ns> -o name
  kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret <name> -o name
  kubectl create secret generic <name> --from-literal=admin-user=<username> --dry-run=client -o yaml
  | kubectl apply -f -
  kubectl patch secret <name> --type=merge --patch-file=<tmp>/admin-password.json (adds
  --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  The password is generated on this computer and goes into the Secret
  through a private temporary file - never onto a command line and never
  onto the screen.
  A Kubernetes Secret is base64-encoded, not encrypted. Limit who may read
  Secrets in the monitoring namespace.
  Keys: admin-user and admin-password, the names the Grafana chart expects.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, create, patch namespace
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
  install-prometheus, install-grafana, get-grafana-status,
  port-forward-grafana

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
  docs/28-Grafana-Dashboards.md
  https://grafana.com/docs/grafana/latest/administration/provisioning/
  https://github.com/grafana-community/helm-charts/tree/main/charts/grafana
  https://grafana.com/docs/grafana/latest/dashboards/
============================================================
TK_HELP_EOF

tk_begin
tk_arg name value 'grafana-admin' 'k8sname' 0 'Secret name'
tk_arg username value 'admin' 'name' 0 'Administrator user name'
tk_arg value-file value '' 'file' 0 'File that holds the password (default: generate one)'
tk_arg generate value '28' 'posint' 0 'Length of the generated password'
tk_arg keep-newline flag '' '' 0 'Store the file byte for byte (by default trailing line breaks are removed)'
tk_arg force flag '' '' 0 'Replace the password of an existing Secret'
tk_arg namespace value '@CFG:MONITORING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MONITORING_NAMESPACE)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  OPT_NSMISSING=''
  if ! tk_ok k get namespace "$(tk_value 'NS')" -o name; then
    OPT_NSMISSING=true
  fi
  tk_censure "Namespace $(tk_value 'NS')" namespace "$(tk_value 'NS')"
  OPT_EXISTS=''
  if tk_ok kn get secret "${OPT_NAME}" -o name; then
    OPT_EXISTS=true
  fi
  if [ -n "${OPT_DRY_RUN}" ] && [ -n "${OPT_NSMISSING}" ]; then
    tk_note "PREVIEW ONLY: namespace $(tk_value 'NS') does not exist yet, so the API server cannot check the Secret that would be created in it. Nothing was changed."
  elif [ -n "${OPT_EXISTS}" ] && [ -z "${OPT_FORCE}" ]; then
    tk_note "Secret ${OPT_NAME} already exists in namespace $(tk_value 'NS'). Nothing was changed: passwords are never replaced by accident."
    tk_note 'Grafana reads the password only when its database is first created. To change it later, sign in and change it in Grafana, then store the new value here with --force.'
  else
    if [ -n "${OPT_VALUE_FILE}" ]; then
      OPT_GENERATE=''
    fi
    tk_ensure "Create or update secret/${OPT_NAME} (user name only; the password follows)" secret generic "${OPT_NAME}" "--from-literal=admin-user=${OPT_USERNAME}"
    if [ -n "${OPT_DRY_RUN}" ] && [ -z "${OPT_EXISTS}" ]; then
      tk_note 'PREVIEW: the password would then be stored in the new Secret (value hidden).'
    else
      tk_secret_patch_file "$(tk_value 'TMP')/admin-password.json" admin-password
      tk_mutate "Store the password in secret/${OPT_NAME} (value hidden)" patch secret "${OPT_NAME}" --type=merge "--patch-file=$(tk_value 'TMP')/admin-password.json"
    fi
    if [ -z "${OPT_DRY_RUN}" ]; then
      tk_note 'Stored. Nobody has seen the password. To sign in read it yourself, on purpose:'
      tk_note "  kubectl get secret ${OPT_NAME} --namespace $(tk_value 'NS') -o jsonpath={.data.admin-password} | base64 --decode"
    fi
  fi
}

tk_run main
