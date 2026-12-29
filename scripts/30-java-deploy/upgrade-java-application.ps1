# =============================================================================
# upgrade-java-application.ps1 - Change the image tag (or the number of pods) of a deployed application and keep all its other settings.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : CHANGE (modifies resources)
# Help      : .\upgrade-java-application.ps1 --help   (or upgrade-java-application.bat /?)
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
  upgrade-java-application  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Change the image tag (or the number of pods) of a deployed application and
  keep all its other settings.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script moves the
  Java applications to the pinned version with Helm.

WHEN TO USE
  - A newer pinned version or new settings must be rolled out.

USAGE
  Linux/macOS   ./upgrade-java-application.sh --name VALUE [OPTIONS]
  Windows       upgrade-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\upgrade-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --tag VALUE           New image tag
  --image VALUE         New image repository
  --replicas VALUE      New number of pods
  --no-wait             Return right away instead of waiting for readiness
  --rollback-on-failure Undo the release automatically when the install or
                        upgrade fails
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
  --values VALUE        Helm values file (repeatable)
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
    ./upgrade-java-application.sh --namespace demo --name java-api-server --tag 1.0.1 --dry-run
    ./upgrade-java-application.sh --namespace demo --name java-api-server --tag 1.0.1
    ./upgrade-java-application.sh --namespace demo --name java-api-server --replicas 3
  Windows
    upgrade-java-application.bat --namespace demo --name java-api-server --tag 1.0.1 --dry-run
    upgrade-java-application.bat --namespace demo --name java-api-server --tag 1.0.1
    upgrade-java-application.bat --namespace demo --name java-api-server --replicas 3

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm status <name> --namespace=<ns>
  helm upgrade --install <name> <root>/helm/java-application --namespace <ns> [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None with two or more replicas (rolling update). With
  one replica the application is unreachable for a few seconds while the new
  pod starts.
  Administrator permissions: not required.
  All other values of the release are kept (helm upgrade --reuse-values). To
  change settings that the deploy script sets, run deploy-NAME again.
  The new image must be reachable for the cluster (load-java-image-kind or
  push-java-docker-image).
  Do not set --replicas for an application that an HPA or a KEDA
  ScaledObject scales: the autoscaler decides.

REQUIRED DEPENDENCIES
  helm, kubectl

REQUIRED PERMISSIONS
  everything the chart creates (namespace admin; cluster-admin when it
  installs CRDs or cluster roles)
  get, create, update secrets (Helm release records)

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
  upgrade-image, deploy-java-api-server, rollback-java-application,
  get-java-application-status, check-scaling-target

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
Initialize-Tk @{ Name = 'upgrade-java-application'; Purpose = 'Change the image tag (or the number of pods) of a deployed application and keep all its other settings.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'tag' 'value' '' 'name' 0 'New image tag'
Add-TkArg 'image' 'value' '' 'str' 0 'New image repository'
Add-TkArg 'replicas' 'value' '' 'posint' 0 'New number of pods'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'rollback-on-failure' 'flag' '' '' 0 'Undo the release automatically when the install or upgrade fails'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'values' 'multi' '' 'file' 0 'Helm values file (repeatable)'
Add-TkArg 'chart-version' 'value' '' 'version' 0 'Helm chart version (default: pinned in config/versions.yaml)'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Give a fixed tag such as 1.0.1.')
    }
    if ((-not $Opt['tag']) -and (-not $Opt['image']) -and (-not $Opt['replicas'])) {
        Invoke-TkFail @('2', 'Nothing to change: give --tag, --image or --replicas.')
    }
    if (-not (Test-TkOk @('h', 'status', "$($Opt['name'])", "--namespace=$(Get-TkVal 'NS')"))) {
        Invoke-TkFail @('6', "$($Opt['name']) is not deployed in namespace $(Get-TkVal 'NS'). Install it with deploy-$($Opt['name']) --tag 1.0.0.")
    }
    $a = @("$($Opt['name'])", "$(Get-TkVal 'ROOT')/helm/java-application", "$(Get-TkVal 'NS')", '', '--reuse-values')
    if ($Opt['tag']) { $a += "--set=image.tag=$($Opt['tag'])" }
    if ($Opt['image']) { $a += "--set=image.repository=$($Opt['image'])" }
    if ($Opt['replicas']) { $a += "--set=replicaCount=$($Opt['replicas'])" }
    Invoke-TkHelmInstall $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Upgraded $($Opt['name']). Undo with rollback-java-application --name $($Opt['name']) --namespace $(Get-TkVal 'NS').")
        $Opt['listed'] = Get-TkValueTry @('fn', 'tk_images_get', "$($Opt['name'])", 'current')
        if (($Opt['tag']) -and ($Opt['listed']) -and ("$($Opt['listed'])" -cne "$($Opt['tag'])")) {
            Invoke-TkNote @("The image list still says version $($Opt['listed']) for $($Opt['name']). Record what runs now: set-image-version --name $($Opt['name']) --tag $($Opt['tag'])")
        }
    }
}

Start-Tk { Invoke-Main }
