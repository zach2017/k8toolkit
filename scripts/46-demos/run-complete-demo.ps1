# =============================================================================
# run-complete-demo.ps1 - Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring.
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : .\run-complete-demo.ps1 --help   (or run-complete-demo.bat /?)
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
  run-complete-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Run the complete demonstration in 36 steps - cluster checks, PostgreSQL,
  Istio, Keycloak, the Java applications, security, and optionally mutual
  TLS, KEDA and monitoring.

SIMPLE EXPLANATION
  Opening a whole shopping centre in one day: check the building, lay the
  cables, hire the guards, open the front office, stock the shops, switch on
  the cameras - in the right order, with a checklist. If something goes
  wrong at step 23, you fix it and continue at step 23, not at the
  beginning.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-complete-demo.sh [OPTIONS]
  Windows       run-complete-demo.bat [OPTIONS]
  PowerShell    .\run-complete-demo.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --tag VALUE           Image tag of the Java applications [default: 1.0.0]
  --build-mode VALUE    Where the applications are compiled: inside Docker
                        (needs only Docker) or on this computer (needs a JDK
                        25) [default: docker]
  --skip-build          Do not build images (they exist already with this
                        tag)
  --registry VALUE      Container registry to push to, for example
                        myregistry (Azure) or registry.example.com. Without
                        it images are loaded into Kind or used locally
                        [default: profile AZURE_CONTAINER_REGISTRY]
  --with-mtls           Also switch on mutual TLS (mesh and Java
                        applications)
  --with-keda           Also install KEDA and the autoscaling demonstration
  --with-monitoring     Also install Prometheus, Grafana and the dashboards
  --resource-group VALUE
                        AKS: resource group of the cluster (only used to
                        show and check the cluster) [default: profile
                        AZURE_RESOURCE_GROUP]
  --cluster VALUE       AKS: name of the cluster (only used to show and
                        check the cluster) [default: profile CLUSTER_NAME]
  --start-at VALUE      Begin at this step id
  --stop-after VALUE    Stop after this step id
  --skip VALUE          Comma-separated step ids to skip
  --resume              Skip steps that already completed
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
    ./run-complete-demo.sh --profile kind --namespace demo --dry-run
    ./run-complete-demo.sh --profile kind --namespace demo --with-monitoring --with-keda --with-mtls
    ./run-complete-demo.sh --profile aks --resource-group rg-demo --cluster aks-demo --registry myregistry --with-monitoring
    ./run-complete-demo.sh --profile kind --namespace demo --resume
    ./run-complete-demo.sh --profile kind --namespace demo --start-at 21-deploy-java-home --stop-after 24-connectivity
  Windows
    run-complete-demo.bat --profile kind --namespace demo --dry-run
    run-complete-demo.bat --profile kind --namespace demo --with-monitoring --with-keda --with-mtls
    run-complete-demo.bat --profile aks --resource-group rg-demo --cluster aks-demo --registry myregistry --with-monitoring
    run-complete-demo.bat --profile kind --namespace demo --resume
    run-complete-demo.bat --profile kind --namespace demo --start-at 21-deploy-java-home --stop-after 24-connectivity

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step 01-prerequisites: check-prerequisites --for core
  step 02-context: check-cluster-connectivity
  step 03-cluster: get-cluster-info
  step 03-aks: get-aks-cluster-status --resource-group <resource-group> --cluster <cluster>
  step 04-resources: get-cluster-capacity
  step 05-detect: get-optional-components
  step 06-ns-apps: create-namespace --namespace <ns>
  step 06-ns-database: create-namespace --namespace <postgres_namespace>
  step 06-ns-identity: create-namespace --namespace <keycloak_namespace>
  step 07-db-secret: create-postgresql-secret
  kubectl get statefulset postgresql --namespace=<postgres_namespace> -o name
  step 07-postgresql: install-postgresql
  kubectl get namespace aks-istio-system -o name
  kubectl get deployment istiod --namespace=<istio_namespace> -o name
  ... and 43 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None for existing workloads: only the demonstration's
  own namespaces and releases are touched. With --with-mtls the namespace
  ends in STRICT mutual TLS; callers without a sidecar are then refused..
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  Components that are already installed are reused and not recorded as part
  of the demonstration; cleanup-demo will not remove them.
  --dry-run passes through every step: nothing is changed.
  Passwords, client secrets and private keys are generated in the cluster or
  on this computer and never printed. See export-demo-user-credentials for
  the passwords of the demonstration users.
  On a cloud cluster the load balancer, the volumes and pushed images may
  cost money. cleanup-complete-demo removes what the demonstration created.
  The script never changes the kubeconfig context. Select the cluster first
  (use-context, or get-aks-credentials for AKS); --resource-group and
  --cluster only display and check it.
  Without --registry the images are loaded into Kind (profile kind) or
  expected to be available to the cluster already.
  A typical first run on a laptop takes 20 to 40 minutes; most of it is
  downloading images and building the applications.
  Every Helm release the demonstration installs is noted in output/inventory
  (get-deployment-inventory).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulset
  get, list namespace
  get, list deployment
  get, list deployments
  get, list customresourcedefinition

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
  verify-complete-demo, cleanup-complete-demo, get-deployment-inventory,
  configure-demo-hosts, export-demo-user-credentials, run-basic-demo,
  generate-full-platform-report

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
Initialize-Tk @{ Name = 'run-complete-demo'; Purpose = 'Run the complete demonstration in 36 steps - cluster checks, PostgreSQL, Istio, Keycloak, the Java applications, security, and optionally mutual TLS, KEDA and monitoring.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'tag' 'value' '1.0.0' 'name' 0 'Image tag of the Java applications'
Add-TkArg 'build-mode' 'value' 'docker' 'enum:docker,host' 0 'Where the applications are compiled: inside Docker (needs only Docker) or on this computer (needs a JDK 25)'
Add-TkArg 'skip-build' 'flag' '' '' 0 'Do not build images (they exist already with this tag)'
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'str' 0 'Container registry to push to, for example myregistry (Azure) or registry.example.com. Without it images are loaded into Kind or used locally'
Add-TkArg 'with-mtls' 'flag' '' '' 0 'Also switch on mutual TLS (mesh and Java applications)'
Add-TkArg 'with-keda' 'flag' '' '' 0 'Also install KEDA and the autoscaling demonstration'
Add-TkArg 'with-monitoring' 'flag' '' '' 0 'Also install Prometheus, Grafana and the dashboards'
Add-TkArg 'resource-group' 'value' '@CFG:AZURE_RESOURCE_GROUP' 'str' 0 'AKS: resource group of the cluster (only used to show and check the cluster)'
Add-TkArg 'cluster' 'value' '@CFG:CLUSTER_NAME' 'str' 0 'AKS: name of the cluster (only used to show and check the cluster)'
Add-TkArg 'start-at' 'value' '' 'name' 0 'Begin at this step id'
Add-TkArg 'stop-after' 'value' '' 'name' 0 'Stop after this step id'
Add-TkArg 'skip' 'value' '' 'str' 0 'Comma-separated step ids to skip'
Add-TkArg 'resume' 'flag' '' '' 0 'Skip steps that already completed'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['plat'] = "$(Get-TkVal 'CFG.PLATFORM')"
    if ($global:TkOpt['registry']) { $r = [string]$global:TkOpt['registry']; if ($r.Contains('.') -or $r.Contains(':')) { $env:TK_REGISTRY_HOST = $r } else { $env:TK_REGISTRY_HOST = "$r.azurecr.io" } }
    $Opt['dir'] = "$(Get-TkVal 'ROOT')/certificates"
    Invoke-TkStepsBegin @('complete')
    Invoke-TkStep @('01-prerequisites', '1. Validate prerequisites', 'check-prerequisites', '--for', 'core')
    Invoke-TkStep @('02-context', '2. Validate the Kubernetes context', 'check-cluster-connectivity')
    Invoke-TkStep @('03-cluster', '3. Display the target cluster', 'get-cluster-info')
    if (($Opt['resource-group']) -and ($Opt['cluster'])) {
        Invoke-TkStep @('03-aks', '3. Display the AKS cluster', 'get-aks-cluster-status', '--resource-group', "$($Opt['resource-group'])", '--cluster', "$($Opt['cluster'])")
    }
    Invoke-TkStep @('04-resources', '4. Validate available resources', 'get-cluster-capacity')
    Invoke-TkStep @('05-detect', '5. Detect existing components', 'get-optional-components')
    Invoke-TkStep @('06-ns-apps', "6. Create the namespace $(Get-TkVal 'NS')", 'create-namespace', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('06-ns-database', "6. Create the namespace $(Get-TkVal 'CFG.POSTGRES_NAMESPACE')", 'create-namespace', '--namespace', "$(Get-TkVal 'CFG.POSTGRES_NAMESPACE')")
    Invoke-TkStep @('06-ns-identity', "6. Create the namespace $(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", 'create-namespace', '--namespace', "$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')")
    Invoke-TkStep @('07-db-secret', '7. Generate the database passwords', 'create-postgresql-secret')
    if ((Test-TkOk @('k', 'get', 'statefulset', 'postgresql', "--namespace=$(Get-TkVal 'CFG.POSTGRES_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkNote @('7. PostgreSQL is already installed: reused.')
    } else {
        Invoke-TkStep @('07-postgresql', '7. Install PostgreSQL', 'install-postgresql')
    }
    if ((Test-TkOk @('k', 'get', 'namespace', 'aks-istio-system', '-o', 'name'))) {
        Invoke-TkNote @('8.-9. AKS manages Istio in this cluster: reused.')
    } elseif ((Test-TkOk @('k', 'get', 'deployment', 'istiod', "--namespace=$(Get-TkVal 'CFG.ISTIO_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkNote @('8.-9. Istio is already installed: reused.')
    } else {
        Invoke-TkStep @('08-istio-base', '8. Install the Istio base chart', 'install-istio-base')
        Invoke-TkStep @('09-istiod', '9. Install the Istio control plane', 'install-istiod')
    }
    $Opt['gateway'] = Get-TkValueTry @('k', 'get', 'deployments', "--namespace=$(Get-TkVal 'CFG.ISTIO_GATEWAY_NAMESPACE')", "--selector=$(Get-TkVal 'CFG.ISTIO_GATEWAY_SELECTOR')", '-o', 'name')
    if ($Opt['gateway']) {
        Invoke-TkNote @('10. An ingress gateway is already running: reused.')
    } else {
        Invoke-TkStep @('10-gateway', '10. Install the Istio ingress gateway', 'install-istio-gateway')
    }
    Invoke-TkStep @('11-injection', "11. Configure sidecar injection for $(Get-TkVal 'NS')", 'enable-sidecar-injection', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('12-admin-secret', '12. Generate the Keycloak administrator password', 'create-keycloak-admin-secret')
    if ((Test-TkOk @('k', 'get', 'statefulset', 'keycloak', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkNote @('12. Keycloak is already installed: reused.')
    } else {
        Invoke-TkStep @('12-keycloak', '12. Install Keycloak', 'install-keycloak')
    }
    Invoke-TkStep @('13-realm', '13.-16. Configure the realm: clients, roles, groups, users', 'configure-sso', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('16-validate', '16. Check roles, groups, clients and users', 'validate-keycloak-realm')
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])/ca.crt"))) {
        Invoke-TkStep @('17-ca', '17. Create the demonstration certificate authority', 'create-demo-ca', '--output-dir', "$($Opt['dir'])")
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])/gateway.key"))) {
        Invoke-TkStep @('17-gateway-cert', '17. Create the certificate of the gateway', 'create-server-certificate', '--name', 'gateway', '--output-dir', "$($Opt['dir'])", '--ca-dir', "$($Opt['dir'])", '--dns-name', "$(Get-TkVal 'CFG.HOME_HOST')", '--dns-name', "$(Get-TkVal 'CFG.APPLICATION_HOST')", '--dns-name', "$(Get-TkVal 'CFG.API_HOST')", '--dns-name', "$(Get-TkVal 'CFG.ADMIN_HOST')", '--dns-name', "$(Get-TkVal 'CFG.KEYCLOAK_HOST')", '--dns-name', "$(Get-TkVal 'CFG.GRAFANA_HOST')", '--dns-name', "$(Get-TkVal 'CFG.KIALI_HOST')")
    }
    $Opt['apps'] = 'java-home java-api-server java-web-client java-admin java-service-client'
    $global:TkOpt['apps'] = ([string]$global:TkOpt['apps']).Replace(' ', "`n")
    if ($Opt['skip-build']) {
        Invoke-TkNote @('18.-20. Building and publishing images is skipped (--skip-build).')
    } else {
        foreach ($i in (Get-TkItems $Opt['apps'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            Invoke-TkStep @("18-build-$($i)", "18.-19. Build $($i) and its image", 'build-java-docker-image', '--name', "$($i)", '--tag', "$($Opt['tag'])", '--build-mode', "$($Opt['build-mode'])")
            if ($Opt['registry']) {
                Invoke-TkStep @("20-push-$($i)", "20. Publish the image of $($i)", 'push-java-docker-image', '--name', "$($i)", '--tag', "$($Opt['tag'])")
            } elseif ("$($Opt['plat'])" -ceq 'kind') {
                Invoke-TkStep @("20-load-$($i)", "20. Load the image of $($i) into Kind", 'load-java-image-kind', '--name', "$($i)", '--tag', "$($Opt['tag'])")
            }
        }
    }
    Invoke-TkStep @('21-deploy-java-home', '21.-22. Deploy java-home (Deployment and Service)', 'deploy-java-home', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('21-deploy-java-api-server', '21.-22. Deploy java-api-server (Deployment and Service)', 'deploy-java-api-server', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('21-deploy-java-web-client', '21.-22. Deploy java-web-client (Deployment and Service)', 'deploy-java-web-client', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('21-deploy-java-admin', '21.-22. Deploy java-admin (Deployment and Service)', 'deploy-java-admin', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('21-deploy-java-service-client', '21.-22. Deploy java-service-client (Deployment and Service)', 'deploy-java-service-client', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('23-gateway-tls', '23. Store the gateway certificate as a Secret', 'create-gateway-tls-secret', '--cert-file', "$($Opt['dir'])/gateway-fullchain.crt", '--key-file', "$($Opt['dir'])/gateway.key")
    Invoke-TkStep @('23-gateway-config', '23. Create the Gateway', 'install-gateway-config')
    Invoke-TkStep @('23-routes', '23. Configure the Istio routes', 'install-istio-routing', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('24-test-pod', '24. Create a test pod with a sidecar', 'deploy-mesh-test-pod', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('24-connectivity', '24. Validate basic connectivity', 'test-java-api', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', 'tk-mesh-test')
    if ($Opt['with-mtls']) {
        Invoke-TkStep @('25-permissive', '25. Enable mutual TLS, stage 1 (PERMISSIVE)', 'enable-mtls-permissive', '--namespace', "$(Get-TkVal 'NS')")
        Invoke-TkStep @('25-strict', '25. Enable mutual TLS, stage 2 (STRICT)', 'install-istio-security', '--namespace', "$(Get-TkVal 'NS')", '--stage', 'mtls')
        Invoke-TkStep @('25-keycloak-keys', '25. Keep Keycloak''s key address reachable for istiod', 'allow-keycloak-jwks')
        Invoke-TkStep @('26-verify', '26. Verify encrypted communication', 'verify-mtls', '--namespace', "$(Get-TkVal 'NS')")
    } else {
        Invoke-TkNote @('25.-26. Mutual TLS is skipped (add --with-mtls).')
    }
    Invoke-TkStep @('27-jwt', '27. Configure JWT authentication in the mesh', 'install-istio-security', '--namespace', "$(Get-TkVal 'NS')", '--stage', 'jwt')
    Invoke-TkStep @('28-authorization', '28. Configure authorization policies', 'install-istio-security', '--namespace', "$(Get-TkVal 'NS')", '--stage', 'authorization')
    Invoke-TkStep @('29-sso', '29. Validate single sign-on', 'test-sso-login', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', 'tk-mesh-test')
    if ($Opt['with-keda']) {
        if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'scaledobjects.keda.sh', '-o', 'name'))) {
            Invoke-TkNote @('30. KEDA is already installed: reused.')
        } else {
            Invoke-TkStep @('30-keda', '30. Install KEDA', 'install-keda')
        }
        Invoke-TkStep @('31-scaling', '31. Deploy the autoscaling demonstration', 'install-keda-scaling', '--namespace', "$(Get-TkVal 'NS')")
    } else {
        Invoke-TkNote @('30.-31. KEDA is skipped (add --with-keda).')
    }
    if ($Opt['with-monitoring']) {
        if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'prometheuses.monitoring.coreos.com', '-o', 'name'))) {
            Invoke-TkNote @('32. A Prometheus operator is already installed: reused.')
        } else {
            Invoke-TkStep @('32-prometheus', '32. Install Prometheus and Grafana', 'install-prometheus')
        }
        Invoke-TkStep @('32-monitoring-config', '32. Install dashboards and alerts', 'install-monitoring-config')
    } else {
        Invoke-TkNote @('32. Monitoring is skipped (add --with-monitoring).')
    }
    Invoke-TkStep @('33-roles', '33. Functional test: the role table', 'test-role-access', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', 'tk-mesh-test')
    Invoke-TkStep @('33-machine', '33. Functional test: sign-in of a program', 'test-client-credentials', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', 'tk-mesh-test')
    Invoke-TkStep @('34-api', '34. Security test: the API refuses what it must refuse', 'test-api-authentication', '--namespace', "$(Get-TkVal 'NS')", '--from-pod', 'tk-mesh-test')
    Invoke-TkStep @('34-namespace', '34. Security test: pod settings of the namespace', 'check-namespace-security', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('35-report', '35. Generate the final report', 'generate-full-platform-report', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStepsEnd @()
    Invoke-TkNote @('36. Addresses (after configure-demo-hosts, and after trusting certificates/ca.crt in the browser):')
    Invoke-TkNote @("      Home            https://$(Get-TkVal 'CFG.HOME_HOST')")
    Invoke-TkNote @("      Web application https://$(Get-TkVal 'CFG.APPLICATION_HOST')")
    Invoke-TkNote @("      Administration  https://$(Get-TkVal 'CFG.ADMIN_HOST')")
    Invoke-TkNote @("      API             https://$(Get-TkVal 'CFG.API_HOST')/api/hello")
    Invoke-TkNote @("      Keycloak        https://$(Get-TkVal 'CFG.KEYCLOAK_HOST')")
    Invoke-TkNote @('    Next steps: configure-demo-hosts (host names), export-demo-user-credentials (passwords of the demonstration users),')
    Invoke-TkNote @('    verify-complete-demo (check everything again), get-deployment-inventory (what was installed), cleanup-complete-demo (remove it).')
}

Start-Tk { Invoke-Main }
