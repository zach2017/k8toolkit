# =============================================================================
# run-basic-demo.ps1 - Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page.
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : .\run-basic-demo.ps1 --help   (or run-basic-demo.bat /?)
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
  run-basic-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Run the smallest demonstration - check the cluster, create the namespace
  and deploy the public home page.

SIMPLE EXPLANATION
  The smallest possible shop: one counter, one sign above the door. If this
  works, the building (the cluster), the delivery of goods (images) and the
  shop window (the Service) are all in order. Everything else builds on it.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-basic-demo.sh [OPTIONS]
  Windows       run-basic-demo.bat [OPTIONS]
  PowerShell    .\run-basic-demo.ps1 [OPTIONS]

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
    ./run-basic-demo.sh --namespace demo --profile kind --dry-run
    ./run-basic-demo.sh --namespace demo --profile kind
    ./run-basic-demo.sh --namespace demo --profile aks --registry myregistry
  Windows
    run-basic-demo.bat --namespace demo --profile kind --dry-run
    run-basic-demo.bat --namespace demo --profile kind
    run-basic-demo.bat --namespace demo --profile aks --registry myregistry

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  step prerequisites: check-prerequisites --for core
  step context: check-cluster-connectivity
  step cluster: get-cluster-info
  step namespace: create-namespace --namespace <ns>
  step build-home: build-java-docker-image --name java-home --tag <tag> --build-mode <build-mode>
  step push-home: push-java-docker-image --name java-home --tag <tag>
  step load-home: load-java-image-kind --name java-home --tag <tag>
  step deploy-home: deploy-java-home --namespace <ns> --tag <tag>
  step status: get-java-application-status --namespace <ns> --name java-home

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  --dry-run passes through every step: nothing is changed.
  With build mode 'host' build-java-application must have produced the jar
  first (the image is then made from it).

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

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  run-complete-demo, run-istio-demo, cleanup-demo, deploy-java-home,
  get-deployment-inventory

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
Initialize-Tk @{ Name = 'run-basic-demo'; Purpose = 'Run the smallest demonstration - check the cluster, create the namespace and deploy the public home page.'; Deps = 'kubectl' } $TkHelp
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
    Invoke-TkStepsBegin @('basic')
    Invoke-TkStep @('prerequisites', 'Check the tools on this computer', 'check-prerequisites', '--for', 'core')
    Invoke-TkStep @('context', 'Check the connection to the cluster', 'check-cluster-connectivity')
    Invoke-TkStep @('cluster', 'Show the target cluster', 'get-cluster-info')
    Invoke-TkStep @('namespace', "Create the namespace $(Get-TkVal 'NS')", 'create-namespace', '--namespace', "$(Get-TkVal 'NS')")
    if (-not $Opt['skip-build']) {
        Invoke-TkStep @('build-home', 'Build the image of java-home', 'build-java-docker-image', '--name', 'java-home', '--tag', "$($Opt['tag'])", '--build-mode', "$($Opt['build-mode'])")
        if ($Opt['registry']) {
            Invoke-TkStep @('push-home', 'Push the image of java-home', 'push-java-docker-image', '--name', 'java-home', '--tag', "$($Opt['tag'])")
        } elseif ("$($Opt['plat'])" -ceq 'kind') {
            Invoke-TkStep @('load-home', 'Load the image into Kind', 'load-java-image-kind', '--name', 'java-home', '--tag', "$($Opt['tag'])")
        }
    }
    Invoke-TkStep @('deploy-home', 'Deploy java-home', 'deploy-java-home', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('status', 'Check the application', 'get-java-application-status', '--namespace', "$(Get-TkVal 'NS')", '--name', 'java-home')
    Invoke-TkStepsEnd @()
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("The home page runs as Service java-home in namespace $(Get-TkVal 'NS'). Look at it: port-forward-service --namespace $(Get-TkVal 'NS') --name java-home --port 8080, then open http://localhost:8080")
        Invoke-TkNote @('Next: run-istio-demo (gateway and HTTPS), or run-complete-demo for everything.')
    }
}

Start-Tk { Invoke-Main }
