# =============================================================================
# create-deployment.ps1 - Create or update a Deployment from command-line options, with safe defaults.
#
# Category  : 06-deployments (Deployments and Workloads)
# Operation : CHANGE (modifies resources)
# Help      : .\create-deployment.ps1 --help   (or create-deployment.bat /?)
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
  create-deployment  (version 1.0.0, category 06-deployments)

PURPOSE
  Create or update a Deployment from command-line options, with safe
  defaults.

SIMPLE EXPLANATION
  A Deployment is like the staffing plan for one counter: how many
  employees, which uniform (image) and what they need to do the job. This
  script writes that plan from your options and hands it to the cluster.
  Safe defaults are filled in for you: the container does not run as root,
  it gets CPU and memory requests, and replicas are replaced one at a time.

WHEN TO USE
  - You need a new deployment.

USAGE
  Linux/macOS   ./create-deployment.sh --name VALUE --image VALUE --tag VALUE [OPTIONS]
  Windows       create-deployment.bat --name VALUE --image VALUE --tag VALUE [OPTIONS]
  PowerShell    .\create-deployment.ps1 --name VALUE --image VALUE --tag VALUE [OPTIONS]

REQUIRED ARGUMENTS
  --name VALUE          Deployment name
  --image VALUE         Container image, without the tag
  --tag VALUE           Container image tag (never 'latest' for real
                        deployments)

OPTIONAL ARGUMENTS
  --replicas VALUE      Number of replicas [default: 1]
  --port VALUE          Container port to expose
  --env VALUE           Environment variable as KEY=VALUE (repeatable; never
                        put passwords here)
  --configmap VALUE     Load every key of this ConfigMap as environment
                        variables
  --secret VALUE        Load every key of this Secret as environment
                        variables
  --service-account VALUE
                        Service account name
  --cpu-request VALUE   CPU request [default: 100m]
  --cpu-limit VALUE     CPU limit (default: none, to avoid throttling)
  --memory-request VALUE
                        Memory request [default: 128Mi]
  --memory-limit VALUE  Memory limit [default: 256Mi]
  --startup-path VALUE  HTTP path of the startup probe
  --readiness-path VALUE
                        HTTP path of the readiness probe
  --liveness-path VALUE HTTP path of the liveness probe
  --probe-port VALUE    Port used by the probes (default: --port)
  --image-pull-policy VALUE
                        Image pull policy [default: profile
                        IMAGE_PULL_POLICY]
  --image-pull-secret VALUE
                        Name of a registry Secret
  --label VALUE         Label as KEY=VALUE (repeatable)
  --annotation VALUE    Annotation as KEY=VALUE (repeatable)
  --node-selector VALUE Node label the pods require, as KEY=VALUE
                        (repeatable)
  --toleration-key VALUE
                        Tolerate nodes tainted with this key
  --toleration-value VALUE
                        Taint value to tolerate (default: any)
  --toleration-effect VALUE
                        Taint effect to tolerate [default: NoSchedule]
  --anti-affinity       Prefer to place replicas on different nodes
  --spread-zones        Spread replicas across availability zones
  --pvc VALUE           Mount this PersistentVolumeClaim
  --mount-path VALUE    Where to mount the claim [default: /data]
  --max-surge VALUE     Rolling update: extra pods allowed (number or
                        percent) [default: 25%]
  --max-unavailable VALUE
                        Rolling update: pods that may be unavailable (number
                        or percent) [default: 0]
  --run-as-user VALUE   Numeric user ID the container runs as (never 0)
                        [default: 10001]
  --read-only-root      Mount the root filesystem read-only (adds a writable
                        /tmp)
  --wait                Wait until the rollout is complete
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
    ./create-deployment.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --replicas 2 --port 8080
    ./create-deployment.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --port 8080 --readiness-path /actuator/health/readiness --liveness-path /actuator/health/liveness --env SPRING_PROFILES_ACTIVE=kind --dry-run
    ./create-deployment.sh --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --configmap demo-config --secret demo-credentials --anti-affinity --spread-zones --wait
  Windows
    create-deployment.bat --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --replicas 2 --port 8080
    create-deployment.bat --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --port 8080 --readiness-path /actuator/health/readiness --liveness-path /actuator/health/liveness --env SPRING_PROFILES_ACTIVE=kind --dry-run
    create-deployment.bat --namespace demo --name grocery-api --image registry.example.com/grocery-api --tag 1.0.0 --configmap demo-config --secret demo-credentials --anti-affinity --spread-zones --wait

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl apply -f <generated manifest: Deployment>
  kubectl rollout status deployment/<name> --timeout=<timeout>s

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  Running it again with other options updates the Deployment (kubectl
  apply).
  Security defaults: non-root user, no privilege escalation, all
  capabilities dropped, RuntimeDefault seccomp. These satisfy the
  'restricted' Pod Security level.
  Passwords do not belong in --env. Put them in a Secret and use --secret.
  For anything this script has no option for, use the Helm chart in
  helm/java-application or apply-deployment with your own manifest.

