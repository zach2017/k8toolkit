# =============================================================================
# delete-java-application.ps1 - Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount).
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : DESTRUCTIVE (asks for confirmation)
# Help      : .\delete-java-application.ps1 --help   (or delete-java-application.bat /?)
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
  delete-java-application  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Remove one application from the cluster (its Helm release with Deployment,
  Service and ServiceAccount).

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script removes
  Java applications after asking for confirmation.

WHEN TO USE
  - The Java application is no longer needed.

USAGE
  Linux/macOS   ./delete-java-application.sh --name VALUE [OPTIONS]
  Windows       delete-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\delete-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --yes                 Confirm an authorized change without prompting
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
    ./delete-java-application.sh --namespace demo --name java-mtls-client --dry-run
    ./delete-java-application.sh --namespace demo --name java-mtls-client
    ./delete-java-application.sh --namespace demo --name java-mtls-client --yes
  Windows
    delete-java-application.bat --namespace demo --name java-mtls-client --dry-run
    delete-java-application.bat --namespace demo --name java-mtls-client
    delete-java-application.bat --namespace demo --name java-mtls-client --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <name> --namespace=<ns>
  helm uninstall <name> --namespace <ns> --wait

SAFETY
  DESTRUCTIVE operation. It removes or replaces resources and asks for
  confirmation (--yes to pre-authorize).
  Changes cluster resources: yes.
  Possible downtime: The application stops and its address stops answering..
  Administrator permissions: not required.
  Only the Helm release of this application is removed. Keycloak clients,
  Secrets, routes (istio-routing) and security policies are separate and
  stay.
  The applications keep no data in the cluster, so nothing is lost; the
  products of java-api-server live in memory and start from the three
  samples again.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  delete on everything the release created; delete secrets (Helm release
  records)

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
  - User cancellation (exit 18): the confirmation was answered with "no".

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Run check-helm-errors and get-helm-release-history for failed releases.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  deploy-java-api-server, uninstall-helm-release, cleanup-demo,
  delete-secret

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
Initialize-Tk @{ Name = 'delete-java-application'; Purpose = 'Remove one application from the cluster (its Helm release with Deployment, Service and ServiceAccount).'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('h', 'status', "$($Opt['name'])", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkNote @("$($Opt['name']) is not deployed in namespace $(Get-TkVal 'NS'). Nothing to remove.")
    } else {
        Invoke-TkHelmUninstall @("$($Opt['name'])", "$(Get-TkVal 'NS')")
        if (-not $Opt['dry-run']) {
            Invoke-TkNote @('Kept on purpose: the Secrets the application used (client secret, certificates). Remove them with delete-secret when they are no longer needed.')
        }
    }
}

Start-Tk { Invoke-Main }
