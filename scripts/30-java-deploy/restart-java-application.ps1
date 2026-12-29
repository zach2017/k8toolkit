# =============================================================================
# restart-java-application.ps1 - Restart the pods of one application one after the other (for example after a Secret changed).
#
# Category  : 30-java-deploy (Java Deployment)
# Operation : CHANGE (modifies resources)
# Help      : .\restart-java-application.ps1 --help   (or restart-java-application.bat /?)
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
  restart-java-application  (version 1.0.0, category 30-java-deploy)

PURPOSE
  Restart the pods of one application one after the other (for example after
  a Secret changed).

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script replaces
  the running copies one at a time with fresh ones.

WHEN TO USE
  - Configuration changed and the pods must pick it up.
  - The application is stuck but the pods look healthy.

USAGE
  Linux/macOS   ./restart-java-application.sh --name VALUE [OPTIONS]
  Windows       restart-java-application.bat --name VALUE [OPTIONS]
  PowerShell    .\restart-java-application.ps1 --name VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Application (also the name of its Helm release,
                        Deployment and Service)

OPTIONAL ARGUMENTS
  --no-wait             Return right away instead of waiting until the new
                        pods are Ready
  --namespace VALUE     Namespace of the component (default: profile value
                        DEMO_NAMESPACE)
  --dry-run             Preview the change without applying it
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
    ./restart-java-application.sh --namespace demo --name java-web-client --dry-run
    ./restart-java-application.sh --namespace demo --name java-web-client
  Windows
    restart-java-application.bat --namespace demo --name java-web-client --dry-run
    restart-java-application.bat --namespace demo --name java-web-client

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment <name> -o name
  kubectl rollout restart deployment/<name>
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: None with two or more replicas. With one replica the
  application is unreachable for a few seconds. Signed-in users of
  java-web-client and java-admin must sign in again (sessions live in the
  pod)..
  Administrator permissions: not required.
  Use it after a Secret or ConfigMap changed: environment variables are read
  only when a pod starts.
  Kubernetes starts a new pod, waits until it is Ready and only then stops
  an old one.
  kubectl has no dry run for a restart, so --dry-run shows a clearly marked
  preview of the command.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  patch deployment
  get, watch deployment

COMMON ERRORS
  - Invalid arguments (exit 2): an option is missing, unknown or has a bad
    value.
  - Missing prerequisite (exit 3): kubectl not found on PATH.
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
  restart-deployment, get-java-application-status,
  rotate-keycloak-client-secret, configure-java-mtls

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
Initialize-Tk @{ Name = 'restart-java-application'; Purpose = 'Restart the pods of one application one after the other (for example after a Secret changed).'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'enum:java-home,java-web-client,java-api-server,java-service-client,java-admin,java-mtls-server,java-mtls-client' 1 'Application (also the name of its Helm release, Deployment and Service)'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting until the new pods are Ready'
Add-TkArg 'namespace' 'value' '@CFG:DEMO_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value DEMO_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

function Invoke-Main {
    if (-not (Test-TkOk @('kn', 'get', 'deployment', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "$($Opt['name']) is not deployed in namespace $(Get-TkVal 'NS').")
    }
    Invoke-TkMutatePreview @("Restart the pods of deployment $($Opt['name']) (rolling restart)", 'rollout', 'restart', "deployment/$($Opt['name'])")
    if ((-not $Opt['dry-run']) -and (-not $Opt['no-wait'])) {
        Invoke-TkRolloutWait @("deployment/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
