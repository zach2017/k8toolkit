# =============================================================================
# create-job.ps1 - Create a one-off Job that runs a container to completion.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\create-job.ps1 --help   (or create-job.bat /?)
#
# Generated from registry/06-deployments.yaml by tools/generate.py.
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
  create-job  (version 1.0.0, category 06-deployments)

PURPOSE
  Create a one-off Job that runs a container to completion.

SIMPLE EXPLANATION
  Workloads are the different kinds of staffing plans in the store:
  permanent counters, one-off tasks and scheduled chores. This script
  creates new workloads from the options you give it.

WHEN TO USE
  - You need a new workload.

USAGE
  Linux/macOS   ./create-job.sh --name VALUE --image VALUE --tag VALUE [OPTIONS]
  Windows       create-job.bat --name VALUE --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\create-job.ps1 --name VALUE --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Job name
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --arg VALUE           Argument passed to the container (repeatable)
  --env VALUE           Environment variable as KEY=VALUE (repeatable; never
                        put passwords here)
  --service-account VALUE
                        Service account name
  --image-pull-policy VALUE
                        Image pull policy [default: profile
                        IMAGE_PULL_POLICY]
  --backoff-limit VALUE Retries before the Job is marked failed [default: 2]
  --ttl VALUE           Seconds after completion before the Job is deleted
                        automatically [default: 3600]
  --deadline VALUE      Seconds the Job may run in total [default: 600]
  --wait                Wait until the Job completes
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
    ./create-job.sh --namespace demo --name hello-job --image busybox --tag 1.37.0 --arg date
    ./create-job.sh --namespace demo --name hello-job --image busybox --tag 1.37.0 --arg echo --arg hello --wait --dry-run
  Windows
    create-job.bat --namespace demo --name hello-job --image busybox --tag 1.37.0 --arg date
    create-job.bat --namespace demo --name hello-job --image busybox --tag 1.37.0 --arg echo --arg hello --wait --dry-run

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: Job>
  kubectl wait --for=condition=complete job/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A Job's pod template cannot be changed after creation. To run it again
  with other settings, delete the Job first or pick a new name.
  The Job cleans itself up after --ttl seconds; its logs go with it.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch job
  get, watch job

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
  get-jobs, get-failed-jobs, run-cronjob, get-pod-logs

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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'create-job'; Purpose = 'Create a one-off Job that runs a container to completion.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Job name'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'arg' 'multi' '' 'str' 0 'Argument passed to the container (repeatable)'
Add-TkArg 'env' 'multi' '' 'kv' 0 'Environment variable as KEY=VALUE (repeatable; never put passwords here)'
Add-TkArg 'service-account' 'value' '' 'k8sname' 0 'Service account name'
Add-TkArg 'image-pull-policy' 'value' '@CFG:IMAGE_PULL_POLICY' 'enum:IfNotPresent,Always,Never' 0 'Image pull policy'
Add-TkArg 'backoff-limit' 'value' '2' 'int' 0 'Retries before the Job is marked failed'
Add-TkArg 'ttl' 'value' '3600' 'int' 0 'Seconds after completion before the Job is deleted automatically'
Add-TkArg 'deadline' 'value' '600' 'posint' 0 'Seconds the Job may run in total'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the Job completes'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_job_manifest = (@'
apiVersion: batch/v1
kind: Job
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  backoffLimit: %{backoff-limit|int}
  ttlSecondsAfterFinished: %{ttl|int}
  activeDeadlineSeconds: %{deadline|int}
  template:
    metadata:
      labels:
        app.kubernetes.io/name: %{name}
    spec:
      restartPolicy: Never
      serviceAccountName: %{service-account}                 #?service-account
      automountServiceAccountToken: false                    #?!service-account
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: job
          image: %{image}:%{tag}
          imagePullPolicy: %{image-pull-policy}
          args:                                              #?arg
            - %{item|q}                                      #*arg
          env:                                               #?env
            - {name: %{k|q}, value: %{v|q}}                  #*env
          resources:
            requests: {cpu: 50m, memory: 64Mi}
            limits: {memory: 256Mi}
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
'@) -replace "`r", ''

function Invoke-Main {
    Invoke-TkApply @($Tpl_job_manifest)
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkWait @('--for=condition=complete', "job/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
