# =============================================================================
# deploy-java-test-client.ps1 - Start the Java service client as a temporary test pod that calls an API from inside the cluster.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : CHANGE (modifies resources)
# Help      : .\deploy-java-test-client.ps1 --help   (or deploy-java-test-client.bat /?)
#
# Generated from registry/11-networking.yaml by tools/generate.py.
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
  deploy-java-test-client  (version 1.0.0, category 11-networking)

PURPOSE
  Start the Java service client as a temporary test pod that calls an API
  from inside the cluster.

SIMPLE EXPLANATION
  The Java applications are like the store's own software for the tills and
  the stock list: small programs that each do one job. This script installs
  or updates the application with Helm and waits until it is ready.

WHEN TO USE
  - A new image or setting must be rolled out.

USAGE
  Linux/macOS   ./deploy-java-test-client.sh [OPTIONS]
  Windows       deploy-java-test-client.bat [OPTIONS]
  PowerShell    .\deploy-java-test-client.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Pod name [default: tk-java-test-client]
  --image VALUE         Image repository of java-service-client (default:
                        REGISTRY_HOST/java-service-client)
  --tag VALUE           Image tag [default: 1.0.0]
  --api-url VALUE       Base URL of the API the client calls [default:
                        http://java-api-server:8080]
  --env VALUE           Environment variable as KEY=VALUE (repeatable; never
                        put passwords here)
  --image-pull-secret VALUE
                        Name of a registry Secret
  --ttl VALUE           Seconds after which the pod stops by itself
                        [default: 3600]
  --no-wait             Return right away instead of waiting for readiness
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./deploy-java-test-client.sh --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --dry-run
    ./deploy-java-test-client.sh --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --api-url http://java-api-server.demo.svc.cluster.local:8080
  Windows
    deploy-java-test-client.bat --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --dry-run
    deploy-java-test-client.bat --namespace demo --image registry.example.com/java-service-client --tag 1.0.0 --api-url http://java-api-server.demo.svc.cluster.local:8080

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: Pod>
  kubectl wait --for=condition=Ready pod/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Build and push the image first (build-java-docker-image,
  push-java-docker-image) or load it into Kind (load-image-into-kind).
  The pod stops after --ttl seconds; remove it with delete-test-pod.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch pod
  get, watch pod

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
  delete-test-pod, deploy-java-service-client, test-java-api, get-pod-logs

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
  docs/33-Troubleshooting.md
  https://kubernetes.io/docs/concepts/services-networking/
  https://kubernetes.io/docs/concepts/services-networking/network-policies/
  https://gateway-api.sigs.k8s.io/
  https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/
============================================================
'@
Initialize-Tk @{ Name = 'deploy-java-test-client'; Purpose = 'Start the Java service client as a temporary test pod that calls an API from inside the cluster.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'tk-java-test-client' 'k8sname' 0 'Pod name'
Add-TkArg 'image' 'value' '@CFG:REGISTRY_HOST' 'image' 0 'Image repository of java-service-client (default: REGISTRY_HOST/java-service-client)'
Add-TkArg 'tag' 'value' '1.0.0' 'str' 0 'Image tag'
Add-TkArg 'api-url' 'value' 'http://java-api-server:8080' 'url' 0 'Base URL of the API the client calls'
Add-TkArg 'env' 'multi' '' 'kv' 0 'Environment variable as KEY=VALUE (repeatable; never put passwords here)'
Add-TkArg 'image-pull-secret' 'value' '' 'k8sname' 0 'Name of a registry Secret'
Add-TkArg 'ttl' 'value' '3600' 'posint' 0 'Seconds after which the pod stops by itself'
Add-TkArg 'no-wait' 'flag' '' '' 0 'Return right away instead of waiting for readiness'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_java_test_manifest = (@'
apiVersion: v1
kind: Pod
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    tk.toolkit/test-pod: "true"
spec:
  restartPolicy: Never
  activeDeadlineSeconds: %{ttl|int}
  automountServiceAccountToken: false
  imagePullSecrets:                                 #?image-pull-secret
    - name: %{image-pull-secret}                    #?image-pull-secret
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: test
      image: %{image}:%{tag}
      imagePullPolicy: %{CFG.IMAGE_PULL_POLICY}
      env:
        - {name: APP_API_BASE_URL, value: %{api-url|q}}
        - {name: APP_CALL_ON_STARTUP, value: "true"}
        - {name: %{k|q}, value: %{v|q}}             #*env
      resources:
        requests: {cpu: 50m, memory: 192Mi}
        limits: {memory: 384Mi}
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: ["ALL"]
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['image']) {
        Invoke-TkFail @('2', 'Give --image REPOSITORY, or set REGISTRY_HOST in your profile.')
    }
    if ("$($Opt['image'])" -ceq "$(Get-TkVal 'CFG.REGISTRY_HOST')") {
        $Opt['image'] = "$(Get-TkVal 'CFG.REGISTRY_HOST')/java-service-client"
    }
    Invoke-TkApply @($Tpl_java_test_manifest)
    if ((-not $Opt['no-wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkWait @('--for=condition=Ready', "pod/$($Opt['name'])")
        Invoke-TkNote @("Read what the client did with: get-pod-logs --pod $($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
