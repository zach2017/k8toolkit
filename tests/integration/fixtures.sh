#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# fixtures.sh - create the sample resources that the help examples refer to
# (namespace demo, deployment grocery-api, ...) plus a few deliberately broken
# pods, so that every read-only script has something real to show.
# Run against the TEST control plane only. Usage: fixtures.sh apply|delete
# ---------------------------------------------------------------------------
set -u
ACTION="${1:-apply}"
if [ "$ACTION" = delete ]; then
  kubectl delete namespace demo other --ignore-not-found --wait=false
  exit 0
fi
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Namespace
metadata:
  name: demo
  labels: {istio-injection: enabled, pod-security.kubernetes.io/enforce: baseline, app.kubernetes.io/managed-by: k8s-platform-toolkit}
---
apiVersion: v1
kind: Namespace
metadata: {name: other}
---
apiVersion: v1
kind: ServiceAccount
metadata: {name: grocery-api, namespace: demo}
---
apiVersion: v1
kind: ConfigMap
metadata: {name: demo-config, namespace: demo}
data: {greeting: hello, mode: demo}
---
apiVersion: v1
kind: Secret
metadata: {name: demo-credentials, namespace: demo}
type: Opaque
stringData: {username: demo, password: not-a-real-secret}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grocery-api
  namespace: demo
  labels: {app: grocery-api, app.kubernetes.io/name: grocery-api}
spec:
  replicas: 2
  selector: {matchLabels: {app: grocery-api}}
  template:
    metadata: {labels: {app: grocery-api, version: v1}}
    spec:
      serviceAccountName: grocery-api
      containers:
        - name: api
          image: registry.example.com/grocery-api:1.0.0
          ports: [{name: http, containerPort: 8080}]
          env: [{name: SPRING_PROFILES_ACTIVE, value: kind}]
          envFrom: [{configMapRef: {name: demo-config}}]
          resources: {requests: {cpu: 100m, memory: 128Mi}, limits: {cpu: 500m, memory: 256Mi}}
          readinessProbe: {httpGet: {path: /actuator/health/readiness, port: 8080}, periodSeconds: 10}
          livenessProbe: {httpGet: {path: /actuator/health/liveness, port: 8080}, periodSeconds: 10}
          startupProbe: {httpGet: {path: /actuator/health, port: 8080}, failureThreshold: 30}
          securityContext: {runAsNonRoot: true, runAsUser: 10001, allowPrivilegeEscalation: false, readOnlyRootFilesystem: true, capabilities: {drop: [ALL]}}
          volumeMounts: [{name: tmp, mountPath: /tmp}, {name: data, mountPath: /data}]
      volumes:
        - {name: tmp, emptyDir: {}}
        - {name: data, persistentVolumeClaim: {claimName: demo-data}}
---
apiVersion: v1
kind: Pod
metadata:
  name: grocery-api-7d9f8b6c5-x2x4q
  namespace: demo
  labels: {app: grocery-api, version: v1}
spec:
  serviceAccountName: grocery-api
  containers:
    - name: api
      image: registry.example.com/grocery-api:1.0.0
      ports: [{name: http, containerPort: 8080}]
      readinessProbe: {httpGet: {path: /actuator/health/readiness, port: 8080}}
      resources: {requests: {cpu: 100m, memory: 128Mi}, limits: {cpu: 500m, memory: 256Mi}}
---
apiVersion: v1
kind: Service
metadata: {name: grocery-api, namespace: demo, labels: {app: grocery-api}}
spec:
  selector: {app: grocery-api}
  ports: [{name: http, port: 8080, targetPort: 8080}]
---
apiVersion: v1
kind: Service
metadata: {name: orphan, namespace: demo}
spec:
  selector: {app: nothing-matches}
  ports: [{name: http, port: 80, targetPort: 8080}]
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: demo-data, namespace: demo}
spec:
  accessModes: [ReadWriteOnce]
  resources: {requests: {storage: 1Gi}}
