#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# restore-helm-release.sh - Reinstall a Helm release from a backup - the saved chart version and values, with a chart you name.
#
# Category  : 40-restore (Restore)
# Operation : CHANGE (modifies resources)
# Help      : ./restore-helm-release.sh --help
#
# Generated from registry/40-restore.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='restore-helm-release'
TK_PURPOSE='Reinstall a Helm release from a backup - the saved chart version and values, with a chart you name.'
TK_DEPS='helm jq kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  restore-helm-release  (version 1.0.0, category 40-restore)

PURPOSE
  Reinstall a Helm release from a backup - the saved chart version and
  values, with a chart you name.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script puts saved backups back into the cluster. Existing
  ones can be overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-helm-release.sh --backup-dir VALUE --chart VALUE [OPTIONS]
  Windows       restore-helm-release.bat --backup-dir VALUE --chart VALUE [OPTIONS]
  PowerShell    .\restore-helm-release.ps1 --backup-dir VALUE --chart VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-dir VALUE    Backup folder made by backup-helm-release
  --chart VALUE         The chart: a folder, an archive, or REPOSITORY/CHART

OPTIONAL ARGUMENTS
  --release VALUE       Release name (default: the name in the backup)
  --values VALUE        Extra values file, applied after the saved values
                        (repeatable)
  --include-secrets     Use the encrypted, unmasked values from the backup
  --passphrase-file VALUE
                        File that holds the passphrase of the encrypted
                        Secrets (default: ask without showing it)
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
  --chart-version VALUE Helm chart version (default: pinned in
                        config/versions.yaml)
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
    ./restore-helm-release.sh --namespace demo --backup-dir ./backups/helm-java-api-server-demo-20261228T180000Z --chart ./helm/java-application --dry-run
    ./restore-helm-release.sh --namespace identity --backup-dir ./backups/helm-keycloak-identity-20261228T180000Z --chart ./helm/keycloak --include-secrets --passphrase-file ./secrets/backup-passphrase.txt
  Windows
    restore-helm-release.bat --namespace demo --backup-dir .\backups/helm-java-api-server-demo-20261228T180000Z --chart .\helm/java-application --dry-run
    restore-helm-release.bat --namespace identity --backup-dir .\backups/helm-keycloak-identity-20261228T180000Z --chart .\helm/keycloak --include-secrets --passphrase-file .\secrets/backup-passphrase.txt

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  jq -r .chartVersion <backup-dir>/helm/<orig>/release.json
  helm upgrade --install <release> <chart> --namespace <ns> [--version <version>] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: possible.
  Administrator permissions: not required.
  The chart version from the backup is requested with --version; for a chart
  FOLDER Helm uses whatever version the folder holds, so check it out at the
  right version first.
  Helm does not record where a chart came from, which is why you name the
  chart.
  Running it again upgrades the existing release (helm upgrade --install).
  Decrypted values are kept in a private temporary file for the duration of
  the Helm call and deleted when the script ends.

REQUIRED DEPENDENCIES
  helm, jq, kubectl
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, jq, kubectl not found on PATH.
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
  backup-helm-release, install-helm-chart, get-helm-release-history,
  verify-restore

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
  docs/31-Backup-and-Restore.md
  https://kubernetes.io/docs/reference/kubectl/generated/kubectl_apply/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
============================================================
TK_HELP_EOF

tk_begin
tk_arg backup-dir value '' 'path' 1 'Backup folder made by backup-helm-release'
tk_arg chart value '' 'str' 1 'The chart: a folder, an archive, or REPOSITORY/CHART'
tk_arg release value '' 'k8sname' 0 'Release name (default: the name in the backup)'
tk_arg values multi '' 'file' 0 'Extra values file, applied after the saved values (repeatable)'
tk_arg include-secrets flag '' '' 0 'Use the encrypted, unmasked values from the backup'
tk_arg passphrase-file value '' 'file' 0 'File that holds the passphrase of the encrypted Secrets (default: ask without showing it)'
tk_arg namespace value '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg chart-version value '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

main() {
  local a _i _k _v
  OPT_ORIG="$(tk_get fn tk_backup_field "${OPT_BACKUP_DIR}" .selection.name)" || exit $?
  if [ -z "${OPT_ORIG}" ]; then
    tk_fail 8 "${OPT_BACKUP_DIR} is not a Helm release backup (made by backup-helm-release)."
  fi
  OPT_PROBLEMS="$(tk_get fn tk_backup_validate "${OPT_BACKUP_DIR}")" || exit $?
  if [ -n "${OPT_PROBLEMS}" ]; then
    tk_note "${OPT_PROBLEMS}"
    tk_fail 8 'The backup failed its integrity check. Nothing was installed.'
  fi
  [ -z "${OPT_RELEASE}" ] && OPT_RELEASE="${OPT_ORIG}"
  OPT_VERSION="$(tk_get x jq -r .chartVersion "${OPT_BACKUP_DIR}/helm/${OPT_ORIG}/release.json")" || exit $?
  OPT_VFILE="${OPT_BACKUP_DIR}/helm/${OPT_ORIG}/values.yaml"
  if ! tk_ok fn tk_path_exists "${OPT_VFILE}"; then
    if [ -n "${OPT_INCLUDE_SECRETS}" ]; then
      if [ -n "${OPT_DRY_RUN}" ]; then
        tk_note 'PREVIEW: the encrypted values would be decrypted into a private temporary file (the passphrase is not asked in a dry run); checking with the masked copy instead.'
        OPT_VFILE="${OPT_BACKUP_DIR}/helm/${OPT_ORIG}/values.masked.yaml"
      else
        tk_backup_decrypt_values "${OPT_BACKUP_DIR}" "${OPT_ORIG}" "$(tk_value 'TMP')/values.yaml"
        OPT_VFILE="$(tk_value 'TMP')/values.yaml"
      fi
    else
      if [ -z "${OPT_VALUES}" ]; then
        tk_fail 8 'The saved values of this release were masked (they contained passwords or keys) and cannot be used as they are. Run again with --include-secrets (if the backup has values.yaml.enc), or pass your own --values file.'
      fi
      OPT_VFILE=''
      tk_warn 'The saved values were masked and are NOT used. Only your --values file(s) apply.'
    fi
  fi
  a=("${OPT_RELEASE}" "${OPT_CHART}" "$(tk_value 'NS')" "${OPT_VERSION}")
  [ -n "${OPT_VFILE}" ] && a+=("--values=${OPT_VFILE}")
  while IFS= read -r _i; do [ -n "$_i" ] && a+=("--values=${_i}"); done < <(tk_items "${OPT_VALUES}")
  tk_helm_install "${a[@]}"
}

tk_run main
