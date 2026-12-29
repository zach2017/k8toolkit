# =============================================================================
# rollback-java-application.ps1 - Return one application to an earlier Helm revision (by default the previous one).
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : CHANGE (modifies resources)
# Help      : .\rollback-java-application.ps1 --help   (or rollback-java-application.bat /?)
#
# Generated from registry/30-java-deploy.yaml by tools/generate.py.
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
  rollback-java-application  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Return one application to an earlier Helm revision (by default the
  previous one).

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script goes back
  to an earlier version of the Java applications.

WHEN TO USE
  - A new version misbehaves.

USAGE
  Linux/macOS   ./rollback-java-application.sh --name VALUE [OPTIONS]
  Windows       rollback-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\rollback-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --to-revision VALUE   Revision to return to (default: the previous one;
                        see get-helm-release-history)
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
    ./rollback-java-application.sh --namespace demo --name java-api-server --dry-run
    ./rollback-java-application.sh --namespace demo --name java-api-server
    ./rollback-java-application.sh --namespace demo --name java-api-server --to-revision 3
  Windows
    rollback-java-application.bat --namespace demo --name java-api-server --dry-run
    rollback-java-application.bat --namespace demo --name java-api-server
    rollback-java-application.bat --namespace demo --name java-api-server --to-revision 3

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <name> --namespace=<ns>
  helm history <name> --namespace=<ns> --max=2 -o yaml
  toolkit script: rollback-helm-release --release <name> --namespace <ns>
  [--to-revision=<to-revision>] [--yes] [--dry-run]

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: Like an upgrade: none with two or more replicas..
  Administrator permissions: not required.
  A rollback returns the image tag and every chart value of that revision.
  Data in Keycloak or PostgreSQL is not touched.
  The rollback itself becomes a new revision, so it can be undone the same
  way.
  --dry-run asks Helm what it would do; nothing is changed.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): helm, kubectl not found on PATH.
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
  rollback-helm-release, get-helm-release-history, upgrade-java-application,
  get-java-application-status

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
  docs/23-Java25-Spring-Boot.md
  https://helm.sh/docs/helm/helm_upgrade/
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://docs.spring.io/spring-boot/reference/actuator/endpoints.html
============================================================
'@
Initialize-Tk @{ Name = 'rollback-java-application'; Purpose = 'Return one application to an earlier Helm revision (by default the previous one).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'to-revision' 'value' '' 'posint' 0 'Revision to return to (default: the previous one; see get-helm-release-history)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$($Opt['name'])", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkFail @('6', "$($Opt['name']) is not deployed in namespace $(Get-TkVal 'NS').")
    }
    $Opt['revisions'] = Get-TkValueTry @('count', 'grep', 'revision:', 'h', 'history', "$($Opt['name'])", "--namespace=$(Get-TkVal 'NS')", '--max=2', '-o', 'yaml')
    if ((-not $Opt['to-revision']) -and ("$($Opt['revisions'])" -ceq '1')) {
        Invoke-TkFail @('6', "$($Opt['name']) has only one revision, so there is nothing earlier to return to. (A release gets a new revision with every upgrade.)")
    }
    $a = @('rollback-helm-release', '--release', "$($Opt['name'])", '--namespace', "$(Get-TkVal 'NS')")
    if ($Opt['to-revision']) { $a += "--to-revision=$($Opt['to-revision'])" }
    if ($Opt['yes']) { $a += '--yes' }
    if ($Opt['dry-run']) { $a += '--dry-run' }
    Invoke-TkCall $a
}

Start-Tk { Invoke-Main }
