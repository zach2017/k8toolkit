# =============================================================================
# create-scaled-object.ps1 - Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus.
#
# Category  : 32-keda (KEDA (event-driven autoscaling))
# Operation : CHANGE (modifies resources)
# Help      : .\create-scaled-object.ps1 --help   (or create-scaled-object.bat /?)
#
# Generated from registry/32-keda.yaml by tools/generate.py.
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
  create-scaled-object  (version 1.0.0, category 32-keda)

PURPOSE
  Create or update a ScaledObject for a Deployment with one trigger - cpu,
  memory, cron, prometheus, rabbitmq, kafka or azure-servicebus.

SIMPLE EXPLANATION
  A ScaledObject is the shift manager's rule sheet: WHAT to watch (the queue
  at the checkout), at which number to call another cashier (the threshold),
  and how many cashiers there may be at least and at most.

WHEN TO USE
  - You need a new KEDA component.

USAGE
  Linux/macOS   ./create-scaled-object.sh --name VALUE --type VALUE [OPTIONS]
  Windows       create-scaled-object.bat --name VALUE --type VALUE [OPTIONS]
  PowerShell    .\create-scaled-object.ps1 --name VALUE --type VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Name of the ScaledObject
  --type VALUE          Trigger type

OPTIONAL ARGUMENTS
  --deployment VALUE    Deployment to scale (default: the same as --name)
  --min-replicas VALUE  Fewest replicas (0 allows scale-to-zero; not with
                        cpu or memory) [default: 1]
  --max-replicas VALUE  Most replicas [default: 5]
  --polling-interval VALUE
                        Seconds between checks of the trigger [default: 15]
  --cooldown-period VALUE
                        Seconds to wait after the last activity before
                        scaling to zero [default: 60]
  --threshold VALUE     Target value per replica: percent for cpu and
                        memory, a number for prometheus, messages for
                        queues, lag for kafka
  --activation-threshold VALUE
                        Value above which a workload at zero is woken up
                        [default: 0]
  --fallback-replicas VALUE
                        Replicas to keep when the trigger cannot be read
  --query VALUE         prometheus: the PromQL query (one number)
  --server-address VALUE
                        prometheus: address of Prometheus (default: the
                        toolkit's Prometheus)
  --queue-name VALUE    rabbitmq and azure-servicebus: name of the queue
  --trigger-auth VALUE  rabbitmq and azure-servicebus: TriggerAuthentication
                        with the credentials
  --bootstrap-servers VALUE
                        kafka: HOST:PORT list of the brokers
  --consumer-group VALUE
                        kafka: consumer group whose lag is measured
  --topic VALUE         kafka: topic
  --servicebus-namespace VALUE
                        azure-servicebus: name of the Service Bus namespace
  --timezone VALUE      cron: time zone of the schedule [default: Etc/UTC]
  --cron-start VALUE    cron: when to scale up (cron expression, for example
                        '0 8 * * 1-5')
  --cron-end VALUE      cron: when to scale back (cron expression)
  --cron-replicas VALUE cron: replicas between start and end
  --force               Create it although a separate HPA already scales the
                        Deployment
  --namespace VALUE     Namespace to use (default: profile value, else the
                        context namespace)
  --dry-run             Preview the change without applying it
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
    ./create-scaled-object.sh --namespace demo --name java-api-server --type cpu --threshold 70 --min-replicas 1 --max-replicas 5 --dry-run
    ./create-scaled-object.sh --namespace demo --name java-api-server --type prometheus --query 'sum(rate(istio_requests_total{destination_workload="java-api-server"}[1m]))' --threshold 20 --min-replicas 1 --max-replicas 5
    ./create-scaled-object.sh --namespace demo --name queue-worker --type rabbitmq --queue-name orders --trigger-auth rabbitmq-auth --threshold 5 --min-replicas 0 --max-replicas 5
    ./create-scaled-object.sh --namespace demo --name report-builder --type cron --cron-start '0 8 * * 1-5' --cron-end '0 18 * * 1-5' --cron-replicas 3 --min-replicas 0
  Windows
    create-scaled-object.bat --namespace demo --name java-api-server --type cpu --threshold 70 --min-replicas 1 --max-replicas 5 --dry-run
    create-scaled-object.bat --namespace demo --name java-api-server --type prometheus --query 'sum(rate(istio_requests_total{destination_workload="java-api-server"}[1m]))' --threshold 20 --min-replicas 1 --max-replicas 5
    create-scaled-object.bat --namespace demo --name queue-worker --type rabbitmq --queue-name orders --trigger-auth rabbitmq-auth --threshold 5 --min-replicas 0 --max-replicas 5
    create-scaled-object.bat --namespace demo --name report-builder --type cron --cron-start '0 8 * * 1-5' --cron-end '0 18 * * 1-5' --cron-replicas 3 --min-replicas 0

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get deployment <deployment> -o name
  kubectl get horizontalpodautoscalers -o go-template=<fields>
  kubectl get scaledobjects.keda.sh -o go-template=<fields>
  kubectl apply -f <generated manifest: ScaledObject>

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  threshold is the target PER REPLICA: with a queue threshold of 5 and 20
  waiting messages KEDA aims for 4 replicas.
  Scale-to-zero (--min-replicas 0) needs a trigger that exists without pods:
  prometheus, rabbitmq, kafka, azure-servicebus or cron. For plain HTTP use
  the KEDA HTTP add-on (install-keda-http-addon), which queues the first
  request while a pod starts.
  --fallback-replicas: when the trigger cannot be read three times in a row,
  keep this many replicas instead of guessing. Without it the workload stays
  at its last size.
  azure-servicebus: the TriggerAuthentication should use workload identity
  (create-trigger-authentication --pod-identity azure-workload); no
  connection string is stored.
  One autoscaler per workload. Remove an existing HPA first (delete-hpa),
  and in helm/java-application keep autoscaling.enabled=false and
  replicaCount unset.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list deployment
  get, list horizontalpodautoscalers
  get, list scaledobjects
  get, create, patch scaledobject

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
  get-scaled-objects, check-keda-scaler, create-trigger-authentication,
  update-scaled-object, delete-scaled-object, delete-hpa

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
  https://keda.sh/docs/latest/concepts/scaling-deployments/
  https://keda.sh/docs/latest/reference/scaledobject-spec/
  https://keda.sh/docs/latest/scalers/
  https://learn.microsoft.com/azure/aks/keda-about
============================================================
'@
Initialize-Tk @{ Name = 'create-scaled-object'; Purpose = 'Create or update a ScaledObject for a Deployment with one trigger - cpu, memory, cron, prometheus, rabbitmq, kafka or azure-servicebus.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Name of the ScaledObject'
Add-TkArg 'deployment' 'value' '' 'k8sname' 0 'Deployment to scale (default: the same as --name)'
Add-TkArg 'type' 'value' '' 'enum:cpu,memory,cron,prometheus,rabbitmq,kafka,azure-servicebus' 1 'Trigger type'
Add-TkArg 'min-replicas' 'value' '1' 'int' 0 'Fewest replicas (0 allows scale-to-zero; not with cpu or memory)'
Add-TkArg 'max-replicas' 'value' '5' 'posint' 0 'Most replicas'
Add-TkArg 'polling-interval' 'value' '15' 'posint' 0 'Seconds between checks of the trigger'
Add-TkArg 'cooldown-period' 'value' '60' 'posint' 0 'Seconds to wait after the last activity before scaling to zero'
Add-TkArg 'threshold' 'value' '' 'str' 0 'Target value per replica: percent for cpu and memory, a number for prometheus, messages for queues, lag for kafka'
Add-TkArg 'activation-threshold' 'value' '0' 'str' 0 'Value above which a workload at zero is woken up'
Add-TkArg 'fallback-replicas' 'value' '' 'int' 0 'Replicas to keep when the trigger cannot be read'
Add-TkArg 'query' 'value' '' 'str' 0 'prometheus: the PromQL query (one number)'
Add-TkArg 'server-address' 'value' '' 'url' 0 'prometheus: address of Prometheus (default: the toolkit''s Prometheus)'
Add-TkArg 'queue-name' 'value' '' 'str' 0 'rabbitmq and azure-servicebus: name of the queue'
Add-TkArg 'trigger-auth' 'value' '' 'k8sname' 0 'rabbitmq and azure-servicebus: TriggerAuthentication with the credentials'
Add-TkArg 'bootstrap-servers' 'value' '' 'str' 0 'kafka: HOST:PORT list of the brokers'
Add-TkArg 'consumer-group' 'value' '' 'str' 0 'kafka: consumer group whose lag is measured'
Add-TkArg 'topic' 'value' '' 'str' 0 'kafka: topic'
Add-TkArg 'servicebus-namespace' 'value' '' 'str' 0 'azure-servicebus: name of the Service Bus namespace'
Add-TkArg 'timezone' 'value' 'Etc/UTC' 'str' 0 'cron: time zone of the schedule'
Add-TkArg 'cron-start' 'value' '' 'str' 0 'cron: when to scale up (cron expression, for example ''0 8 * * 1-5'')'
Add-TkArg 'cron-end' 'value' '' 'str' 0 'cron: when to scale back (cron expression)'
Add-TkArg 'cron-replicas' 'value' '' 'posint' 0 'cron: replicas between start and end'
Add-TkArg 'force' 'flag' '' '' 0 'Create it although a separate HPA already scales the Deployment'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_scaledobject = (@'
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  scaleTargetRef:
    name: %{deployment}
  minReplicaCount: %{min-replicas|int}
  maxReplicaCount: %{max-replicas|int}
  pollingInterval: %{polling-interval|int}
  cooldownPeriod: %{cooldown-period|int}
  fallback: #?fallback-replicas
    failureThreshold: 3 #?fallback-replicas
    replicas: %{fallback-replicas|int} #?fallback-replicas
  triggers:
    - type: cpu #?t-cpu
      metricType: Utilization #?t-cpu
      metadata: #?t-cpu
        value: %{threshold|q} #?t-cpu
    - type: memory #?t-memory
      metricType: Utilization #?t-memory
      metadata: #?t-memory
        value: %{threshold|q} #?t-memory
    - type: cron #?t-cron
      metadata: #?t-cron
        timezone: %{timezone|q} #?t-cron
        start: %{cron-start|q} #?t-cron
        end: %{cron-end|q} #?t-cron
        desiredReplicas: %{cron-replicas|q} #?t-cron
    - type: prometheus #?t-prometheus
      metricType: AverageValue #?t-prometheus
      metadata: #?t-prometheus
        serverAddress: %{server-address|q} #?t-prometheus
        query: %{query|q} #?t-prometheus
        threshold: %{threshold|q} #?t-prometheus
        activationThreshold: %{activation-threshold|q} #?t-prometheus
    - type: rabbitmq #?t-rabbitmq
      metadata: #?t-rabbitmq
        protocol: amqp #?t-rabbitmq
        queueName: %{queue-name|q} #?t-rabbitmq
        mode: QueueLength #?t-rabbitmq
        value: %{threshold|q} #?t-rabbitmq
        activationValue: %{activation-threshold|q} #?t-rabbitmq
      authenticationRef: #?t-rabbitmq
        name: %{trigger-auth} #?t-rabbitmq
    - type: kafka #?t-kafka
      metadata: #?t-kafka
        bootstrapServers: %{bootstrap-servers|q} #?t-kafka
        consumerGroup: %{consumer-group|q} #?t-kafka
        topic: %{topic|q} #?t-kafka
        lagThreshold: %{threshold|q} #?t-kafka
        activationLagThreshold: %{activation-threshold|q} #?t-kafka
    - type: azure-servicebus #?t-azure-servicebus
      metadata: #?t-azure-servicebus
        queueName: %{queue-name|q} #?t-azure-servicebus
        namespace: %{servicebus-namespace|q} #?t-azure-servicebus
        messageCount: %{threshold|q} #?t-azure-servicebus
        activationMessageCount: %{activation-threshold|q} #?t-azure-servicebus
      authenticationRef: #?t-azure-servicebus
        name: %{trigger-auth} #?t-azure-servicebus
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['deployment']) { $Opt['deployment'] = "$($Opt['name'])" }
    $Opt['t-cpu'] = ''
    $Opt['t-memory'] = ''
    $Opt['t-cron'] = ''
    $Opt['t-prometheus'] = ''
    $Opt['t-rabbitmq'] = ''
    $Opt['t-kafka'] = ''
    $Opt['t-azure-servicebus'] = ''
    if (("$($Opt['type'])" -ceq 'cpu') -or ("$($Opt['type'])" -ceq 'memory')) {
        if (-not $Opt['threshold']) { $Opt['threshold'] = '70' }
        if ("$($Opt['min-replicas'])" -ceq '0') {
            Invoke-TkFail @('2', "A $($Opt['type']) trigger cannot wake a workload from zero replicas: with no pod there is nothing to measure. Use --min-replicas 1, or a prometheus, queue or cron trigger.")
        }
        if ($Opt['fallback-replicas']) {
            Invoke-TkFail @('2', "KEDA has no fallback for $($Opt['type']) triggers (their target is a utilization, not a value). Leave out --fallback-replicas.")
        }
    }
    if ("$($Opt['type'])" -ceq 'cpu') {
        $Opt['t-cpu'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'memory') {
        $Opt['t-memory'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'cron') {
        Invoke-TkRequire @('cron-start')
        Invoke-TkRequire @('cron-end')
        Invoke-TkRequire @('cron-replicas')
        $Opt['t-cron'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'prometheus') {
        Invoke-TkRequire @('query')
        if (-not $Opt['threshold']) { $Opt['threshold'] = '10' }
        if (-not $Opt['server-address']) { $Opt['server-address'] = "http://prometheus-operated.$(Get-TkVal 'CFG.MONITORING_NAMESPACE').svc.$(Get-TkVal 'DOMAIN'):9090" }
        $Opt['t-prometheus'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'rabbitmq') {
        Invoke-TkRequire @('queue-name')
        Invoke-TkRequire @('trigger-auth')
        if (-not $Opt['threshold']) { $Opt['threshold'] = '5' }
        $Opt['t-rabbitmq'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'kafka') {
        Invoke-TkRequire @('bootstrap-servers')
        Invoke-TkRequire @('consumer-group')
        Invoke-TkRequire @('topic')
        if (-not $Opt['threshold']) { $Opt['threshold'] = '10' }
        $Opt['t-kafka'] = 'true'
    }
    if ("$($Opt['type'])" -ceq 'azure-servicebus') {
        Invoke-TkRequire @('queue-name')
        Invoke-TkRequire @('servicebus-namespace')
        Invoke-TkRequire @('trigger-auth')
        if (-not $Opt['threshold']) { $Opt['threshold'] = '5' }
        $Opt['t-azure-servicebus'] = 'true'
    }
    if (-not (Test-TkOk @('kn', 'get', 'deployment', "$($Opt['deployment'])", '-o', 'name'))) {
        Invoke-TkFail @('6', "Deployment $($Opt['deployment']) was not found in namespace $(Get-TkVal 'NS').")
    }
    $Opt['other'] = Get-TkValueTry @('tpl', "{{range .items}}{{`$keda := `"`"}}{{with .metadata.labels}}{{with index . `"scaledobject.keda.sh/name`"}}{{`$keda = .}}{{end}}{{end}}{{if and (eq .spec.scaleTargetRef.name `"$($Opt['deployment'])`") (not `$keda)}}{{.metadata.name}}{{`"\n`"}}{{end}}{{end}}", 'horizontalpodautoscalers')
    if ($Opt['other']) {
        if (-not $Opt['force']) {
            Invoke-TkFail @('17', "Deployment $($Opt['deployment']) is already scaled by the HPA '$($Opt['other'])'. Two autoscalers on one workload fight each other. Delete the HPA (delete-hpa) or pass --force.")
        }
        Invoke-TkWarn @("HPA '$($Opt['other'])' also scales $($Opt['deployment']). Expect the replica count to jump.")
    }
    $Opt['twin'] = Get-TkValueTry @('tpl', "{{range .items}}{{if and (eq .spec.scaleTargetRef.name `"$($Opt['deployment'])`") (ne .metadata.name `"$($Opt['name'])`")}}{{.metadata.name}}{{`"\n`"}}{{end}}{{end}}", 'scaledobjects.keda.sh')
    if ($Opt['twin']) {
        Invoke-TkFail @('17', "Deployment $($Opt['deployment']) is already the target of ScaledObject '$($Opt['twin'])'. KEDA accepts only one ScaledObject per workload.")
    }
    Invoke-TkApply @($Tpl_scaledobject)
    if (-not $Opt['dry-run']) {
        Invoke-TkNote @("Check it: check-keda-scaler --namespace $(Get-TkVal 'NS') --name $($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
