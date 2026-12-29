# =============================================================================
# run-mtls-demo.ps1 - Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.
#
# Category  : 46-demos (Demonstrations)
# Operation : CHANGE (modifies resources)
# Help      : .\run-mtls-demo.ps1 --help   (or run-mtls-demo.bat /?)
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
  run-mtls-demo  (version 1.0.0, category 46-demos)

PURPOSE
  Switch on mutual TLS in the mesh step by step and deploy the two Java
  applications that do mutual TLS themselves.

SIMPLE EXPLANATION
  Mutual TLS means both sides show an ID card before they talk. In the mesh
  the guards in front of the rooms do that for the applications. The two
  Java applications show how it works when an application checks the ID
  cards itself.

WHEN TO USE
  - You want the whole flow, not a single task.

USAGE
  Linux/macOS   ./run-mtls-demo.sh [OPTIONS]
  Windows       run-mtls-demo.bat [OPTIONS]
  PowerShell    .\run-mtls-demo.ps1 [OPTIONS]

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
    ./run-mtls-demo.sh --namespace demo --profile kind --dry-run
    ./run-mtls-demo.sh --namespace demo --profile kind
    ./run-mtls-demo.sh --namespace demo --resume
  Windows
    run-mtls-demo.bat --namespace demo --profile kind --dry-run
    run-mtls-demo.bat --namespace demo --profile kind
    run-mtls-demo.bat --namespace demo --resume

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get customresourcedefinition peerauthentications.security.istio.io -o name
  step mesh-permissive: enable-mtls-permissive --namespace <ns>
  step mesh-status: get-mtls-status --namespace <ns>
  step mesh-strict: install-istio-security --namespace <ns> --stage mtls
  step mesh-pod: deploy-mesh-test-pod --namespace <ns>
  step mesh-verify: verify-mtls --namespace <ns>
  step java-ca: create-demo-ca --output-dir <dir> --common-name Java mTLS Demo CA
  step java-server-cert: create-server-certificate --name server --output-dir <dir> --ca-dir <dir>
  --dns-name java-mtls-server --dns-name java-mtls-server.<ns> --dns-name java-mtls-server.<ns>.svc
  --dns-name java-mtls-server.<ns>.svc.<domain> --dns-name localhost
  step java-client-cert: create-client-certificate --name client --common-name java-mtls-client
  --output-dir <dir> --ca-dir <dir>
  step java-secrets: configure-java-mtls --namespace <ns> --cert-dir <dir>
  step build-<_>: build-java-docker-image --name <_> --tag <tag> --build-mode <build-mode>
  step push-<_>: push-java-docker-image --name <_> --tag <tag>
  step load-<_>: load-java-image-kind --name <_> --tag <tag>
  step deploy-java-mtls-server: deploy-java-mtls-server --namespace <ns> --tag <tag>
  ... and 4 more command(s); use --debug to see them all.

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Stopped by an error? Fix it and run the same command with --resume.
  --start-at ID, --stop-after ID and --skip ID,ID choose steps; the step IDs
  are shown in square brackets.
  --dry-run passes through every step: nothing is changed.
  STRICT is applied in stages (PERMISSIVE first, then a check, then STRICT),
  so that nobody is locked out by surprise.
  An HTTP 200 alone does not prove mutual TLS. verify-mtls and
  test-java-mtls prove it with calls that must fail.
  Private keys are created in certificates/java-mtls on this computer and
  stored as Kubernetes Secrets; they are never printed.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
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
  run-istio-demo, run-complete-demo, verify-mtls, test-java-mtls,
  configure-java-mtls, test-mtls-rejection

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
Initialize-Tk @{ Name = 'run-mtls-demo'; Purpose = 'Switch on mutual TLS in the mesh step by step and deploy the two Java applications that do mutual TLS themselves.'; Deps = 'kubectl' } $TkHelp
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
    $Opt['dir'] = "$(Get-TkVal 'ROOT')/certificates/java-mtls"
    Invoke-TkStepsBegin @('mtls')
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'peerauthentications.security.istio.io', '-o', 'name'))) {
        Invoke-TkStep @('mesh-permissive', 'Mesh mutual TLS, stage 1: accept both (PERMISSIVE)', 'enable-mtls-permissive', '--namespace', "$(Get-TkVal 'NS')")
        Invoke-TkStep @('mesh-status', 'Show who talks with mutual TLS', 'get-mtls-status', '--namespace', "$(Get-TkVal 'NS')")
        Invoke-TkStep @('mesh-strict', 'Mesh mutual TLS, stage 2: require it (STRICT)', 'install-istio-security', '--namespace', "$(Get-TkVal 'NS')", '--stage', 'mtls')
        Invoke-TkStep @('mesh-pod', 'Create a test pod with a sidecar', 'deploy-mesh-test-pod', '--namespace', "$(Get-TkVal 'NS')")
        Invoke-TkStep @('mesh-verify', 'Verify encrypted communication', 'verify-mtls', '--namespace', "$(Get-TkVal 'NS')")
    } else {
        Invoke-TkNote @('Istio is not installed: the mesh part is skipped (run-istio-demo installs it). The Java part below works without a mesh.')
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])/ca.crt"))) {
        Invoke-TkStep @('java-ca', 'Create a certificate authority for the Java applications', 'create-demo-ca', '--output-dir', "$($Opt['dir'])", '--common-name', 'Java mTLS Demo CA')
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])/server.key"))) {
        Invoke-TkStep @('java-server-cert', 'Create the server certificate', 'create-server-certificate', '--name', 'server', '--output-dir', "$($Opt['dir'])", '--ca-dir', "$($Opt['dir'])", '--dns-name', 'java-mtls-server', '--dns-name', "java-mtls-server.$(Get-TkVal 'NS')", '--dns-name', "java-mtls-server.$(Get-TkVal 'NS').svc", '--dns-name', "java-mtls-server.$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN')", '--dns-name', 'localhost')
    }
    if (-not (Test-TkOk @('fn', 'tk_path_exists', "$($Opt['dir'])/client.key"))) {
        Invoke-TkStep @('java-client-cert', 'Create the client certificate', 'create-client-certificate', '--name', 'client', '--common-name', 'java-mtls-client', '--output-dir', "$($Opt['dir'])", '--ca-dir', "$($Opt['dir'])")
    }
    Invoke-TkStep @('java-secrets', 'Store the certificates as Secrets', 'configure-java-mtls', '--namespace', "$(Get-TkVal 'NS')", '--cert-dir', "$($Opt['dir'])")
    if (-not $Opt['skip-build']) {
        $Opt['apps'] = 'java-mtls-server java-mtls-client'
        $global:TkOpt['apps'] = ([string]$global:TkOpt['apps']).Replace(' ', "`n")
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
    Invoke-TkStep @('deploy-java-mtls-server', 'Deploy java-mtls-server', 'deploy-java-mtls-server', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    Invoke-TkStep @('deploy-java-mtls-client', 'Deploy java-mtls-client', 'deploy-java-mtls-client', '--namespace', "$(Get-TkVal 'NS')", '--tag', "$($Opt['tag'])")
    if ((Test-TkOk @('k', 'get', 'customresourcedefinition', 'peerauthentications.security.istio.io', '-o', 'name'))) {
        Invoke-TkStep @('java-port-exception', 'Let the application do its own TLS on port 8443', 'enable-workload-mtls', '--namespace', "$(Get-TkVal 'NS')", '--app', 'java-mtls-server', '--mode', 'STRICT', '--port-mode', '8443=DISABLE')
    }
    Invoke-TkStep @('java-test-pod', 'Create the test pod', 'deploy-curl-test-pod', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStep @('java-test', 'Test: one call must work, three must be refused', 'test-java-mtls', '--namespace', "$(Get-TkVal 'NS')")
    Invoke-TkStepsEnd @()
}

Start-Tk { Invoke-Main }
