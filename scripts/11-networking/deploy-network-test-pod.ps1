# =============================================================================
# deploy-network-test-pod.ps1 - Start a small temporary pod with dig, curl, nc, traceroute, openssl and many more (netshoot) to test from inside the cluster.
#
# Category  : 11-networking (Networking and Connectivity)
# Operation : CHANGE (modifies resources)
# Help      : .\deploy-network-test-pod.ps1 --help   (or deploy-network-test-pod.bat /?)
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
  deploy-network-test-pod  (version 1.0.0, category 11-networking)

PURPOSE
  Start a small temporary pod with dig, curl, nc, traceroute, openssl and
  many more (netshoot) to test from inside the cluster.

SIMPLE EXPLANATION
  To find out whether a phone line inside the store works, you pick up a
  phone inside the store. This pod is that phone: a tiny helper with dig,
  curl, nc, traceroute, openssl and many more (netshoot) that lives in the
  namespace you choose, so tests see the network exactly as your
  applications do.

WHEN TO USE
  - You need to test deeper network investigation; open a shell in it with
    exec-pod.
  - Before running the in-cluster connectivity checks.

USAGE
  Linux/macOS   ./deploy-network-test-pod.sh [OPTIONS]
  Windows       deploy-network-test-pod.bat [OPTIONS]
  PowerShell    .\deploy-network-test-pod.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --name VALUE          Pod name [default: tk-network-test]
  --image VALUE         Image to use (default: the pinned image, or
                        TEST_IMAGE_NETSHOOT from the profile)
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
    ./deploy-network-test-pod.sh --namespace demo
    ./deploy-network-test-pod.sh --namespace demo --dry-run
    ./deploy-network-test-pod.sh --namespace demo --ttl 600 --image registry.internal:5000/tools/netshoot:mirror
  Windows
    deploy-network-test-pod.bat --namespace demo
    deploy-network-test-pod.bat --namespace demo --dry-run
    deploy-network-test-pod.bat --namespace demo --ttl 600 --image registry.internal:5000/tools/netshoot:mirror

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
  The pod runs 'sleep' and nothing else, as a non-root user with all
  capabilities dropped and no service-account token.
  It stops after --ttl seconds (default one hour). Remove it earlier with
  delete-test-pod.
  The pod runs as a non-root user, so tools that need raw sockets (tcpdump,
  ping on some clusters) do not work. That is deliberate.
  Air-gapped clusters: mirror the image and set TEST_IMAGE_NETSHOOT in your
  profile, or pass --image.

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
  delete-test-pod, check-service-connectivity, check-dns-resolution,
  exec-pod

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
Initialize-Tk @{ Name = 'deploy-network-test-pod'; Purpose = 'Start a small temporary pod with dig, curl, nc, traceroute, openssl and many more (netshoot) to test from inside the cluster.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' 'tk-network-test' 'k8sname' 0 'Pod name'
Add-TkArg 'image' 'value' '' 'image' 0 'Image to use (default: the pinned image, or TEST_IMAGE_NETSHOOT from the profile)'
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

$Tpl_testpod_manifest = (@'
apiVersion: v1
kind: Pod
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    tk.toolkit/test-pod: "true"
    sidecar.istio.io/inject: %{inject|q}            #?inject
spec:
  restartPolicy: Never
  activeDeadlineSeconds: %{ttl|int}
  automountServiceAccountToken: false
  terminationGracePeriodSeconds: 2
  imagePullSecrets:                                 #?image-pull-secret
    - name: %{image-pull-secret}                    #?image-pull-secret
  securityContext:
    runAsNonRoot: true
    runAsUser: %{run-as-user|int}
    runAsGroup: %{run-as-user|int}
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: test
      image: %{image}
      imagePullPolicy: IfNotPresent
      command: ["sleep", %{ttl|q}]
      resources:
        requests: {cpu: 10m, memory: 16Mi}
        limits: {memory: 128Mi}
      securityContext:
        allowPrivilegeEscalation: false
        capabilities:
          drop: ["ALL"]
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'CFG.TEST_IMAGE_NETSHOOT')" }
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'VER.images.netshoot')" }
    $Opt['inject'] = ''
    $Opt['run-as-user'] = '65534'
    Invoke-TkApply @($Tpl_testpod_manifest)
    if ((-not $Opt['no-wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkWait @('--for=condition=Ready', "pod/$($Opt['name'])")
        Invoke-TkNote @("Test pod $($Opt['name']) is ready in namespace $(Get-TkVal 'NS'). It stops by itself after $($Opt['ttl']) seconds; remove it with delete-test-pod.")
    }
}

Start-Tk { Invoke-Main }
