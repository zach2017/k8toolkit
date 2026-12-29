#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# validate-backup.sh - Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : ./validate-backup.sh --help
#
# Generated from registry/39-backup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='validate-backup'
TK_PURPOSE='Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.'
TK_DEPS='jq'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
============================================================
KUBERNETES PLATFORM TOOLKIT
============================================================

SCRIPT
  validate-backup  (version 1.0.0, category 39-backup)

PURPOSE
  Check a backup folder - all files present and unchanged (checksums),
  readable, and what it contains.

SIMPLE EXPLANATION
  A backup is like a photocopy of the store's records kept in another
  building. This script checks the backups against the rules before anything
  is applied.

WHEN TO USE
  - Before applying a change.
  - In a CI pipeline.

USAGE
  Linux/macOS   ./validate-backup.sh --backup-dir VALUE [OPTIONS]
  Windows       validate-backup.bat --backup-dir VALUE [OPTIONS]
  PowerShell    .\validate-backup.ps1 --backup-dir VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-dir VALUE    Backup folder to check

OPTIONAL ARGUMENTS
  --fail-on-warning     Return exit code 20 when warnings are found
  --output VALUE        Output format: text, json, yaml, csv, markdown, html
                        (default: profile value, else text)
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
    ./validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z
    ./validate-backup.sh --backup-dir ./backups/namespace-demo-20261228T180000Z --output json
  Windows
    validate-backup.bat --backup-dir .\backups/namespace-demo-20261228T180000Z
    validate-backup.bat --backup-dir .\backups/namespace-demo-20261228T180000Z --output json

EXPECTED OUTPUT
  A report with one line per check: [PASS], [FAIL], [WARN], [SKIP],
  [UNKNOWN] or [INFO].
  Failed checks show the observed evidence, what it means and which scripts
  to run next.
  The last lines give the overall result and state that no resources were
  changed.

WHAT IT RUNS
  Toolkit library functions only (see the script body).

SAFETY
  Read-only operation. It does not change cluster resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Checksums prove that the files are the ones the backup wrote; they do not
  prove who wrote them. Keep backups where only trusted people can change
  them.
  The only real proof of a backup is a restore: try one into a scratch
  namespace (restore-namespace --namespace scratch ...).
  No cluster is needed for this check.

REQUIRED DEPENDENCIES
  jq
  jq is needed by the Bash version only; PowerShell reads JSON natively.

REQUIRED PERMISSIONS
  None in the cluster.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): jq not found on PATH.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.

RELATED SCRIPTS
  backup-namespace, restore-namespace, verify-restore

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
  https://kubernetes.io/docs/concepts/cluster-administration/manage-deployment/
  https://kubernetes.io/docs/concepts/storage/volume-snapshots/
  https://helm.sh/docs/helm/helm_get_values/
============================================================
TK_HELP_EOF

tk_begin
tk_arg backup-dir value '' 'path' 1 'Backup folder to check'
tk_arg fail-on-warning flag '' '' 0 'Return exit code 20 when warnings are found'
tk_arg output value '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
tk_arg output-file value '' 'path' 0 'Save the result to this file'
tk_parse "$@"

main() {
  tk_lreport 'Backup validation'
  tk_field 'Backup folder' "${OPT_BACKUP_DIR}"
  tk_check 'The backup is complete and unchanged' empty '' 8 'The backup failed its integrity check. Do not restore from it without understanding why.' backup-namespace fn tk_backup_validate "${OPT_BACKUP_DIR}"
  tk_evidence 'What it contains' fn tk_backup_summary "${OPT_BACKUP_DIR}"
  tk_endreport
}

tk_run main
