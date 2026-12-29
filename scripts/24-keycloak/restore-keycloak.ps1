# =============================================================================
# restore-keycloak.ps1 - Restore Keycloak's database from a dump made by backup-keycloak, then restart Keycloak.
#
# Category  : 24-keycloak (Keycloak (installation and operation))
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\restore-keycloak.ps1 --help   (or restore-keycloak.bat /?)
#
# Generated from registry/24-keycloak.yaml by tools/generate.py.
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
  restore-keycloak  (version 1.0.0, category 24-keycloak)

PURPOSE
  Restore Keycloak's database from a dump made by backup-keycloak, then
  restart Keycloak.

SIMPLE EXPLANATION
  Keycloak is like the employee identification office: it checks who you are
  once and hands out the badges every department trusts. This script puts
  saved Keycloak servers back into the cluster. Existing ones can be
  overwritten, so it asks first.

WHEN TO USE
  - Something was lost or broken and you have a backup.

USAGE
  Linux/macOS   ./restore-keycloak.sh --backup-file VALUE [OPTIONS]
  Windows       restore-keycloak.bat --backup-file VALUE [OPTIONS]
  PowerShell    .\restore-keycloak.ps1 --backup-file VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --backup-file VALUE   Database dump to restore (from backup-keycloak or
                        backup-postgresql)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        KEYCLOAK_NAMESPACE)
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
    ./restore-keycloak.sh --backup-file ./backups/keycloak/keycloak-20261228T101500Z.dump
    ./restore-keycloak.sh --backup-file ./backups/keycloak/keycloak-20261228T101500Z.dump --yes
  Windows
    restore-keycloak.bat --backup-file .\backups/keycloak/keycloak-20261228T101500Z.dump
    restore-keycloak.bat --backup-file .\backups/keycloak/keycloak-20261228T101500Z.dump --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: restore-postgresql --database keycloak --backup-file <backup-file> --yes
  toolkit script: restart-keycloak --namespace <ns>

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: Keycloak is unavailable from the start of the restore
  until the restart has finished..
  Administrator permissions: not required.
  Restore only into the SAME Keycloak version the backup was taken from. A
  newer server migrates the tables on start; an older one cannot read newer
  tables.
  Client secrets and user passwords return to their old values: Kubernetes
  Secrets that were rotated after the backup no longer match
  (rotate-keycloak-client-secret).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.

RELATED SCRIPTS
  backup-keycloak, restore-postgresql, restart-keycloak, get-keycloak-status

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
  docs/19-Keycloak-Installation.md
  https://www.keycloak.org/server/configuration-production
  https://www.keycloak.org/server/hostname
  https://www.keycloak.org/server/reverseproxy
  https://www.keycloak.org/observability/health
============================================================
'@
Initialize-Tk @{ Name = 'restore-keycloak'; Purpose = 'Restore Keycloak''s database from a dump made by backup-keycloak, then restart Keycloak.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'backup-file' 'value' '' 'file' 1 'Database dump to restore (from backup-keycloak or backup-postgresql)'
Add-TkArg 'namespace' 'value' '@CFG:KEYCLOAK_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value KEYCLOAK_NAMESPACE)'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    Invoke-TkConfirmName @('keycloak', 'Restoring REPLACES the whole Keycloak database: every realm, user, client and session returns to the state of the backup.')
    $Opt['yes'] = 'true'
    Invoke-TkCall @('restore-postgresql', '--database', 'keycloak', '--backup-file', "$($Opt['backup-file'])", '--yes')
    Invoke-TkCall @('restart-keycloak', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkNote @('Restored. Verify: get-keycloak-status, list-keycloak-realms, then a real sign-in.')
}

Start-Tk { Invoke-Main }
