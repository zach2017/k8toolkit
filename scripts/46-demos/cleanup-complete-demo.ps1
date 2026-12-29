# =============================================================================
# cleanup-complete-demo.ps1 - Remove what the complete demonstration installed - by default only in the demonstration namespace.
#
# Category  : 46-demos (Demonstrations)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\cleanup-complete-demo.ps1 --help   (or cleanup-complete-demo.bat /?)
#
# Generated from registry/46-demos.yaml by tools/generate.py.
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
  cleanup-complete-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Remove what the complete demonstration installed - by default only in the
  demonstration namespace.

SIMPLE EXPLANATION
  A demonstration is like a guided tour of the store for new employees: the
  same steps, in order, with someone explaining. This script removes only
  what a demonstration created.

WHEN TO USE
  - You are finished with a demonstration.

USAGE
  Linux/macOS   ./cleanup-complete-demo.sh [OPTIONS]
  Windows       cleanup-complete-demo.bat [OPTIONS]
  PowerShell    .\cleanup-complete-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --include-platform    Also remove the shared components the demonstration
                        installed itself (PostgreSQL, Istio, Keycloak, KEDA,
                        monitoring)
  --delete-namespace    Also delete the demonstration namespace, if the
                        toolkit created it
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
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
    ./cleanup-complete-demo.sh --namespace demo --dry-run
    ./cleanup-complete-demo.sh --namespace demo
    ./cleanup-complete-demo.sh --namespace demo --include-platform --delete-namespace
  Windows
    cleanup-complete-demo.bat --namespace demo --dry-run
    cleanup-complete-demo.bat --namespace demo
    cleanup-complete-demo.bat --namespace demo --include-platform --delete-namespace

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  toolkit script: cleanup-demo --namespace <ns> --demo complete [--include-platform]
  [--delete-namespace] [--yes] [--dry-run]

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: The demonstration stops. With --include-platform the
  service mesh, Keycloak, PostgreSQL, KEDA and monitoring installed by the
  demonstration are removed as well..
  Administrator permissions: not required.
  Only releases recorded for the demonstration 'complete' and objects
  labelled by the toolkit are removed. Components that existed before are
  not in the inventory and stay.
  Every shared component asks for its own confirmation unless --yes is
  given.
  PersistentVolumeClaims (the Keycloak database) and Secrets are kept;
  delete them yourself when the data is no longer needed.
  The other demonstrations are removed with cleanup-demo --demo NAME (basic,
  istio, keycloak, sso, mtls, keda, monitoring).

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
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  cleanup-demo, get-deployment-inventory, cleanup-demo-hosts,
  run-complete-demo, delete-namespace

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
  docs/45-Hands-On-Labs.md
  https://kubernetes.io/docs/concepts/overview/
  https://istio.io/latest/docs/setup/getting-started/
  https://www.keycloak.org/getting-started/getting-started-kube
============================================================
'@
Initialize-Tk @{ Name = 'cleanup-complete-demo'; Purpose = 'Remove what the complete demonstration installed - by default only in the demonstration namespace.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'include-platform' 'flag' '' '' 0 'Also remove the shared components the demonstration installed itself (PostgreSQL, Istio, Keycloak, KEDA, monitoring)'
Add-TkArg 'delete-namespace' 'flag' '' '' 0 'Also delete the demonstration namespace, if the toolkit created it'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $a = @('cleanup-demo', '--namespace', "$(Get-TkVal 'NS')", '--demo', 'complete')
    if ($Opt['include-platform']) { $a += '--include-platform' }
    if ($Opt['delete-namespace']) { $a += '--delete-namespace' }
    if ($Opt['yes']) { $a += '--yes' }
    if ($Opt['dry-run']) { $a += '--dry-run' }
    Invoke-TkCall $a
    Remove-Item -LiteralPath ([IO.Path]::Combine($global:TkRoot, 'output', 'state', ('complete.' + ((Get-TkContextName) -replace '[^A-Za-z0-9._-]', '_') + '.state'))) -Force -ErrorAction SilentlyContinue
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @('The step record of run-complete-demo was reset: the next run starts at step 1.')
        Invoke-TkNote @('Local files are kept: certificates/, output/, reports/, backups/. Host names: cleanup-demo-hosts.')
    }
}

Start-Tk { Invoke-Main }
