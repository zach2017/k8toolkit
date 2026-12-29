# =============================================================================
# start-load-test.ps1 - Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself.
#
# Category  : 33-autoscaling (Autoscaling and load tests)
# Operation : CHANGE (modifies resources)
# Help      : .\start-load-test.ps1 --help   (or start-load-test.bat /?)
#
# Generated from registry/33-autoscaling.yaml by tools/generate.py.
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
  start-load-test  (version 1.0.0, category 33-autoscaling)

PURPOSE
  Start a bounded, rate-limited load test as a Kubernetes Job that ends by
  itself.

SIMPLE EXPLANATION
  Autoscaling is like opening more tills when the queues grow and closing
  them again when the store is quiet. This script starts a controlled,
  limited activity.

WHEN TO USE
  - You want to see autoscaling react.

USAGE
  Linux/macOS   ./start-load-test.sh --service VALUE [OPTIONS]
  Windows       start-load-test.bat --service VALUE [OPTIONS]
  PowerShell    .\start-load-test.ps1 --service VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --service VALUE       Service to send requests to

OPTIONAL ARGUMENTS
  --port VALUE          Service port [default: 8080]
  --path VALUE          Path to request [default: /]
  --requests VALUE      Most requests per generator (limit 20000) [default:
                        1000]
  --rate VALUE          Requests per second per generator, at most (limit
                        50) [default: 10]
  --duration VALUE      Stop after this many seconds (limit 900) [default:
                        120]
  --concurrency VALUE   Number of generators (limit 5) [default: 1]
  --name VALUE          Name of the Job [default: tk-load-test]
  --no-sidecar          Run the generators outside the service mesh (plain
                        text; refused by STRICT workloads)
  --allow-any-target    Allow a Service that is not labelled as part of the
                        demonstration
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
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
    ./start-load-test.sh --namespace demo --service java-api-server --path /api/hello --dry-run
    ./start-load-test.sh --namespace demo --service java-api-server --path /api/hello --rate 20 --duration 180 --concurrency 2 --yes
  Windows
    start-load-test.bat --namespace demo --service java-api-server --path /api/hello --dry-run
    start-load-test.bat --namespace demo --service java-api-server --path /api/hello --rate 20 --duration 180 --concurrency 2 --yes

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get service <service> -o go-template=<fields>
  kubectl get job <name> -o name
  kubectl apply -f <generated manifest: Job>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Safety limits are fixed in the script: at most 50 requests per second, 900
  seconds and 20000 requests per generator.
  At most 5 generators: the hard ceiling is 250 requests per second in
  total.
  Kubernetes itself ends the Job after the duration plus 30 seconds
  (activeDeadlineSeconds) and removes it ten minutes later, even if you
  forget it.
  The generators run as a non-root user with a read-only file system, small
  CPU and memory limits and no service account token.
  In a namespace with sidecar injection the generators join the mesh, so
  STRICT mutual TLS accepts them. With classic (non-native) sidecars a
  finished Job pod may linger until the deadline.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list service
  get, list job
  get, create, patch job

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
  stop-load-test, generate-http-traffic, watch-replica-count,
  verify-scale-up, generate-scaling-report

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
  docs/26-KEDA-Autoscaling.md
  https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
  https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
  https://keda.sh/docs/latest/concepts/scaling-deployments/
