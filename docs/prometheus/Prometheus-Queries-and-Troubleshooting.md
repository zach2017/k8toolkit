# Prometheus Queries and Troubleshooting

> Ready-made questions for Prometheus about every part of the platform. Each query is explained with the same ten points, including the one people forget: what it means when nothing comes back.

## Read this first

**A number that is missing is not a number that is zero.** If a query returns nothing, the thing you asked about may be healthy - or Prometheus may not be reading it at all. This toolkit never treats missing metrics as proof that something is healthy, and neither should you. Every query below says what "no data" means for it.

**Picture it.** In a grocery store, an empty complaints box can mean happy customers - or that the box fell behind the counter. Check that the box is on the counter first. In a school, an attendance sheet with no absences is good news only if the sheet was handed out.

**How the queries were checked.** Metric names and labels follow the components pinned in `config/versions.yaml`: kube-state-metrics and node-exporter from the kube-prometheus-stack chart, the kubelet's cAdvisor, Istio's standard metrics, KEDA's operator metrics, Keycloak's built-in metrics, Micrometer in Spring Boot, the PostgreSQL exporter and cert-manager. The syntax of every query was checked with a PromQL parser. The queries were **not** run against a live Prometheus before delivery (see `TEST-RESULTS.md`): run each one in your cluster once and compare with the "expected results" line.

## How to run a query

```bash
# One answer for "now":
./scripts/34-prometheus/query-prometheus.sh --query 'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))'
# A series over time, as CSV:
./scripts/34-prometheus/query-prometheus-range.sh --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m --output csv
```

```bat
rem Windows: use double quotes around the query.
scripts\34-prometheus\query-prometheus.bat --query "count by (job) (up == 0)"
```

The scripts reach Prometheus through a port-forward to its Service, or through `PROMETHEUS_URL` when you set it. Put the query in single quotes on Linux and macOS, so that the shell leaves `{`, `"` and `$` alone.

## Before you trust any query

1. Is Prometheus running? `./scripts/34-prometheus/get-prometheus-status.sh`
2. Does it read the part you ask about? `./scripts/34-prometheus/check-prometheus-targets.sh`
3. Does the metric exist at all? Ask for it without filters, for example `count(istio_requests_total)`.
4. Only then add filters and read the result.

## The queries

