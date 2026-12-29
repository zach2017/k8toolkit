#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2016
# =============================================================================
# install-redis.sh - Install a small Redis (one pod, password required, no persistence) for demonstrations.
#
# Category  : 48-optional-components (Optional components)
# Operation : CHANGE (modifies resources)
# Help      : ./install-redis.sh --help
#
# Generated from registry/48-optional-components.yaml by tools/generate.py.
# To change this script, edit the registry entry (or the shared library in
# lib/bash) and run tools/generate.py again.
# =============================================================================
TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../lib/bash/tk.sh
. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"

TK_NAME='install-redis'
TK_PURPOSE='Install a small Redis (one pod, password required, no persistence) for demonstrations.'
TK_DEPS='kubectl'
IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true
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
TK_HELP_EOF

tk_begin
tk_arg image value '' 'image' 0 'Container image (default: the pinned Docker Official Image)'
tk_arg dry-run flag '' '' 0 'Preview the change without applying it'
tk_arg timeout value '@CFG:DEFAULT_TIMEOUT' 'duration' 0 'Time limit, for example 120 or 5m'
tk_arg context value '@CFG:KUBE_CONTEXT' 'ctx' 0 'Kubernetes context (default: profile value, else the current context)'
tk_arg kubeconfig value '' 'file' 0 'Path to a kubeconfig file'
tk_parse "$@"

IFS= read -r -d '' TPL_redis <<'TK_BLOCK_EOF' || true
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
TK_BLOCK_EOF
TPL_redis="${TPL_redis%$'\n'}"

main() {
  local _i _k _v
  [ -z "${OPT_IMAGE}" ] && OPT_IMAGE="$(tk_value 'VER.redis.image')"
  if ! tk_ok fn tk_image_pinned "${OPT_IMAGE}"; then
    tk_fail 8 "The image '${OPT_IMAGE}' has no fixed tag or digest. Pin it, never 'latest'."
  fi
  OPT_RNS="$(tk_value 'VER.redis.namespace')"
  OPT_NSMISSING=''
  if ! tk_ok k get namespace "${OPT_RNS}" -o name; then
    OPT_NSMISSING=true
  fi
  tk_censure "Namespace ${OPT_RNS}" namespace "${OPT_RNS}"
  if [ -n "${OPT_DRY_RUN}" ] && [ -n "${OPT_NSMISSING}" ]; then
    tk_note "PREVIEW ONLY: namespace ${OPT_RNS} does not exist yet, so the API server cannot check the objects that would be created in it (a Secret redis-auth with a generated password, a Deployment and a Service). Nothing was changed."
  elif tk_ok k get secret redis-auth "--namespace=${OPT_RNS}" -o name; then
    tk_note 'Secret redis-auth exists; its password is kept.'
  else
    tk_censure "Create secret/redis-auth in namespace ${OPT_RNS} (the password follows)" secret generic redis-auth "--namespace=${OPT_RNS}" --from-literal=purpose=demonstration
    if [ -n "${OPT_DRY_RUN}" ]; then
      tk_note 'PREVIEW: a random password would then be stored in the new Secret (value hidden).'
    else
      OPT_GENERATE=32
      tk_secret_patch_file "$(tk_value 'TMP')/redis-password.json" password
      tk_cmutate 'Store a generated password in secret/redis-auth (value hidden)' patch secret redis-auth "--namespace=${OPT_RNS}" --type=merge "--patch-file=$(tk_value 'TMP')/redis-password.json"
    fi
  fi
  if [ -z "${OPT_DRY_RUN}" ] || [ -z "${OPT_NSMISSING}" ]; then
    tk_render_to "$(tk_value 'TMP')/redis.yaml" "${TPL_redis}"
    tk_cmutate "Apply the Redis Deployment and Service in namespace ${OPT_RNS}" apply "--namespace=${OPT_RNS}" "--filename=$(tk_value 'TMP')/redis.yaml"
  fi
}

tk_run main
