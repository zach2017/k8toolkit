# =============================================================================
# push-java-docker-image.ps1 - Push the container image of one application to its registry.
#
# Category  : 29-java-build (Java Build)
# Operation : local (no cluster change)
# Help      : .\push-java-docker-image.ps1 --help   (or push-java-docker-image.bat /?)
#
# Generated from registry/29-java-build.yaml by tools/generate.py.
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
  push-java-docker-image  (version 1.0.0, category 29-java-build)

PURPOSE
  Push the container image of one application to its registry.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script uploads
  the Java applications to a registry.

WHEN TO USE
  - The cluster must be able to pull the image.

USAGE
  Linux/macOS   ./push-java-docker-image.sh --name VALUE --tag VALUE [OPTIONS]
  Windows       push-java-docker-image.bat --name VALUE --tag VALUE [OPTIONS]
  PowerShell    .\push-java-docker-image.ps1 --name VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (a folder in applications/)
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --image VALUE         Image repository (default: REGISTRY_HOST/NAME from
                        the configuration)
  --dry-run             Preview the change without applying it
  --context VALUE       Kubernetes context (default: profile value, else the
                        current context)
  --kubeconfig VALUE    Path to a kubeconfig file
  --output VALUE        Output format: text (default: profile value, else
                        text)
  --output-file VALUE   Save the result to this file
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
    ./push-java-docker-image.sh --name java-api-server --tag 1.0.0 --profile aks
    ./push-java-docker-image.sh --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server
  Windows
    push-java-docker-image.bat --name java-api-server --tag 1.0.0 --profile aks
    push-java-docker-image.bat --name java-api-server --tag 1.0.0 --image myregistry.azurecr.io/java-api-server

EXPECTED OUTPUT
  The requested information on standard output. Progress and hints go to
  standard error.

WHAT IT RUNS
  toolkit script: push-docker-image --image <repo> --tag <tag>

SAFETY
  Local operation. It works on this computer and does not change cluster
  resources.
  Changes cluster resources: no.
  Possible downtime: none.
  Administrator permissions: not required.
  Sign in to the registry first (login-acr for Azure Container Registry,
  docker login for others). The scripts never ask for or store registry
  passwords.
  Pushing to a registry may create storage and transfer charges in a cloud
  account.

REQUIRED DEPENDENCIES
  docker

REQUIRED PERMISSIONS
  The permissions needed by the commands under WHAT IT RUNS.

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): docker not found on PATH.
  - Cluster unavailable (exit 4): the API server did not answer or the
    kubeconfig is wrong.
  - Permission denied (exit 5): your account lacks a permission listed
    above.
  - Resource missing (exit 6): no resource with that name in the namespace.

TROUBLESHOOTING
  - Add --debug to print every command before it runs.
  - Run check-cluster-access to test the connection, and
    check-user-permission for RBAC.
  - Pass --context and --namespace explicitly to be sure you are looking at
    the right place.
  - Use --dry-run first to preview the change.

RELATED SCRIPTS
  build-java-docker-image, push-docker-image, login-acr,
  deploy-java-api-server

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
  https://docs.spring.io/spring-boot/index.html
  https://maven.apache.org/wrapper/
  https://docs.docker.com/build/building/multi-stage/
  https://adoptium.net/temurin/releases/?version=25
============================================================
'@
Initialize-Tk @{ Name = 'push-java-docker-image'; Purpose = 'Push the container image of one application to its registry.'; Deps = 'docker' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (a folder in applications/)'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'image' 'value' '' 'str' 0 'Image repository (default: REGISTRY_HOST/NAME from the configuration)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Add-TkArg 'output' 'value' '@CFG:OUTPUT_FORMAT' 'enum:text' 0 'Output format: text (default: profile value, else text)'
Add-TkArg 'output-file' 'value' '' 'path' 0 'Save the result to this file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    $Opt['repo'] = Get-TkValue @('fn', 'tk_java_image', "$($Opt['name'])", "$($Opt['image'])")
    if (-not (Test-TkOk @('fn', 'tk_image_has_registry', "$($Opt['repo'])"))) {
        Invoke-TkFail @('2', "'$($Opt['repo'])' names no registry, so there is nowhere to push to. Set REGISTRY_HOST in your profile (or AZURE_CONTAINER_REGISTRY with --profile aks), or pass --image REGISTRY/NAME. For Kind no registry is needed: load-java-image-kind.")
    }
    Invoke-TkCall @('push-docker-image', '--image', "$($Opt['repo'])", '--tag', "$($Opt['tag'])")
}

Start-Tk { Invoke-Main }
