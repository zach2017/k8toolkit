# =============================================================================
# deploy-java-service-client.ps1 - Deploy java-service-client (the program that signs in with client credentials) with the toolkit's Helm chart, or upgrade it to another image tag.
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : CHANGE (modifies resources)
# Help      : .\deploy-java-service-client.ps1 --help   (or deploy-java-service-client.bat /?)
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
  deploy-java-service-client  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Deploy java-service-client (the program that signs in with client
  credentials) with the toolkit's Helm chart, or upgrade it to another image
  tag.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script installs
  or updates the application with Helm and waits until it is ready.

WHEN TO USE
  - First installation of java-service-client.
  - A new image tag was built (the same command upgrades the release).
  - The configuration profile changed.

USAGE
  Linux/macOS   ./deploy-java-service-client.sh [OPTIONS]
  Windows       deploy-java-service-client.bat [OPTIONS]
  PowerShell    .\deploy-java-service-client.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag to deploy (default: the version of
                        java-service-client in the image list,
                        config/images.yaml)
  --image VALUE         Image repository (default:
                        REGISTRY_HOST/java-service-client from the
                        configuration, or just java-service-client)
  --replicas VALUE      Number of pods (default: the chart value for the
                        profile)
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
    ./deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind --dry-run
    ./deploy-java-service-client.sh --namespace demo --tag 1.0.0 --profile kind
    ./deploy-java-service-client.sh --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --replicas 2 --profile aks
    ./deploy-java-service-client.sh --namespace demo --profile kind
  Windows
    deploy-java-service-client.bat --namespace demo --tag 1.0.0 --profile kind --dry-run
    deploy-java-service-client.bat --namespace demo --tag 1.0.0 --profile kind
    deploy-java-service-client.bat --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --replicas 2 --profile aks
    deploy-java-service-client.bat --namespace demo --profile kind

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  helm upgrade --install java-service-client <root>/helm/java-application --namespace <ns>
  [--version ] --wait

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Needs: Keycloak with the realm, the Secret java-service-client-oidc
  (create-keycloak-client-secret) and java-api-server.
  The image must be reachable for the cluster: on Kind run
  load-java-image-kind first; with a registry run push-java-docker-image.
  Running it again is safe: Helm upgrades the release in place (a rolling
  update, no downtime with two or more replicas).
  Without --tag the version of the image list is deployed (list-images shows
  it). For a new version of a running application prefer upgrade-image: it
  tests the new version first and moves the requests step by step.
  --dry-run lets Helm render the chart and the API server check it; nothing
  is changed.
  More Helm values: --values FILE (repeatable). The values this script sets
  win over the files of the profile; your --values files are applied after
  the profile file.
  The pod runs as a non-root user with a read-only file system; settings are
  documented in applications/java-service-client/README.md.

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
  build-java-docker-image, load-java-image-kind, push-java-docker-image,
  get-java-application-status, get-java-application-logs, upgrade-image,
  upgrade-java-application, delete-java-application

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
Initialize-Tk @{ Name = 'deploy-java-service-client'; Purpose = 'Deploy java-service-client (the program that signs in with client credentials) with the toolkit''s Helm chart, or upgrade it to another image tag.'; Deps = 'helm kubectl' } $TkHelp
Add-TkArg 'tag' 'value' '' 'name' 0 'Image tag to deploy (default: the version of java-service-client in the image list, config/images.yaml)'
Add-TkArg 'image' 'value' '' 'str' 0 'Image repository (default: REGISTRY_HOST/java-service-client from the configuration, or just java-service-client)'
Add-TkArg 'replicas' 'value' '' 'posint' 0 'Number of pods (default: the chart value for the profile)'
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
    $Opt['listed'] = Get-TkValueTry @('fn', 'tk_images_get', 'java-service-client', 'current')
    if (-not $Opt['tag']) {
        $Opt['tag'] = "$($Opt['listed'])"
    }
    if (-not $Opt['tag']) {
        Invoke-TkFail @('2', 'No version to deploy: give --tag, or write the version into the image list (set-image-version --name java-service-client --tag 1.0.0).')
    }
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkFail @('2', 'The tag ''latest'' is not a version. Deploy a fixed tag such as 1.0.0, so that you always know which build is running.')
    }
    Invoke-TkNeedSecret @('java-service-client-oidc', 'It holds the client secret. Create it BEFORE the realm is installed: create-keycloak-client-secret --client java-service-client')
    $Opt['repo'] = Get-TkValue @('fn', 'tk_java_image', 'java-service-client', "$($Opt['image'])")
    $Opt['sp'] = Get-TkValue @('fn', 'tk_spring_profile')
    $Opt['issuer'] = "https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')/realms/$(Get-TkVal 'CFG.KEYCLOAK_REALM')"
    $Opt['internal'] = "http://keycloak.$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):8080/realms/$(Get-TkVal 'CFG.KEYCLOAK_REALM')"
    $Opt['pv'] = "$(Get-TkVal 'ROOT')/helm/java-application/values-$(Get-TkVal 'CFG.PLATFORM').yaml"
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['pv'])"))) {
        $Opt['pv'] = ''
    }
    $a = @('java-service-client', "$(Get-TkVal 'ROOT')/helm/java-application", "$(Get-TkVal 'NS')", '')
    if ($Opt['pv']) { $a += "--values=$($Opt['pv'])" }
    $a += "--set=image.repository=$($Opt['repo'])"
    $a += "--set=image.tag=$($Opt['tag'])"
    $a += "--set=image.pullPolicy=$(Get-TkVal 'CFG.IMAGE_PULL_POLICY')"
    $a += "--set=springProfiles=$($Opt['sp'])"
    if ($Opt['replicas']) { $a += "--set=replicaCount=$($Opt['replicas'])" }
    $a += '--set=oidc.enabled=true'
    $a += '--set=oidc.mode=service-client'
    $a += "--set=oidc.issuerUri=$($Opt['issuer'])"
    $a += "--set=oidc.internalIssuerUri=$($Opt['internal'])"
    $a += '--set=oidc.clientId=java-service-client'
    $a += '--set=oidc.existingSecret=java-service-client-oidc'
    $a += '--set=oidc.scopes='
    $a += '--set=apiBaseUrl=http://java-api-server:8080'
    Invoke-TkHelmInstall $a
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Deployed java-service-client with the image $($Opt['repo']):$($Opt['tag']). Check it: get-java-application-status --name java-service-client --namespace $(Get-TkVal 'NS'); then test-client-credentials --namespace $(Get-TkVal 'NS').")
        if (($Opt['listed']) -and ("$($Opt['listed'])" -cne "$($Opt['tag'])")) {
            Invoke-TkNote @("The image list still says version $($Opt['listed']) for java-service-client. Record what runs now: set-image-version --name java-service-client --tag $($Opt['tag'])")
        }
    }
}

Start-Tk { Invoke-Main }
