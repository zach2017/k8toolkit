# =============================================================================
# install-rabbitmq.ps1 - Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration.
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : .\install-rabbitmq.ps1 --help   (or install-rabbitmq.bat /?)
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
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
  install-rabbitmq  (version 1.0.0, category 48-optional-components)

PURPOSE
  Install a small RabbitMQ (one pod, management plugin, no persistent
  storage) for the event-driven autoscaling demonstration.

SIMPLE EXPLANATION
  RabbitMQ is the shop's order counter with a ticket queue: producers hand
  in orders (messages), workers take them one by one. KEDA counts the
  waiting tickets to decide how many workers are needed.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-rabbitmq.sh [OPTIONS]
  Windows       install-rabbitmq.bat [OPTIONS]
  PowerShell    .\install-rabbitmq.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --image VALUE         Container image (default: the pinned Docker Official
                        Image)
  --username VALUE      RabbitMQ user to create [default: demo]
  --app-namespace VALUE Application namespace that gets the connection
                        Secret for KEDA [default: profile DEMO_NAMESPACE]
  --namespace VALUE     Namespace of the component (default: profile value
                        MESSAGING_NAMESPACE)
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
    ./install-rabbitmq.sh --dry-run
    ./install-rabbitmq.sh
    ./install-rabbitmq.sh --app-namespace demo --timeout 5m
  Windows
    install-rabbitmq.bat --dry-run
    install-rabbitmq.bat
    install-rabbitmq.bat --app-namespace demo --timeout 5m

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <ns> -o name
  kubectl create namespace <ns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret rabbitmq-auth -o name
  kubectl create secret generic rabbitmq-auth --from-literal=username=<username> --dry-run=client -o
  yaml | kubectl apply -f -
  kubectl patch secret rabbitmq-auth --type=merge --patch-file=<tmp>/rabbit-password.json (adds
  --dry-run=server with --dry-run)
  kubectl apply -f <generated manifest: Deployment, Service>
  kubectl rollout status deployment/rabbitmq --timeout=<timeout>s
  kubectl get namespace <app-namespace> -o name

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A demonstration set-up: one replica, no redundancy. Do not put data you
  need into it.
  Messages are kept in the pod's own temporary storage: they are lost when
  the pod restarts.
  The password is generated on this computer, stored in the Secret
  rabbitmq-auth and never shown. The pod reads it from the Secret.
  A second Secret, rabbitmq-connection, is written to the application
  namespace. It holds the full AMQP address including the password, which
  KEDA's rabbitmq trigger needs. kubectl builds it from the first Secret;
  the value never appears on screen or on a command line.
  The messaging namespace has no sidecar injection, so KEDA (which has no
  sidecar either) can reach the queue.
  Not exposed outside the cluster. The management interface is reachable
  with port-forward-service.
  Objects created by this script carry the label
  app.kubernetes.io/managed-by=k8s-platform-toolkit.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, list namespace
  get, create, patch namespace
  get, list secret
  get, create, patch secret
  patch secret
  get, create, patch deployment, service
  get, watch deployment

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
  get-rabbitmq-status, create-trigger-authentication, create-scaled-object,
  generate-queue-messages, uninstall-rabbitmq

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
  docs/36-Production-Readiness.md
  https://www.rabbitmq.com/docs
  https://external-secrets.io/latest/
  https://strimzi.io/documentation/
  https://argo-cd.readthedocs.io/en/stable/