---
apiVersion: v1
kind: Pod
metadata: {name: crash, namespace: demo, labels: {app: crash}, annotations: {tk.test/simulate: crashloop}}
spec: {containers: [{name: crash, image: "busybox:1.37.0"}]}
---
apiVersion: v1
kind: Pod
metadata: {name: pullerr, namespace: demo, labels: {app: pullerr}, annotations: {tk.test/simulate: imagepull}}
spec: {containers: [{name: pullerr, image: "nosuch.example.com/app:1"}]}
---
apiVersion: v1
kind: Pod
metadata: {name: oomer, namespace: demo, labels: {app: oomer}, annotations: {tk.test/simulate: oom}}
spec: {containers: [{name: oomer, image: "busybox:1.37.0", resources: {limits: {memory: 64Mi}}}]}
---
apiVersion: v1
kind: Pod
metadata: {name: stuck-pending, namespace: demo, labels: {app: stuck-pending}}
spec:
  nodeSelector: {disk: ssd-that-no-node-has}
  containers: [{name: app, image: "busybox:1.37.0"}]
---
apiVersion: v1
kind: Pod
metadata: {name: privileged-tool, namespace: other, labels: {app: privileged-tool}}
spec:
  hostNetwork: true
  containers:
    - name: tool
      image: "busybox:1.37.0"
      securityContext: {privileged: true, runAsUser: 0}
      volumeMounts: [{name: host, mountPath: /host}]
  volumes: [{name: host, hostPath: {path: /var/log}}]
---
apiVersion: v1
kind: PersistentVolume
metadata: {name: demo-pv}
spec:
  capacity: {storage: 1Gi}
  accessModes: [ReadWriteOnce]
  storageClassName: standard
  persistentVolumeReclaimPolicy: Retain
  hostPath: {path: /tmp/tk-demo-pv}
---
apiVersion: batch/v1
kind: Job
metadata: {name: demo-job, namespace: demo}
spec:
  template:
    spec:
      restartPolicy: Never
      containers: [{name: job, image: "busybox:1.37.0", command: ["true"]}]
---
apiVersion: batch/v1
kind: CronJob
metadata: {name: nightly-report, namespace: demo}
spec:
  schedule: "0 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: Never
          containers: [{name: report, image: "busybox:1.37.0", command: ["true"]}]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: default-deny, namespace: demo}
spec: {podSelector: {}, policyTypes: [Ingress]}
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata: {name: demo-ingress, namespace: demo}
spec:
  rules:
    - host: app.demo.local
      http: {paths: [{path: /, pathType: Prefix, backend: {service: {name: grocery-api, port: {number: 8080}}}}]}
---
apiVersion: v1
kind: ResourceQuota
metadata: {name: demo-quota, namespace: demo}
spec: {hard: {pods: "50", requests.cpu: "8", requests.memory: 16Gi}}
---
apiVersion: v1
kind: LimitRange
metadata: {name: demo-limits, namespace: demo}
spec:
  limits: [{type: Container, default: {cpu: 500m, memory: 256Mi}, defaultRequest: {cpu: 100m, memory: 128Mi}}]
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata: {name: grocery-api, namespace: demo}
spec:
  scaleTargetRef: {apiVersion: apps/v1, kind: Deployment, name: grocery-api}
  minReplicas: 2
  maxReplicas: 5
  metrics: [{type: Resource, resource: {name: cpu, target: {type: Utilization, averageUtilization: 70}}}]
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: grocery-api, namespace: demo}
spec: {minAvailable: 1, selector: {matchLabels: {app: grocery-api}}}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: {name: read-only-developer, namespace: demo}
rules: [{apiGroups: ["", apps], resources: [pods, pods/log, deployments, services, events], verbs: [get, list, watch]}]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: {name: read-only-developer, namespace: demo}
subjects: [{kind: User, name: tk-viewer, apiGroup: rbac.authorization.k8s.io}]
roleRef: {kind: Role, name: read-only-developer, apiGroup: rbac.authorization.k8s.io}
---
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata: {name: standard, annotations: {storageclass.kubernetes.io/is-default-class: "true"}}
provisioner: example.com/none
volumeBindingMode: Immediate
YAML
