# =============================================================================
# install-redis.ps1 - Install a small Redis (one pod, password required, no persistence) for demonstrations.
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : .\install-redis.ps1 --help   (or install-redis.bat /?)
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
  install-redis  (version 1.0.0, category 48-optional-components)

PURPOSE
  Install a small Redis (one pod, password required, no persistence) for
  demonstrations.

SIMPLE EXPLANATION
  Optional components are like extra counters a store may add (a coffee bar,
  a pharmacy): useful, but the store runs without them. This script installs
  the pinned version of the optional components with Helm and waits until it
  is ready.

WHEN TO USE
  - The component is not installed yet.

USAGE
  Linux/macOS   ./install-redis.sh [OPTIONS]
  Windows       install-redis.bat [OPTIONS]
  PowerShell    .\install-redis.ps1 [OPTIONS]

REQUIRED ARGUMENTS
  (none)

OPTIONAL ARGUMENTS
  --image VALUE         Container image (default: the pinned Docker Official
                        Image)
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
    ./install-redis.sh --dry-run
    ./install-redis.sh
  Windows
    install-redis.bat --dry-run
    install-redis.bat

EXPECTED OUTPUT
  A banner on standard error that names the action, context, cluster and
  namespace.
  Then the tool output and a "Done:" line, or the dry-run result when
  --dry-run is used.

WHAT IT RUNS
  kubectl get namespace <rns> -o name
  kubectl create namespace <rns> --dry-run=client -o yaml | kubectl apply -f -
  kubectl get secret redis-auth --namespace=<rns> -o name
  kubectl create secret generic redis-auth --namespace=<rns> --from-literal=purpose=demonstration
  --dry-run=client -o yaml | kubectl apply -f -
  kubectl patch secret redis-auth --namespace=<rns> --type=merge
  --patch-file=<tmp>/redis-password.json (adds --dry-run=server with --dry-run)
  kubectl apply --namespace=<rns> --filename=<tmp>/redis.yaml (adds --dry-run=server with --dry-run)

SAFETY
  CHANGE operation. It modifies resources in the target cluster or system.
  Changes cluster resources: yes.
  Possible downtime: none.
  Administrator permissions: not required.
  A demonstration set-up: one replica, no redundancy. Do not put data you
  need into it.
  Redis requires the password from the Secret redis-auth (key password). The
  container writes it into a private configuration file at start, so it does
  not appear in the process list.
  Runs as a non-root user with a read-only root file system; data is kept in
  memory and temporary storage only.
  Inside the cluster: redis.cache.svc:6379 (the namespace comes from
  config/versions.yaml).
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
  get, create, patch on the applied resources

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
  get-redis-status, uninstall-redis, get-optional-components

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
Initialize-Tk @{ Name = 'install-redis'; Purpose = 'Install a small Redis (one pod, password required, no persistence) for demonstrations.'; Deps = 'kubectl' } $TkHelp
Add-TkArg 'image' 'value' '' 'image' 0 'Container image (default: the pinned Docker Official Image)'
Add-TkArg 'dry-run' 'flag' '' '' 0 'Preview the change without applying it'
Add-TkArg 'timeout' 'value' '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
Add-TkArg 'context' 'value' '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
Add-TkArg 'kubeconfig' 'value' '' 'file' 0 'Path to a kubeconfig file'
Read-TkArgs $args
$Opt = $global:TkOpt