============================================================
'@
Initialize-Tk @{ Name = 'install-rabbitmq'; Purpose = 'Install a small RabbitMQ (one pod, management plugin, no persistent storage) for the event-driven autoscaling demonstration.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 0 'Container image (default: the pinned Docker Official Image)'
Add-TkArg 'username' 'value' 'demo' 'name' 0 'RabbitMQ user to create'
Add-TkArg 'app-namespace' 'value' '@CFG:DEMO_NAMESPACE' 'k8sname' 0 'Application namespace that gets the connection Secret for KEDA'
Add-TkArg 'namespace' 'value' '@CFG:MESSAGING_NAMESPACE' 'label' 0 'Namespace of the component (default: profile value MESSAGING_NAMESPACE)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_rabbitmq = (@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: rabbitmq
  labels:
    app.kubernetes.io/name: rabbitmq
    app.kubernetes.io/part-of: k8s-platform-toolkit
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app.kubernetes.io/name: rabbitmq
  template:
    metadata:
      labels:
        app.kubernetes.io/name: rabbitmq
        app.kubernetes.io/part-of: k8s-platform-toolkit
    spec:
      automountServiceAccountToken: false
      terminationGracePeriodSeconds: 30
      securityContext:
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: rabbitmq
          image: %{image}
          imagePullPolicy: IfNotPresent
          ports:
            - {name: amqp, containerPort: 5672}
            - {name: management, containerPort: 15672}
          env:
            - name: RABBITMQ_DEFAULT_USER
              valueFrom:
                secretKeyRef: {name: rabbitmq-auth, key: username}
            - name: RABBITMQ_DEFAULT_PASS
              valueFrom:
                secretKeyRef: {name: rabbitmq-auth, key: password}
          startupProbe:
            exec:
              command: ["rabbitmq-diagnostics", "-q", "ping"]
            periodSeconds: 10
            timeoutSeconds: 10
            failureThreshold: 30
          readinessProbe:
            exec:
              command: ["rabbitmq-diagnostics", "-q", "check_port_connectivity"]
            periodSeconds: 20
            timeoutSeconds: 10
          livenessProbe:
            exec:
              command: ["rabbitmq-diagnostics", "-q", "ping"]
            periodSeconds: 30
            timeoutSeconds: 10
          resources:
            requests: {cpu: 100m, memory: 256Mi}
            limits: {memory: 512Mi}
          securityContext:
            allowPrivilegeEscalation: false
          volumeMounts:
            - {name: data, mountPath: /var/lib/rabbitmq}
      volumes:
        - name: data
          emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: rabbitmq
  labels:
    app.kubernetes.io/name: rabbitmq
    app.kubernetes.io/part-of: k8s-platform-toolkit
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  type: ClusterIP
  selector:
    app.kubernetes.io/name: rabbitmq
  ports:
    - {name: tcp-amqp, port: 5672, targetPort: amqp}
    - {name: http-management, port: 15672, targetPort: management}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'VER.rabbitmq.image')" }
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['image'])"))) {
        Invoke-TkFail @('8', "The image '$($Opt['image'])' has no fixed tag or digest. Pin it, never 'latest'.")
    }
    $Opt['nsmissing'] = ''
    if (-not (Test-TkOk @('k', 'get', 'namespace', "$(Get-TkVal 'NS')", '-o', 'name'))) {
        $Opt['nsmissing'] = 'true'
    }
    Invoke-TkCensure @("Namespace $(Get-TkVal 'NS')", 'namespace', "$(Get-TkVal 'NS')")
    if (($Opt['dry-run']) -and ($Opt['nsmissing'])) {
        Invoke-TkNote @("PREVIEW ONLY: namespace $(Get-TkVal 'NS') does not exist yet, so the API server cannot check the objects that would be created in it (a Secret rabbitmq-auth with a generated password, a Deployment and a Service). Nothing was changed.")
    } elseif ((Test-TkOk @('kn', 'get', 'secret', 'rabbitmq-auth', '-o', 'name'))) {
        Invoke-TkNote @('Secret rabbitmq-auth exists; its user name and password are kept.')
    } else {
        Invoke-TkEnsure @('Create secret/rabbitmq-auth (user name only; the password follows)', 'secret', 'generic', 'rabbitmq-auth', "--from-literal=username=$($Opt['username'])")
        if ($Opt['dry-run']) {
            Invoke-TkNote @('PREVIEW: a random password would then be stored in the new Secret (value hidden).')
        } else {
            $Opt['generate'] = '28'
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/rabbit-password.json", 'password')
            Invoke-TkMutate @('Store a generated password in secret/rabbitmq-auth (value hidden)', 'patch', 'secret', 'rabbitmq-auth', '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/rabbit-password.json")
        }
    }
    if ((-not $Opt['dry-run']) -or (-not $Opt['nsmissing'])) {
        Invoke-TkApply @($Tpl_rabbitmq)
    }
    if (-not $Opt['dry-run']) {
        Invoke-TkRolloutWait @('deployment/rabbitmq')
        if ((Test-TkOk @('k', 'get', 'namespace', "$($Opt['app-namespace'])", '-o', 'name'))) {
            Invoke-TkRabbitConnectionSecret @("$($Opt['app-namespace'])")
        } else {
            Invoke-TkWarn @("Namespace $($Opt['app-namespace']) does not exist yet, so the Secret rabbitmq-connection was not created there. Run this script again once it exists.")
        }
        Invoke-TkNote @("RabbitMQ answers inside the cluster at rabbitmq.$(Get-TkVal 'NS').svc:5672 (AMQP) and :15672 (management).")
        Invoke-TkNote @("Next: create-trigger-authentication --namespace $($Opt['app-namespace']) --name rabbitmq-auth --secret rabbitmq-connection --parameter host=host")
    }
}

Start-Tk { Invoke-Main }
