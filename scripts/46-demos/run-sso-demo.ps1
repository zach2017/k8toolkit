# =============================================================================
# run-sso-demo.ps1 - Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : .\run-sso-demo.ps1 --help   (or run-sso-demo.bat /?)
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
  run-sso-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Build and deploy the Java applications with single sign-on and test the
  sign-in (needs Keycloak; run-keycloak-demo provides it).

SIMPLE EXPLANATION
  Now the school opens: every classroom (application) accepts the hall
  passes of the front office. One pass is enough for all rooms - that is
  single sign-on.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-sso-demo.sh [OPTIONS]
  Windows       run-sso-demo.bat [OPTIONS]
  PowerShell    .\run-sso-demo.ps1 [OPTIONS]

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
    ./run-sso-demo.sh --namespace demo --profile kind --dry-run
    ./run-sso-demo.sh --namespace demo --profile kind
    ./run-sso-demo.sh --namespace demo --profile aks --registry myregistry --skip-build
  Windows
    run-sso-demo.bat --namespace demo --profile kind --dry-run
    run-sso-demo.bat --namespace demo --profile kind
    run-sso-demo.bat --namespace demo --profile aks --registry myregistry --skip-build

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get statefulset keycloak --namespace=<keycloak_namespace> -o name
  step sso: configure-sso --namespace <ns>
  step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>
  step push-<_>: push-java-docker-image --name <_> --tag <tag>
  step load-<_>: load-java-image-kind --name <_> --tag <tag>
  step deploy-java-home: deploy-java-home --namespace <ns> --tag <tag>
  step deploy-java-api-server: deploy-java-api-server --namespace <ns> --tag <tag>
  step deploy-java-web-client: deploy-java-web-client --namespace <ns> --tag <tag>
  step deploy-java-admin: deploy-java-admin --namespace <ns> --tag <tag>
  step deploy-java-service-client: deploy-java-service-client --namespace <ns> --tag <tag>
  step test-pod: deploy-curl-test-pod --namespace <ns>
  step test-api: test-java-api --namespace <ns>
  step test-machine: test-client-credentials --namespace <ns>
  step test-sso: test-sso-login --namespace <ns>
  ... and 1 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  --dry-run passes through every step: nothing is changed.
  Passwords, client secrets and private keys are generated in the cluster or
  on this computer and never printed. See export-demo-user-credentials for
  the passwords of the demonstration users.
  Inside a mesh with STRICT mutual TLS the tests need a test pod with a
  sidecar: run the test scripts with --from-pod tk-mesh-test
  (deploy-mesh-test-pod).

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list statefulset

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
  run-keycloak-demo, run-complete-demo, configure-sso, test-sso-login,
  test-role-access, generate-sso-report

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
Initialize-Tk @{ Name = 'run-sso-demo'; Purpose = 'Build and deploy the Java applications with single sign-on and test the sign-in (needs Keycloak; run-keycloak-demo provides it).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'tag' 'value' '1.0.0' 'name' 0 'Image tag of the Java applications'
Add-TkArg 'build-mode' 'value' 'docker' 'enum:docker,host' 0 'Where the applications are compiled: inside Docker (needs only Docker) or on this computer (needs a JDK 25)'
Add-TkArg 'skip-build' 'flag' '' '' 0 'Do not build images (they exist already with this tag)'
Add-TkArg 'registry' 'value' '@CFG:AZURE_CONTAINER_REGISTRY' 'str' 0 'Container registry to push to, for example myregistry (Azure) or registry.example.com. Without it images are loaded into Kind or used locally'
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
    if (-not (Test-TkOk @('k', 'get', 'statefulset', 'keycloak', "--namespace=$(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE')", '-o', 'name'))) {
        Invoke-TkFail @('6', "Keycloak is not installed in namespace $(Get-TkVal 'CFG.KEYCLOAK_NAMESPACE'). Run run-keycloak-demo first.")
    }
    Invoke-TkStepsBegin @('sso')
    Invoke-TkStep @('sso', 'Client secrets, user passwords and the realm', 'configure-sso', '--namespace', "$(Get-TkVal 'NS')")
    $Opt['apps'] = 'java-home java-api-server java-web-client java-admin java-service-client'
    $global:TkOpt['apps'] = ([string]$global:TkOpt['apps']).Replace(' ', "`n")
    if (-not $Opt['skip-build']) {
        foreach ($i in (Get-TkItems $Opt['apps'])) {
            $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }
            Invoke-TkStep @("build-$($i)", "Build the image of $($i)", 'build-java-docker-image', '--name', "$($i)", '--tag', "$($Opt['tag'])", '--build-mode', "$($Opt['build-mode'])")
            if ($Opt['registry']) {
                Invoke-TkStep @("push-$($i)", "Push the image of $($i)", 'push-java-docker-image', '--name', "$($i)", '--tag', "$($Opt['tag'])")
            } elseif ("$($Opt['plat'])" -ceq 'kind') {
                Invoke-TkStep @("load-$($i)", "Load the image of $($i) into Kind", 'load-java-image-kind', '--name', "$($i)", '--tag', "$($Opt['tag'])")
            }
        }
    }
    Invoke-TkStep @('deploy-java-home', 'Deploy java-home', 'deploy-java-home', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('deploy-java-api-server', 'Deploy java-api-server', 'deploy-java-api-server', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('deploy-java-web-client', 'Deploy java-web-client', 'deploy-java-web-client', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('deploy-java-admin', 'Deploy java-admin', 'deploy-java-admin', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('deploy-java-service-client', 'Deploy java-service-client', 'deploy-java-service-client', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('test-pod', 'Create the test pod', 'deploy-curl-test-pod', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('test-api', 'Test the API', 'test-java-api', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('test-machine', 'Test the sign-in of a program', 'test-client-credentials', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('test-sso', 'Test the sign-in of a user', 'test-sso-login', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('test-roles', 'Test the role table', 'test-role-access', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStepsEnd @()
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Try it in a browser: https://$(Get-TkVal 'CFG.HOME_HOST') -> Sign in (needs the gateway: run-istio-demo, and the host names: configure-demo-hosts).")
    }
}

Start-Tk { Invoke-Main }