| Topic | Queries |
|---|---|
| [Cluster health](#cluster-health) | 2 |
| [Node readiness](#node-readiness) | 1 |
| [Node CPU](#node-cpu) | 1 |
| [Node memory](#node-memory) | 1 |
| [Pod CPU](#pod-cpu) | 1 |
| [Pod memory](#pod-memory) | 1 |
| [Pod restarts](#pod-restarts) | 1 |
| [CrashLoopBackOff](#crashloopbackoff) | 1 |
| [Pending pods](#pending-pods) | 1 |
| [Failed pods](#failed-pods) | 1 |
| [Deployment availability](#deployment-availability) | 1 |
| [Replica counts](#replica-counts) | 1 |
| [Container throttling](#container-throttling) | 1 |
| [Persistent volume usage](#persistent-volume-usage) | 1 |
| [Network traffic](#network-traffic) | 1 |
| [HTTP request rate](#http-request-rate) | 1 |
| [HTTP error rate](#http-error-rate) | 1 |
| [HTTP latency](#http-latency) | 1 |
| [Istio request volume](#istio-request-volume) | 1 |
| [Istio mTLS traffic](#istio-mtls-traffic) | 1 |
| [Istio response codes](#istio-response-codes) | 1 |
| [Istio gateway errors](#istio-gateway-errors) | 1 |
| [Istio destination services](#istio-destination-services) | 1 |
| [Keycloak metrics](#keycloak-metrics) | 2 |
| [Java JVM memory](#java-jvm-memory) | 1 |
| [Java garbage collection](#java-garbage-collection) | 1 |
| [Java application requests](#java-application-requests) | 2 |
| [Java application exceptions](#java-application-exceptions) | 2 |
| [KEDA scaler activity](#keda-scaler-activity) | 2 |
| [KEDA errors](#keda-errors) | 2 |
| [HPA scaling](#hpa-scaling) | 2 |
| [PostgreSQL metrics](#postgresql-metrics) | 2 |
| [Certificate expiration](#certificate-expiration) | 1 |

### Cluster health

```promql
count by (job) (up == 0)
```

| | |
|---|---|
| **What it measures** | How many targets of each job Prometheus could not read at its last try. |
| **Why it matters** | A target that cannot be read is a blind spot: every other query silently loses that part of the system. |
| **Metric source** | Prometheus itself. It writes one `up` series for every target it tries to read. |
| **Exporter needed** | None. Every Prometheus has it. |
| **Labels in the result** | `job` |
| **Expected result** | No rows at all: every target answered. |
| **Warning signs** | Any row. The job name tells you which part is dark. |
| **What to do** | Open the target list and read the error next to the target that is down. |
| **What "no data" means** | Here "no data" is the GOOD answer - but only if `count(up)` is greater than zero. Run that first. |
| **Related scripts** | `check-prometheus-targets`, `check-prometheus-scraping`, `get-cluster-health` |

```promql
sum(rate(apiserver_request_total{code=~"5.."}[5m])) / sum(rate(apiserver_request_total[5m]))
```

| | |
|---|---|
| **What it measures** | The share of requests to the Kubernetes API that ended with a server error in the last five minutes. |
| **Why it matters** | Everything in the cluster talks to the API server. When it struggles, deployments, scaling and kubectl all struggle. |
| **Metric source** | The Kubernetes API server (`/metrics`). |
| **Exporter needed** | None. The monitoring stack scrapes the API server directly. |
| **Labels in the result** | none after `sum` (inside: `verb`, `resource`, `code`) |
| **Expected result** | A number very close to 0. |
| **Warning signs** | Above 0.01 (one percent) for more than a few minutes. |
| **What to do** | Look at the control plane; on a managed cluster open a ticket with the provider. |
| **What "no data" means** | On managed clusters the API server may not be scrapeable. That is not a sign of health; use the provider's monitoring for the control plane. |
| **Related scripts** | `get-control-plane-status`, `check-api-server`, `diagnose-cluster` |

### Node readiness

```promql
kube_node_status_condition{condition="Ready",status="true"} == 0
```

| | |
|---|---|
| **What it measures** | Nodes that are currently NOT ready. |
| **Why it matters** | Pods on a node that is not ready are moved away after a few minutes; until then they may be unreachable. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `node`, `condition`, `status` |
| **Expected result** | No rows. |
| **Warning signs** | Any row: that node is not ready. |
| **What to do** | Describe the node and read its conditions and events. |
| **What "no data" means** | No rows is the good answer here. To be sure the metric exists at all, run `count(kube_node_status_condition)`. |
| **Related scripts** | `get-not-ready-nodes`, `get-node-conditions`, `diagnose-node` |

### Node CPU

```promql
1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))
```

| | |
|---|---|
| **What it measures** | How busy the processors of each node are, from 0 (idle) to 1 (fully busy). |
| **Why it matters** | A node that is always busy makes every pod on it slow, whatever their own limits say. |
| **Metric source** | node-exporter: one pod per node that reads the node's operating system. |
| **Exporter needed** | node-exporter, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `instance` (the node) |
| **Expected result** | Well below 0.8 most of the time. |
| **Warning signs** | Above 0.9 for a long time. |
| **What to do** | Find the pods that use the CPU; add nodes or move workloads. |
| **What "no data" means** | node-exporter is not running on that node (it may be blocked by a taint or a security policy). |
| **Related scripts** | `get-node-cpu`, `get-node-usage`, `get-cluster-capacity` |

### Node memory

```promql
1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)
```

| | |
|---|---|
| **What it measures** | The share of each node's memory that is in use. |
| **Why it matters** | When a node runs out of memory, the kubelet evicts pods - starting with the ones that have no memory request. |
| **Metric source** | node-exporter: one pod per node that reads the node's operating system. |
| **Exporter needed** | node-exporter, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `instance` (the node) |
| **Expected result** | Below 0.85. |
| **Warning signs** | Above 0.9, or rising steadily over days. |
| **What to do** | Look at which pods use the memory; set requests and limits; add nodes. |
| **What "no data" means** | node-exporter is not running on that node (it may be blocked by a taint or a security policy). |
| **Related scripts** | `get-node-memory`, `get-node-pressure`, `get-pods-without-limits` |

### Pod CPU

```promql
sum by (namespace, pod) (rate(container_cpu_usage_seconds_total{container!="", namespace="demo"}[5m]))
```

| | |
|---|---|
| **What it measures** | CPU cores used by each pod of the namespace `demo`, averaged over five minutes. 0.5 means half a core. |
| **Why it matters** | It shows which pod does the work - and which one burns CPU without reason. |
| **Metric source** | The kubelet on every node (its built-in cAdvisor, `/metrics/cadvisor`). |
| **Exporter needed** | None. The monitoring stack scrapes the kubelets. |
| **Labels in the result** | `namespace`, `pod` (inside: `container`, `image`) |
| **Expected result** | Values near the CPU requests of the pods. |
| **Warning signs** | A pod that sits at its CPU limit, or one that uses CPU while it has no traffic. |
| **What to do** | Compare with the limit; look at throttling (below); profile the application. |
| **What "no data" means** | The kubelets are not scraped (common on locked-down clusters). Resource use is then unknown, not zero. |
| **Related scripts** | `get-pod-cpu`, `get-pod-resource-usage`, `check-deployment-resources` |

### Pod memory

```promql
sum by (namespace, pod) (container_memory_working_set_bytes{container!="", namespace="demo"})
```

| | |
|---|---|
| **What it measures** | Memory in use by each pod, in bytes. This is the number the kernel compares with the limit. |
| **Why it matters** | A container that reaches its memory limit is killed at once (OOMKilled). |
| **Metric source** | The kubelet on every node (its built-in cAdvisor, `/metrics/cadvisor`). |
| **Exporter needed** | None. The monitoring stack scrapes the kubelets. |
| **Labels in the result** | `namespace`, `pod` (inside: `container`) |
| **Expected result** | Stable values below the limits. |
| **Warning signs** | A line that only ever goes up (a leak), or a value close to the limit. |
| **What to do** | Compare with the limit; for Java look at the heap (below). |
| **What "no data" means** | The kubelets are not scraped (common on locked-down clusters). Resource use is then unknown, not zero. |
| **Related scripts** | `get-pod-memory`, `get-oom-killed-pods`, `diagnose-oom` |

### Pod restarts

```promql
sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))
```

| | |
|---|---|
| **What it measures** | How often the containers of each pod restarted in the last 15 minutes. |
| **Why it matters** | A restart means a container ended and was started again. A few after a deployment are normal; steady restarts are not. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `pod` (inside: `container`) |
| **Expected result** | 0 for every pod. |
| **Warning signs** | A value above 0 that keeps coming back. |
| **What to do** | Read the logs of the previous container and its last termination reason. |
| **What "no data" means** | kube-state-metrics is not running or not scraped. Nothing can be concluded about the objects. |
| **Related scripts** | `get-pod-restarts`, `get-restart-history`, `get-previous-logs`, `diagnose-crashloop` |

### CrashLoopBackOff

```promql
kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff"} == 1
```

| | |
|---|---|
| **What it measures** | Containers that are right now waiting in CrashLoopBackOff. |
| **Why it matters** | The container starts, fails, and Kubernetes waits longer and longer before the next try. The application is down. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `pod`, `container`, `reason` |
| **Expected result** | No rows. |
| **Warning signs** | Any row. |
| **What to do** | Read the previous logs: the reason is in the application, not in Kubernetes. |
| **What "no data" means** | No rows is the good answer - if kube-state-metrics is scraped. Check with `count(kube_pod_info)`. |
| **Related scripts** | `get-crashloop-pods`, `get-previous-logs`, `diagnose-crashloop` |

### Pending pods

```promql
sum by (namespace) (kube_pod_status_phase{phase="Pending"})
```

| | |
|---|---|
| **What it measures** | How many pods per namespace are waiting to be placed or started. |
| **Why it matters** | A pending pod does no work. Usually something is missing: capacity, a volume, an image. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace` (inside: `pod`, `phase`) |
| **Expected result** | 0, or a short peak during a deployment. |
| **Warning signs** | A value above 0 for more than a few minutes. |
| **What to do** | Describe the pod and read the scheduler's message. |
| **What "no data" means** | kube-state-metrics is not running or not scraped. Nothing can be concluded about the objects. |
| **Related scripts** | `get-pending-pods`, `diagnose-pending-pod`, `get-cluster-capacity` |

### Failed pods

```promql
sum by (namespace) (kube_pod_status_phase{phase="Failed"})
```

| | |
|---|---|
| **What it measures** | How many pods per namespace ended in failure. |
| **Why it matters** | Failed pods of jobs mean work that was not done; evicted pods show a node under pressure. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace` (inside: `pod`, `phase`) |
| **Expected result** | 0. |
| **Warning signs** | A growing number. |
| **What to do** | Look at why they failed: evicted, deadline exceeded, or an error in the job. |
| **What "no data" means** | kube-state-metrics is not running or not scraped. Nothing can be concluded about the objects. |
| **Related scripts** | `get-failed-pods`, `get-failed-jobs`, `get-termination-reasons` |

### Deployment availability

```promql
kube_deployment_status_replicas_available / kube_deployment_spec_replicas
```

| | |
|---|---|
| **What it measures** | For each Deployment: the share of wanted pods that are available. 1 means all of them. |
| **Why it matters** | This is the simplest "is my application up?" number. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `deployment` |
| **Expected result** | 1 for every Deployment. |
| **Warning signs** | Below 1 for longer than a rollout takes; 0 means the application is down. |
| **What to do** | Look at the rollout and at the pods that are not ready. |
| **What "no data" means** | A Deployment scaled to 0 replicas gives no result (division by zero). Scale-to-zero workloads need the KEDA queries below. |
| **Related scripts** | `get-deployment-status`, `check-deployment-readiness`, `diagnose-deployment` |

### Replica counts

```promql
kube_deployment_status_replicas_unavailable > 0
```

| | |
|---|---|
| **What it measures** | Deployments that have at least one unavailable pod, with the number of such pods. |
| **Why it matters** | It names exactly the Deployments that need attention. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `deployment` |
| **Expected result** | No rows. |
| **Warning signs** | A row that stays. |
| **What to do** | Find out whether pods are pending, crashing or failing their readiness probe. |
| **What "no data" means** | No rows is the good answer - if kube-state-metrics is scraped. |
| **Related scripts** | `get-deployment-replicas`, `get-unhealthy-pods`, `diagnose-probe-failure` |

### Container throttling

```promql
sum by (namespace, pod, container) (rate(container_cpu_cfs_throttled_periods_total[5m])) / sum by (namespace, pod, container) (rate(container_cpu_cfs_periods_total[5m]))
```

| | |
|---|---|
| **What it measures** | The share of time slices in which a container wanted more CPU than its limit allows and was held back. |
| **Why it matters** | A throttled container is slow although the node has free CPU. It looks like a mystery until you see this number. |
| **Metric source** | The kubelet on every node (its built-in cAdvisor, `/metrics/cadvisor`). |
| **Exporter needed** | None. The monitoring stack scrapes the kubelets. |
| **Labels in the result** | `namespace`, `pod`, `container` |
| **Expected result** | Near 0. |
| **Warning signs** | Above 0.25: the container is held back in a quarter of its time slices. |
| **What to do** | Raise the CPU limit or remove it; keep the request. |
| **What "no data" means** | Containers without a CPU limit are never throttled and do not appear. That is expected. |
| **Related scripts** | `check-deployment-resources`, `get-pod-cpu`, `get-pods-without-limits` |

### Persistent volume usage

```promql
kubelet_volume_stats_used_bytes / kubelet_volume_stats_capacity_bytes
```

| | |
|---|---|
| **What it measures** | How full each mounted volume is, from 0 to 1. |
| **Why it matters** | A full volume stops a database at once, and recovering is much harder than preventing it. |
| **Metric source** | The kubelet on every node (`/metrics`). |
| **Exporter needed** | None. The monitoring stack scrapes the kubelets. The storage driver must report volume statistics. |
| **Labels in the result** | `namespace`, `persistentvolumeclaim` |
| **Expected result** | Below 0.8. |
| **Warning signs** | Above 0.85, or a line that will reach 1 within days. |
| **What to do** | Clean up or expand the volume before it is full. |
| **What "no data" means** | The kubelets are not scraped, or the storage driver does not report usage (some drivers do not). |
| **Related scripts** | `check-storage-capacity`, `expand-persistent-volume-claim`, `get-postgresql-storage` |

### Network traffic

```promql
sum by (namespace, pod) (rate(container_network_receive_bytes_total{namespace="demo"}[5m]))
```

| | |
|---|---|
| **What it measures** | Bytes per second received by each pod. Use `container_network_transmit_bytes_total` for sent bytes. |
| **Why it matters** | A sudden jump or drop shows a traffic change before the application numbers do. |
| **Metric source** | The kubelet on every node (its built-in cAdvisor, `/metrics/cadvisor`). |
| **Exporter needed** | None. The monitoring stack scrapes the kubelets. |
| **Labels in the result** | `namespace`, `pod` (inside: `interface`) |
| **Expected result** | A level that follows your normal traffic. |
| **Warning signs** | Zero for a pod that should get traffic; a jump without a reason. |
| **What to do** | Compare with the request numbers of the mesh; check the Service endpoints. |
| **What "no data" means** | The kubelets are not scraped (common on locked-down clusters). Resource use is then unknown, not zero. |
| **Related scripts** | `get-network-summary`, `get-service-endpoints`, `diagnose-network` |

### HTTP request rate

```promql
sum by (destination_workload) (rate(istio_requests_total{reporter="destination"}[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second that arrive at each workload, as counted by its sidecar. |
| **Why it matters** | Traffic is the first of the four golden signals. Everything else is read against it. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_workload` |
| **Expected result** | A level that matches what you expect for the time of day. |
| **Warning signs** | A sudden drop to zero, or a jump. |
| **What to do** | A drop: follow the request path from the gateway inwards. A jump: find the caller. |
| **What "no data" means** | No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless. |
| **Related scripts** | `check-istio-metrics`, `get-istio-proxy-status`, `check-gateway-routes` |

### HTTP error rate

```promql
sum by (destination_workload) (rate(istio_requests_total{reporter="destination", response_code=~"5.."}[5m])) / sum by (destination_workload) (rate(istio_requests_total{reporter="destination"}[5m]))
```

| | |
|---|---|
| **What it measures** | For each workload: the share of requests that ended with a server error (5xx). |
| **Why it matters** | It is the clearest sign that users are getting errors. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_workload` |
| **Expected result** | Near 0. |
| **Warning signs** | Above 0.01 for several minutes. |
| **What to do** | Read the application's errors; look at the response flags of the proxies. |
| **What "no data" means** | A workload without any 5xx gives no row for the upper part, so the result is empty. Empty here means "no errors seen" only if the request rate query above shows traffic. |
| **Related scripts** | `get-application-errors`, `diagnose-503`, `get-istio-errors` |

### HTTP latency

```promql
histogram_quantile(0.95, sum by (le, destination_workload) (rate(istio_request_duration_milliseconds_bucket{reporter="destination"}[5m])))
```

| | |
|---|---|
| **What it measures** | The time in milliseconds within which 95 of 100 requests to each workload were answered. |
| **Why it matters** | Averages hide slow requests. The 95th percentile shows what the unlucky users get. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_workload` |
| **Expected result** | Steady, and within what your users accept. |
| **Warning signs** | A climb without more traffic; a value near a timeout. |
| **What to do** | Find the slow hop with tracing; check throttling and garbage collection. |
| **What "no data" means** | No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless. |
| **Related scripts** | `check-distributed-tracing`, `diagnose-504`, `check-java-metrics` |

### Istio request volume

```promql
sum by (destination_workload_namespace) (rate(istio_requests_total{reporter="destination"}[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second per namespace, for the whole mesh. |
| **Why it matters** | It shows where the mesh is busy, and whether a namespace is in the mesh at all. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_workload_namespace` |
| **Expected result** | A row for every namespace that has sidecars and traffic. |
| **Warning signs** | A namespace that should be in the mesh is missing. |
| **What to do** | Check sidecar injection for that namespace. |
| **What "no data" means** | No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless. |
| **Related scripts** | `check-sidecar-injection`, `verify-sidecars`, `check-istio-metrics` |

### Istio mTLS traffic

```promql
sum by (connection_security_policy) (rate(istio_requests_total{reporter="destination"}[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second, split by how they arrived: `mutual_tls`, or `none` (plain text). |
| **Why it matters** | It is the proof that mutual TLS is really used - a status page saying STRICT is only a setting. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `connection_security_policy` |
| **Expected result** | Only `mutual_tls`, apart from callers you allow on purpose. |
| **Warning signs** | A row `none` with a rate above 0 in a namespace that should be STRICT. |
| **What to do** | Find the caller without a sidecar: add `source_workload` to the `by` list. |
| **What "no data" means** | The label is only filled by the receiving side: keep `reporter="destination"`. |
| **Related scripts** | `verify-mtls`, `get-mtls-status`, `diagnose-mtls` |

### Istio response codes

```promql
sum by (destination_service, response_code) (rate(istio_requests_total[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second for each service and HTTP status code. |
| **Why it matters** | One look shows whether a service answers with 200, 401, 404 or 503 - and for how much of its traffic. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_service`, `response_code` |
| **Expected result** | Mostly 2xx and 3xx; 401 and 403 where people or programs are refused on purpose. |
| **Warning signs** | A growing share of 5xx; 404 after a routing change; 503 with no healthy pod behind the service. |
| **What to do** | Take the diagnose script for the status code you see. |
| **What "no data" means** | No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless. |
| **Related scripts** | `diagnose-401`, `diagnose-403`, `diagnose-404`, `diagnose-503` |

### Istio gateway errors

```promql
sum by (response_code, response_flags) (rate(istio_requests_total{reporter="source", source_workload_namespace="istio-ingress", response_code=~"5.."}[5m]))
```

| | |
|---|---|
| **What it measures** | Server errors per second as seen by the ingress gateway, with Envoy's response flags (for example `UH` no healthy upstream, `NR` no route, `UF` upstream connection failure). |
| **Why it matters** | The gateway is what users hit first. Its flags say whether the route, the target or the connection failed. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `response_code`, `response_flags` |
| **Expected result** | No rows. |
| **Warning signs** | Any steady row. `NR`: routing problem. `UH`: no ready pod. `UF` or `URX`: connection or mTLS problem. |
| **What to do** | Follow the flag: routes, endpoints, or mTLS. |
| **What "no data" means** | No rows is the good answer if the gateway has traffic. The namespace in the query is the default ISTIO_GATEWAY_NAMESPACE; change it if yours differs. |
| **Related scripts** | `diagnose-ingress-gateway`, `check-gateway-backends`, `get-ingress-gateway-logs` |

### Istio destination services

```promql
topk(10, sum by (destination_service_name, destination_service_namespace) (rate(istio_requests_total{reporter="destination"}[5m])))
```

| | |
|---|---|
| **What it measures** | The ten services that receive the most requests. |
| **Why it matters** | It shows what the platform is really used for, and where a problem would hurt most. |
| **Metric source** | The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics). |
| **Exporter needed** | None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them. |
| **Labels in the result** | `destination_service_name`, `destination_service_namespace` |
| **Expected result** | The services you expect at the top. |
| **Warning signs** | A service you do not know, or a test tool at the top. |
| **What to do** | Find the callers of an unexpected service: group by `source_workload`. |
| **What "no data" means** | No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless. |
| **Related scripts** | `get-istio-proxies`, `get-kiali-status`, `get-network-summary` |

### Keycloak metrics

```promql
sum by (status) (rate(http_server_requests_seconds_count{pod=~"keycloak-.*"}[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second answered by Keycloak, by HTTP status. |
| **Why it matters** | Every login and every token passes here. Errors at Keycloak are errors for all applications. |
| **Metric source** | Keycloak (`/metrics` on its management port 9000, switched on by `metrics.enabled` in the chart). |
| **Exporter needed** | None. Keycloak has built-in metrics. |
| **Labels in the result** | `status` (inside: `uri`, `method`, `outcome`, `pod`) |
| **Expected result** | Mostly 2xx and 3xx (logins redirect). |
| **Warning signs** | A share of 5xx; a jump of 401 (wrong passwords, or an attack). |
| **What to do** | Read Keycloak's log and its events. |
| **What "no data" means** | Metrics are switched off in the Keycloak chart, or the pod is not scraped. |
| **Related scripts** | `get-keycloak-metrics`, `get-keycloak-events`, `get-keycloak-errors`, `diagnose-keycloak` |

```promql
sum by (pod) (agroal_active_count{pod=~"keycloak-.*"}) / (sum by (pod) (agroal_active_count{pod=~"keycloak-.*"}) + sum by (pod) (agroal_available_count{pod=~"keycloak-.*"}))
```

| | |
|---|---|
| **What it measures** | The share of Keycloak's database connections that are in use. |
| **Why it matters** | When all connections are busy, logins wait and then fail. |
| **Metric source** | Keycloak (`/metrics` on its management port 9000, switched on by `metrics.enabled` in the chart). |
| **Exporter needed** | None. Keycloak has built-in metrics. |
| **Labels in the result** | `pod` |
| **Expected result** | Well below 1. |
| **Warning signs** | Close to 1 for more than a moment. |
| **What to do** | Look at the database; raise the pool size only after you know why it is full. |
| **What "no data" means** | Metrics are switched off in the Keycloak chart, or the pod is not scraped. |
| **Related scripts** | `check-keycloak-database`, `get-postgresql-connections`, `diagnose-postgresql` |

### Java JVM memory

```promql
sum by (application, pod) (jvm_memory_used_bytes{area="heap"}) / sum by (application, pod) (jvm_memory_max_bytes{area="heap"})
```

| | |
|---|---|
| **What it measures** | How full the Java heap of each application pod is, from 0 to 1. |
| **Why it matters** | A heap that stays full makes the application spend its time collecting garbage, and finally fail with OutOfMemoryError. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application`, `pod` (inside: `area`, `id`) |
| **Expected result** | A saw-tooth line that comes down after each collection. |
| **Warning signs** | A line that stays above 0.9, or whose low points climb. |
| **What to do** | Look at garbage collection (next query); raise the container memory limit - the heap follows it. |
| **What "no data" means** | The application is not scraped (ServiceMonitor missing or not selected), or it received no requests yet. Check the target before you trust the silence. |
| **Related scripts** | `check-java-metrics`, `get-java-application-status`, `diagnose-oom` |

### Java garbage collection

```promql
sum by (application, pod) (rate(jvm_gc_pause_seconds_sum[5m]))
```

| | |
|---|---|
| **What it measures** | Seconds per second that each application pod is paused for garbage collection. 0.05 means five percent of the time. |
| **Why it matters** | While the JVM is paused, no request is answered. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application`, `pod` (inside: `action`, `cause`, `gc`) |
| **Expected result** | Below 0.02. |
| **Warning signs** | Above 0.1: the application spends a tenth of its time not working. |
| **What to do** | Compare with the heap query; give the pod more memory or find the leak. |
| **What "no data" means** | The application is not scraped (ServiceMonitor missing or not selected), or it received no requests yet. Check the target before you trust the silence. |
| **Related scripts** | `check-java-metrics`, `get-java-application-errors`, `diagnose-java-startup` |

### Java application requests

```promql
sum by (application, uri, status) (rate(http_server_requests_seconds_count[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second for each application, path pattern and status, as counted by the application itself. |
| **Why it matters** | It is the application's own view - it also counts requests that did not come through the mesh. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application`, `uri`, `status` (inside: `method`, `outcome`, `exception`) |
| **Expected result** | The paths you expect; `/actuator/*` is on another port and may be absent. |
| **Warning signs** | A path with many 5xx; a path that nobody should call. |
| **What to do** | Read the errors of that path in the log. |
| **What "no data" means** | The application got no requests yet (counters appear with the first request), or it is not scraped. Check `up` for its target. |
| **Related scripts** | `check-java-metrics`, `get-java-application-logs`, `test-java-api` |

```promql
sum by (application) (rate(http_server_requests_seconds_sum[5m])) / sum by (application) (rate(http_server_requests_seconds_count[5m]))
```

| | |
|---|---|
| **What it measures** | The average time in seconds that each application needs to answer a request. |
| **Why it matters** | It shows a slowdown inside the application, apart from the network. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application` |
| **Expected result** | Steady. |
| **Warning signs** | A climb without more traffic. |
| **What to do** | Check the database, calls to other services, and garbage collection. Percentiles need histograms: set `management.metrics.distribution.percentiles-histogram.http.server.requests=true` in the application. |
| **What "no data" means** | The application is not scraped (ServiceMonitor missing or not selected), or it received no requests yet. Check the target before you trust the silence. |
| **Related scripts** | `check-java-metrics`, `check-distributed-tracing`, `get-java-application-status` |

### Java application exceptions

```promql
sum by (application, exception) (rate(http_server_requests_seconds_count{exception!="none"}[5m]))
```

| | |
|---|---|
| **What it measures** | Requests per second that ended with a Java exception, by exception class. |
| **Why it matters** | It names the kind of failure without reading a single log line. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application`, `exception` |
| **Expected result** | No rows. |
| **Warning signs** | Any steady row. The class name tells you where to look. |
| **What to do** | Search the log for that exception. |
| **What "no data" means** | No rows is the good answer if the request query above shows traffic. |
| **Related scripts** | `get-java-application-errors`, `search-logs`, `get-application-errors` |

```promql
sum by (application) (rate(logback_events_total{level="error"}[5m]))
```

| | |
|---|---|
| **What it measures** | ERROR lines per second written to the log by each application. |
| **Why it matters** | Errors that do not belong to a request (background jobs, start-up) show up only here. |
| **Metric source** | The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081). |
| **Exporter needed** | None. The ServiceMonitor of the `java-application` chart makes Prometheus read them. |
| **Labels in the result** | `application` (inside: `level`) |
| **Expected result** | 0. |
| **Warning signs** | Above 0 for more than a moment. |
| **What to do** | Read the log. |
| **What "no data" means** | The application is not scraped (ServiceMonitor missing or not selected), or it received no requests yet. Check the target before you trust the silence. |
| **Related scripts** | `get-java-application-errors`, `get-java-logs`, `summarize-errors` |

### KEDA scaler activity

```promql
keda_scaler_active
```

| | |
|---|---|
| **What it measures** | For each trigger of each ScaledObject: 1 when KEDA sees work to do, 0 when it sees none. |
| **Why it matters** | When the value is 0 for all triggers, KEDA scales the workload to its minimum - possibly to zero. |
| **Metric source** | The KEDA operator (`/metrics`). |
| **Exporter needed** | None. KEDA's own metrics are switched on in `config/values/keda.yaml`; the monitors of `install-monitoring-config` make Prometheus read them. |
| **Labels in the result** | `scaledObject`, `scaler`, `metric`, `exported_namespace` (the namespace of the ScaledObject) |
| **Expected result** | 1 while there is load, 0 when idle. |
| **Warning signs** | 0 while you know there is load: the trigger cannot see it. |
| **What to do** | Check the trigger's source (queue, query) and its sign-in. |
| **What "no data" means** | KEDA is not installed, its metrics are not scraped, or there is no ScaledObject at all. |
| **Related scripts** | `check-keda-scaler`, `describe-scaled-object`, `watch-keda-scaling` |

```promql
keda_scaler_metrics_value
```

| | |
|---|---|
| **What it measures** | The number each trigger currently reads from its source: a queue length, the result of a query. |
| **Why it matters** | It is what KEDA compares with the target value. If it looks wrong, the scaling will be wrong. |
| **Metric source** | The KEDA operator (`/metrics`). |
| **Exporter needed** | None. KEDA's own metrics are switched on in `config/values/keda.yaml`; the monitors of `install-monitoring-config` make Prometheus read them. |
| **Labels in the result** | `scaledObject`, `scaler`, `metric`, `exported_namespace` |
| **Expected result** | A value that follows the load. |
| **Warning signs** | A value stuck at 0, or far from what the source shows. |
| **What to do** | Run the trigger's own query by hand and compare. |
| **What "no data" means** | KEDA is not installed, its metrics are not scraped, or there is no ScaledObject at all. |
| **Related scripts** | `get-keda-metrics`, `check-keda-metrics`, `query-prometheus` |

### KEDA errors

```promql
sum by (scaledObject, exported_namespace) (rate(keda_scaled_object_errors_total[5m]))
```

| | |
|---|---|
| **What it measures** | Errors per second while KEDA handles each ScaledObject. |
| **Why it matters** | A ScaledObject with errors does not scale. The workload stays at whatever size it had. |
| **Metric source** | The KEDA operator (`/metrics`). |
| **Exporter needed** | None. KEDA's own metrics are switched on in `config/values/keda.yaml`; the monitors of `install-monitoring-config` make Prometheus read them. |
| **Labels in the result** | `scaledObject`, `exported_namespace` |
| **Expected result** | 0 for all. |
| **Warning signs** | Above 0 for more than a moment. |
| **What to do** | Read the conditions of the ScaledObject and the operator log. |
| **What "no data" means** | KEDA is not installed, its metrics are not scraped, or there is no ScaledObject at all. |
| **Related scripts** | `get-keda-errors`, `describe-scaled-object`, `diagnose-keda` |

```promql
sum by (scaledObject, scaler) (rate(keda_scaler_detail_errors_total[5m]))
```

| | |
|---|---|
| **What it measures** | Errors per second of each single trigger. |
| **Why it matters** | It tells you which trigger of a ScaledObject is failing. |
| **Metric source** | The KEDA operator (`/metrics`). |
| **Exporter needed** | None. KEDA's own metrics are switched on in `config/values/keda.yaml`; the monitors of `install-monitoring-config` make Prometheus read them. |
| **Labels in the result** | `scaledObject`, `scaler` (inside: `metric`, `exported_namespace`) |
| **Expected result** | 0 for all. |
| **Warning signs** | Above 0: that trigger cannot read its source. |
| **What to do** | Check address, sign-in (TriggerAuthentication) and network policy for that source. |
| **What "no data" means** | KEDA is not installed, its metrics are not scraped, or there is no ScaledObject at all. |
| **Related scripts** | `get-trigger-authentication`, `get-keda-logs`, `diagnose-keda` |

### HPA scaling

```promql
kube_horizontalpodautoscaler_status_desired_replicas - kube_horizontalpodautoscaler_status_current_replicas
```

| | |
|---|---|
| **What it measures** | For each autoscaler: how many pods it wants more (positive) or fewer (negative) than it has. |
| **Why it matters** | A difference that stays means the autoscaler cannot get what it asks for. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `horizontalpodautoscaler` |
| **Expected result** | 0, with short excursions while scaling. |
| **Warning signs** | A positive value that stays: pods cannot be started. |
| **What to do** | Look for pending pods and at the capacity of the cluster. |
| **What "no data" means** | kube-state-metrics is not running or not scraped. Nothing can be concluded about the objects. |
| **Related scripts** | `get-hpa`, `describe-hpa`, `diagnose-hpa` |

```promql
kube_horizontalpodautoscaler_status_current_replicas == kube_horizontalpodautoscaler_spec_max_replicas
```

| | |
|---|---|
| **What it measures** | Autoscalers that are at their upper limit. |
| **Why it matters** | At the limit there is no room left. More load now means slower answers or errors. |
| **Metric source** | kube-state-metrics: it turns the state of Kubernetes objects into numbers. |
| **Exporter needed** | kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`. |
| **Labels in the result** | `namespace`, `horizontalpodautoscaler` |
| **Expected result** | No rows most of the time. |
| **Warning signs** | A row that stays during normal load. |
| **What to do** | Raise the limit on purpose, or make each pod handle more. |
| **What "no data" means** | No rows is the good answer. KEDA creates these autoscalers with the name `keda-hpa-` plus the ScaledObject name. |
| **Related scripts** | `get-hpa`, `get-autoscaling-events`, `generate-scaling-report` |

### PostgreSQL metrics

```promql
pg_up
```

| | |
|---|---|
| **What it measures** | 1 when the exporter can talk to the database, 0 when it cannot. |
| **Why it matters** | It is the database's "are you there?". |
| **Metric source** | The PostgreSQL exporter, a small helper that asks the database for its statistics. |
| **Exporter needed** | prometheus-postgres-exporter (optional; pinned in `config/versions.yaml`). Without it there are no `pg_*` metrics. |
| **Labels in the result** | `namespace`, `pod` of the exporter |
| **Expected result** | 1. |
| **Warning signs** | 0. |
| **What to do** | Check the database pod and the exporter's sign-in. |
| **What "no data" means** | The exporter is not installed or cannot log in to the database. The database may be fine or not - you cannot tell from here. |
| **Related scripts** | `check-postgresql-readiness`, `check-postgresql-connectivity`, `diagnose-postgresql` |

```promql
sum by (datname) (pg_stat_database_numbackends) / scalar(max(pg_settings_max_connections))
```

| | |
|---|---|
| **What it measures** | The share of the allowed database connections that each database uses. |
| **Why it matters** | When the limit is reached, new connections are refused - Keycloak then cannot log anyone in. |
| **Metric source** | The PostgreSQL exporter, a small helper that asks the database for its statistics. |
| **Exporter needed** | prometheus-postgres-exporter (optional; pinned in `config/versions.yaml`). Without it there are no `pg_*` metrics. |
| **Labels in the result** | `datname` (the database) |
| **Expected result** | Well below 1. |
| **Warning signs** | Above 0.8. |
| **What to do** | Find who holds the connections; fix pool sizes before raising the limit. |
| **What "no data" means** | The exporter is not installed or cannot log in to the database. The database may be fine or not - you cannot tell from here. |
| **Related scripts** | `get-postgresql-connections`, `get-postgresql-status`, `check-keycloak-database` |

### Certificate expiration

```promql
(certmanager_certificate_expiration_timestamp_seconds - time()) / 86400
```

| | |
|---|---|
| **What it measures** | Days until each certificate managed by cert-manager expires. |
| **Why it matters** | An expired certificate at the gateway takes every application offline at the same moment. |
| **Metric source** | The cert-manager controller (`/metrics`). |
| **Exporter needed** | cert-manager, installed with `install-cert-manager`. Certificates that cert-manager does not manage are NOT covered. |
| **Labels in the result** | `namespace`, `name` (the Certificate) |
| **Expected result** | More than 15 days; cert-manager renews well before the end. |
| **Warning signs** | Below 7 days: renewal is not working. |
| **What to do** | Look at the Certificate and its requests; renew by hand if needed. |
| **What "no data" means** | cert-manager is not installed or not scraped, or the certificate was created by hand. Check hand-made certificates with `check-certificate-expiration`. |
| **Related scripts** | `check-certificate-expiration`, `get-certificate-requests`, `renew-certificate` |

## Troubleshooting Prometheus itself

| What you see | What it usually means | Run this |
|---|---|---|
| A target is DOWN | The pod is gone, the port or path is wrong, a network policy or STRICT mTLS blocks the scrape | `check-prometheus-scraping` |
| A ServiceMonitor exists, but there is no target | Its labels do not match what Prometheus selects, or its selector matches no Service | `check-service-monitors` |
| A query returns nothing | See "Before you trust any query" above | `check-prometheus-targets` |
| Istio metrics are missing | Pods have no sidecar, or the proxies are not scraped | `check-istio-metrics` |
| Java metrics are missing | The management port is not scraped, or the application has had no requests | `check-java-metrics` |
| KEDA metrics are missing | Monitoring is switched off in the KEDA values | `check-keda-metrics` |
| Prometheus restarts or is slow | Too many series (labels with endless values) or too little memory | `diagnose-prometheus` |
| Alerts do not fire | The rule is not loaded, or its query returns nothing | `get-prometheus-rules`, `get-prometheus-alerts` |

## Good habits

- Use `rate()` on counters (names ending in `_total`, `_count`, `_sum`), never on gauges.
- The time window of `rate()` should be at least four times the scrape interval. With 30 seconds between scrapes, use `[2m]` or more.
- Sum first, then divide: `sum(rate(errors)) / sum(rate(all))`. Dividing first and averaging later gives wrong shares.
- Keep labels few. A label whose value is a user id or a full URL creates a new series for every value.
- Save a result you want to keep: `export-prometheus-results`.

## Official links

- <https://prometheus.io/docs/prometheus/latest/querying/basics/>
- <https://prometheus.io/docs/prometheus/latest/querying/functions/>
- <https://github.com/kubernetes/kube-state-metrics/tree/main/docs>
- <https://istio.io/latest/docs/reference/config/metrics/>
- <https://keda.sh/docs/latest/integrations/prometheus/>
- <https://www.keycloak.org/observability/configuration-metrics>
- <https://docs.spring.io/spring-boot/reference/actuator/metrics.html>
- <https://cert-manager.io/docs/devops-tips/prometheus-metrics/>

---

Back to [27-Prometheus-Queries.md](../27-Prometheus-Queries.md) - [list of guides](../README.md).