============================================================
'@
Initialize-Tk @{ Name = 'start-load-test'; Purpose = 'Start a bounded, rate-limited load test as a Kubernetes Job that ends by itself.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'service' 'value' '' 'k8sname' 1 'Service to send requests to'
Add-TkArg 'port' 'value' '8080' 'port' 0 'Service port'
Add-TkArg 'path' 'value' '/' 'path-abs' 0 'Path to request'
Add-TkArg 'requests' 'value' '1000' 'posint' 0 'Most requests per generator (limit 20000)'
Add-TkArg 'rate' 'value' '10' 'posint' 0 'Requests per second per generator, at most (limit 50)'
Add-TkArg 'duration' 'value' '120' 'posint' 0 'Stop after this many seconds (limit 900)'
Add-TkArg 'concurrency' 'value' '1' 'posint' 0 'Number of generators (limit 5)'
Add-TkArg 'name' 'value' 'tk-load-test' 'k8sname' 0 'Name of the Job'
Add-TkArg 'no-sidecar' 'flag' '' '' 0 'Run the generators outside the service mesh (plain text; refused by STRICT workloads)'
Add-TkArg 'allow-any-target' 'flag' '' '' 0 'Allow a Service that is not labelled as part of the demonstration'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'yes' 'flag' '' '' 0 'Confirm an authorized change without prompting'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_load_job = (@'
apiVersion: batch/v1
kind: Job
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    tk.toolkit/load-test: "true"
spec:
  parallelism: %{concurrency|int}
  completions: %{concurrency|int}
  backoffLimit: 0
  activeDeadlineSeconds: %{deadline|int}
  ttlSecondsAfterFinished: 600
  template:
    metadata:
      labels:
        app.kubernetes.io/name: tk-load-test
        tk.toolkit/load-test: "true"
        sidecar.istio.io/inject: "false" #?no-sidecar
    spec:
      restartPolicy: Never
      automountServiceAccountToken: false
      terminationGracePeriodSeconds: 2
      securityContext:
        runAsNonRoot: true
        runAsUser: 100
        runAsGroup: 100
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: load
          image: %{image}
          imagePullPolicy: IfNotPresent
          command:
            - sh
            - -c
            - 'n=0; end=$(($(date +%s)+$3)); while [ $n -lt $2 ] && [ $(date +%s) -lt $end ]; do j=0; while [ $j -lt $4 ] && [ $n -lt $2 ]; do curl -s -o /dev/null -m 5 $1; n=$((n+1)); j=$((j+1)); done; sleep 1; done; echo sent=$n'
            - tk
            - %{url|q}
            - %{requests|q}
            - %{duration|q}
            - %{rate|q}
          resources:
            requests: {cpu: 20m, memory: 16Mi}
            limits: {cpu: 200m, memory: 64Mi}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkLimit @("$($Opt['rate'])", '--rate', '50', '1')
    Invoke-TkLimit @("$($Opt['duration'])", '--duration', '900', '1')
    Invoke-TkLimit @("$($Opt['requests'])", '--requests', '20000', '1')
    Invoke-TkLimit @("$($Opt['concurrency'])", '--concurrency', '5', '1')
    $Opt['part'] = Get-TkValueTry @('tpl', '{{with .metadata.labels}}{{with index . "app.kubernetes.io/part-of"}}{{.}}{{end}}{{end}}', 'service', "$($Opt['service'])")
    if ("$($Opt['part'])" -cne 'k8s-platform-toolkit') {
        if (-not $Opt['allow-any-target']) {
            Invoke-TkFail @('16', "Service $($Opt['service']) is not marked as a demonstration service (label app.kubernetes.io/part-of=k8s-platform-toolkit). Pass --allow-any-target if this one is yours to test.")
        }
        Invoke-TkWarn @("Sending load to $($Opt['service']), which is not a demonstration service. Make sure you are allowed to.")
    }
    if ((Test-TkOk @('kn', 'get', 'job', "$($Opt['name'])", '-o', 'name'))) {
        Invoke-TkFail @('17', "A load test named $($Opt['name']) already exists in namespace $(Get-TkVal 'NS'). Stop it first: stop-load-test --namespace $(Get-TkVal 'NS')")
    }
    $Opt['image'] = "$(Get-TkVal 'CFG.TEST_IMAGE_CURL')"
    if (-not $Opt['image']) {
        $Opt['image'] = "$(Get-TkVal 'VER.images.curl')"
    }
    $Opt['url'] = "http://$($Opt['service']).$(Get-TkVal 'NS').svc.$(Get-TkVal 'DOMAIN'):$($Opt['port'])$($Opt['path'])"
    $Opt['deadline'] = "$($Opt['duration'])"
    $global:TkOpt['deadline'] = [string]([int]$global:TkOpt['duration'] + 30)
    Invoke-TkConfirm @("Start $($Opt['concurrency']) generator(s), each sending up to $($Opt['requests']) requests at no more than $($Opt['rate']) per second for at most $($Opt['duration']) seconds, to $($Opt['url']).")
    Invoke-TkApply @($Tpl_load_job)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Started. It ends by itself after $($Opt['duration']) seconds. Stop it sooner: stop-load-test --namespace $(Get-TkVal 'NS')")
        Invoke-TkNote @("Watch: watch-replica-count --namespace $(Get-TkVal 'NS')   |   Result: get-job-logs --namespace $(Get-TkVal 'NS') --job $($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