REQUIRED DEPENDENCIES
  kubectl

REQUIRED PERMISSIONS
  get, create, patch deployment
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
  apply-deployment, create-clusterip-service, wait-for-deployment,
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
  docs/02-Kubernetes-Basics.md
  https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
  https://kubernetes.io/docs/concepts/workloads/controllers/job/
  https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
============================================================
'@
Initialize-Tk @{ Name = 'create-deployment'; Purpose = 'Create or update a Deployment from command-line options, with safe defaults.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'name' 'value' '' 'k8sname' 1 'Deployment name'
Add-TkArg 'image' 'value' '' 'image' 1 'Container image, without the tag'
Add-TkArg 'tag' 'value' '' 'name' 1 'Container image tag (never ''latest'' for real deployments)'
Add-TkArg 'replicas' 'value' '1' 'int' 0 'Number of replicas'
Add-TkArg 'port' 'value' '' 'port' 0 'Container port to expose'
Add-TkArg 'env' 'multi' '' 'kv' 0 'Environment variable as KEY=VALUE (repeatable; never put passwords here)'
Add-TkArg 'configmap' 'value' '' 'k8sname' 0 'Load every key of this ConfigMap as environment variables'
Add-TkArg 'secret' 'value' '' 'k8sname' 0 'Load every key of this Secret as environment variables'
Add-TkArg 'service-account' 'value' '' 'k8sname' 0 'Service account name'
Add-TkArg 'cpu-request' 'value' '100m' 'quantity' 0 'CPU request'
Add-TkArg 'cpu-limit' 'value' '' 'quantity' 0 'CPU limit (default: none, to avoid throttling)'
Add-TkArg 'memory-request' 'value' '128Mi' 'quantity' 0 'Memory request'
Add-TkArg 'memory-limit' 'value' '256Mi' 'quantity' 0 'Memory limit'
Add-TkArg 'startup-path' 'value' '' 'path-abs' 0 'HTTP path of the startup probe'
Add-TkArg 'readiness-path' 'value' '' 'path-abs' 0 'HTTP path of the readiness probe'
Add-TkArg 'liveness-path' 'value' '' 'path-abs' 0 'HTTP path of the liveness probe'
Add-TkArg 'probe-port' 'value' '' 'port' 0 'Port used by the probes (default: --port)'
Add-TkArg 'image-pull-policy' 'value' '@CFG:IMAGE_PULL_POLICY' 'enum:IfNotPresent,Always,Never' 0 'Image pull policy'
Add-TkArg 'image-pull-secret' 'value' '' 'k8sname' 0 'Name of a registry Secret'
Add-TkArg 'label' 'multi' '' 'kv' 0 'Label as KEY=VALUE (repeatable)'
Add-TkArg 'annotation' 'multi' '' 'kv' 0 'Annotation as KEY=VALUE (repeatable)'
Add-TkArg 'node-selector' 'multi' '' 'kv' 0 'Node label the pods require, as KEY=VALUE (repeatable)'
Add-TkArg 'toleration-key' 'value' '' 'str' 0 'Tolerate nodes tainted with this key'
Add-TkArg 'toleration-value' 'value' '' 'str' 0 'Taint value to tolerate (default: any)'
Add-TkArg 'toleration-effect' 'value' 'NoSchedule' 'enum:NoSchedule,PreferNoSchedule,NoExecute' 0 'Taint effect to tolerate'
Add-TkArg 'anti-affinity' 'flag' '' '' 0 'Prefer to place replicas on different nodes'
Add-TkArg 'spread-zones' 'flag' '' '' 0 'Spread replicas across availability zones'
Add-TkArg 'pvc' 'value' '' 'k8sname' 0 'Mount this PersistentVolumeClaim'
Add-TkArg 'mount-path' 'value' '/data' 'path-abs' 0 'Where to mount the claim'
Add-TkArg 'max-surge' 'value' '25%' 'str' 0 'Rolling update: extra pods allowed (number or percent)'
Add-TkArg 'max-unavailable' 'value' '0' 'str' 0 'Rolling update: pods that may be unavailable (number or percent)'
Add-TkArg 'run-as-user' 'value' '10001' 'posint' 0 'Numeric user ID the container runs as (never 0)'
Add-TkArg 'read-only-root' 'flag' '' '' 0 'Mount the root filesystem read-only (adds a writable /tmp)'
Add-TkArg 'wait' 'flag' '' '' 0 'Wait until the rollout is complete'
Add-TkArg 'namespace' 'value' '@CFG:DEFAULT_NAMESPACE' 'label' 0 'Namespace to use (default: profile value, else the context namespace)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_deployment_manifest = (@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: %{name}
  labels:
    app.kubernetes.io/name: %{name}
    app.kubernetes.io/managed-by: k8s-platform-toolkit
    %{k}: %{v|q}                                              #*label
  annotations:                                                #?annotation
    %{k}: %{v|q}                                              #*annotation
spec:
  replicas: %{replicas|int}
  revisionHistoryLimit: 5
  selector:
    matchLabels:
      app.kubernetes.io/name: %{name}
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: %{max-surge}
      maxUnavailable: %{max-unavailable}
  template:
    metadata:
      labels:
        app.kubernetes.io/name: %{name}
        %{k}: %{v|q}                                          #*label
    spec:
      serviceAccountName: %{service-account}                 #?service-account
      automountServiceAccountToken: false                    #?!service-account
      imagePullSecrets:                                      #?image-pull-secret
        - name: %{image-pull-secret}                         #?image-pull-secret
      securityContext:
        runAsNonRoot: true
        runAsUser: %{run-as-user|int}
        seccompProfile:
          type: RuntimeDefault
      nodeSelector:                                          #?node-selector
        %{k}: %{v|q}                                         #*node-selector
      tolerations:                                           #?toleration-key
        - key: %{toleration-key|q}                           #?toleration-key
          operator: Exists                                   #?toleration-key,!toleration-value
          operator: Equal                                    #?toleration-key,toleration-value
          value: %{toleration-value|q}                       #?toleration-key,toleration-value
          effect: %{toleration-effect}                       #?toleration-key
      affinity:                                              #?anti-affinity
        podAntiAffinity:                                     #?anti-affinity
          preferredDuringSchedulingIgnoredDuringExecution:   #?anti-affinity
            - weight: 100                                    #?anti-affinity
              podAffinityTerm:                               #?anti-affinity
                topologyKey: kubernetes.io/hostname          #?anti-affinity
                labelSelector:                               #?anti-affinity
                  matchLabels:                               #?anti-affinity
                    app.kubernetes.io/name: %{name}          #?anti-affinity
      topologySpreadConstraints:                             #?spread-zones
        - maxSkew: 1                                         #?spread-zones
          topologyKey: topology.kubernetes.io/zone           #?spread-zones
          whenUnsatisfiable: ScheduleAnyway                  #?spread-zones
          labelSelector:                                     #?spread-zones
            matchLabels:                                     #?spread-zones
              app.kubernetes.io/name: %{name}                #?spread-zones
      containers:
        - name: app
          image: %{image}:%{tag}
          imagePullPolicy: %{image-pull-policy}
          ports:                                             #?port
            - name: http                                     #?port
              containerPort: %{port|int}                     #?port
          env:                                               #?env
            - {name: %{k|q}, value: %{v|q}}                  #*env
          envFrom:                                           #?configmap|secret
            - configMapRef: {name: %{configmap}}             #?configmap
            - secretRef: {name: %{secret}}                   #?secret
          resources:
            requests:
              cpu: %{cpu-request|q}
              memory: %{memory-request|q}
            limits:
              cpu: %{cpu-limit|q}                            #?cpu-limit
              memory: %{memory-limit|q}
          startupProbe:                                      #?startup-path
            httpGet: {path: %{startup-path|q}, port: %{probe-port|int}}     #?startup-path
            periodSeconds: 5                                 #?startup-path
            failureThreshold: 30                             #?startup-path
          readinessProbe:                                    #?readiness-path
            httpGet: {path: %{readiness-path|q}, port: %{probe-port|int}}   #?readiness-path
            periodSeconds: 10                                #?readiness-path
            failureThreshold: 3                              #?readiness-path
          livenessProbe:                                     #?liveness-path
            httpGet: {path: %{liveness-path|q}, port: %{probe-port|int}}    #?liveness-path
            periodSeconds: 10                                #?liveness-path
            failureThreshold: 3                              #?liveness-path
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true                     #?read-only-root
            capabilities:
              drop: ["ALL"]
          volumeMounts:                                      #?pvc|read-only-root
            - {name: data, mountPath: %{mount-path|q}}       #?pvc
            - {name: tmp, mountPath: /tmp}                   #?read-only-root
      volumes:                                               #?pvc|read-only-root
        - name: data                                         #?pvc
          persistentVolumeClaim: {claimName: %{pvc}}         #?pvc
        - name: tmp                                          #?read-only-root
          emptyDir: {}                                       #?read-only-root
'@) -replace "`r", ''

function Invoke-Main {
    if ("$($Opt['tag'])" -ceq 'latest') {
        Invoke-TkWarn @('The tag ''latest'' is not a version: you cannot tell what is running and rollbacks do not work. Use a fixed tag.')
    }
    if (-not $Opt['probe-port']) { $Opt['probe-port'] = "$($Opt['port'])" }
    if (($Opt['startup-path']) -or ($Opt['readiness-path']) -or ($Opt['liveness-path'])) {
        Invoke-TkRequire @('probe-port')
    }
    Invoke-TkApply @($Tpl_deployment_manifest)
    if (($Opt['wait']) -and (-not $Opt['dry-run'])) {
        Invoke-TkRolloutWait @("deployment/$($Opt['name'])")
    }
}

Start-Tk { Invoke-Main }
