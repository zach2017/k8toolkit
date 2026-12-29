# =============================================================================
# validate-backup.ps1 - Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.
#
# Category  : 39-backup (Backup)
# Operation : read-only
# Help      : .\validate-backup.ps1 --help   (or validate-backup.bat /?)
#
# Generated from registry/39-backup.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib\powershell) and run tools/generate.py again.
# =============================================================================
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))

$TkHelp = @'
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
'@
Initialize-Tk @{ Name = 'validate-backup'; Purpose = 'Check a backup folder - all files present and unchanged (checksums), readable, and what it contains.'; Deps = 'jq' } $TkHelp
Add-TkArg 'backup-dir' 'value' '' 'path' 1 'Backup folder to check'
Add-TkArg 'fail-on-warning' 'flag' '' '' 0 'Return exit code 20 when warnings are found'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text,json,yaml,csv,markdown,html' 0 'Output format: text, json, yaml, csv, markdown, html (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkLreport @('Backup validation')
    Invoke-TkField @('Backup folder', "$($Opt['backup-dir'])")
    Invoke-TkCheck @('The backup is complete and unchanged', 'empty', '', '8', 'The backup failed its integrity check. Do not restore from it without understanding why.', 'backup-namespace', 'fn', 'tk_backup_validate', "$($Opt['backup-dir'])")
    Invoke-TkEvidence @('What it contains', 'fn', 'tk_backup_summary', "$($Opt['backup-dir'])")
    Invoke-TkEndreport @()
}

Start-Tk { Invoke-Main }