$Tpl_redis = (@'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: redis
  labels:
    app.kubernetes.io/name: redis
    app.kubernetes.io/part-of: k8s-platform-toolkit
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app.kubernetes.io/name: redis
  template:
    metadata:
      labels:
        app.kubernetes.io/name: redis
        app.kubernetes.io/part-of: k8s-platform-toolkit
    spec:
      automountServiceAccountToken: false
      securityContext:
        runAsNonRoot: true
        runAsUser: 999
        runAsGroup: 999
        fsGroup: 999
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: redis
          image: %{image}
          imagePullPolicy: IfNotPresent
          command:
            - sh
            - -c
            - 'umask 077; printf "requirepass %s\nsave \"\"\nappendonly no\ndir /data\n" "$REDIS_PASSWORD" > /tmp/redis.conf; exec redis-server /tmp/redis.conf'
          ports:
            - {name: redis, containerPort: 6379}
          env:
            - name: REDIS_PASSWORD
              valueFrom:
                secretKeyRef: {name: redis-auth, key: password}
          readinessProbe:
            tcpSocket: {port: redis}
            periodSeconds: 10
          livenessProbe:
            tcpSocket: {port: redis}
            periodSeconds: 20
          resources:
            requests: {cpu: 50m, memory: 64Mi}
            limits: {memory: 256Mi}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
          volumeMounts:
            - {name: data, mountPath: /data}
            - {name: tmp, mountPath: /tmp}
      volumes:
        - name: data
          emptyDir: {}
        - name: tmp
          emptyDir: {medium: Memory}
---
apiVersion: v1
kind: Service
metadata:
  name: redis
  labels:
    app.kubernetes.io/name: redis
    app.kubernetes.io/part-of: k8s-platform-toolkit
    app.kubernetes.io/managed-by: k8s-platform-toolkit
spec:
  type: ClusterIP
  selector:
    app.kubernetes.io/name: redis
  ports:
    - {name: tcp-redis, port: 6379, targetPort: redis}
'@) -replace "`r", ''

function Invoke-Main {
    if (-not $Opt['image']) { $Opt['image'] = "$(Get-TkVal 'VER.redis.image')" }
    if (-not (Test-TkOk @('fn', 'tk_image_pinned', "$($Opt['image'])"))) {
        Invoke-TkFail @('8', "The image '$($Opt['image'])' has no fixed tag or digest. Pin it, never 'latest'.")
    }
    $Opt['rns'] = "$(Get-TkVal 'VER.redis.namespace')"
    $Opt['nsmissing'] = ''
    if (-not (Test-TkOk @('k', 'get', 'namespace', "$($Opt['rns'])", '-o', 'name'))) {
        $Opt['nsmissing'] = 'true'
    }
    Invoke-TkCensure @("Namespace $($Opt['rns'])", 'namespace', "$($Opt['rns'])")
    if (($Opt['dry-run']) -and ($Opt['nsmissing'])) {
        Invoke-TkNote @("PREVIEW ONLY: namespace $($Opt['rns']) does not exist yet, so the API server cannot check the objects that would be created in it (a Secret redis-auth with a generated password, a Deployment and a Service). Nothing was changed.")
    } elseif ((Test-TkOk @('k', 'get', 'secret', 'redis-auth', "--namespace=$($Opt['rns'])", '-o', 'name'))) {
        Invoke-TkNote @('Secret redis-auth exists; its password is kept.')
    } else {
        Invoke-TkCensure @("Create secret/redis-auth in namespace $($Opt['rns']) (the password follows)", 'secret', 'generic', 'redis-auth', "--namespace=$($Opt['rns'])", '--from-literal=purpose=demonstration')
        if ($Opt['dry-run']) {
            Invoke-TkNote @('PREVIEW: a random password would then be stored in the new Secret (value hidden).')
        } else {
            $Opt['generate'] = '32'
            Invoke-TkSecretPatchFile @("$(Get-TkVal 'TMP')/redis-password.json", 'password')
            Invoke-TkCmutate @('Store a generated password in secret/redis-auth (value hidden)', 'patch', 'secret', 'redis-auth', "--namespace=$($Opt['rns'])", '--type=merge', "--patch-file=$(Get-TkVal 'TMP')/redis-password.json")
        }
    }
    if ((-not $Opt['dry-run']) -or (-not $Opt['nsmissing'])) {
        Invoke-TkRenderTo @("$(Get-TkVal 'TMP')/redis.yaml", $Tpl_redis)
        Invoke-TkCmutate @("Apply the Redis Deployment and Service in namespace $($Opt['rns'])", 'apply', "--namespace=$($Opt['rns'])", "--filename=$(Get-TkVal 'TMP')/redis.yaml")
    }
}

Start-Tk { Invoke-Main }
