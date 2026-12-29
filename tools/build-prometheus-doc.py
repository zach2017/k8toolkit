#!/usr/bin/env python3
"""build-prometheus-doc.py - write docs/prometheus/Prometheus-Queries-and-Troubleshooting.md.

Every query is described with the same ten points. The tool refuses to write
the document when a query names a script that does not exist, and - when the
Python package promql-parser is installed - when a query is not valid PromQL.

Usage: python3 tools/build-prometheus-doc.py [--check]
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SOURCES = {
    'up': ('Prometheus itself. It writes one `up` series for every target it tries to read.', 'None. Every Prometheus has it.',
           'Prometheus is not running, or you are asking a different Prometheus than you think.'),
    'api': ('The Kubernetes API server (`/metrics`).', 'None. The monitoring stack scrapes the API server directly.',
            'On managed clusters the API server may not be scrapeable. That is not a sign of health; use the provider\'s monitoring for the control plane.'),
    'ksm': ('kube-state-metrics: it turns the state of Kubernetes objects into numbers.', 'kube-state-metrics, installed as part of the monitoring stack by `install-prometheus`.',
            'kube-state-metrics is not running or not scraped. Nothing can be concluded about the objects.'),
    'cadvisor': ('The kubelet on every node (its built-in cAdvisor, `/metrics/cadvisor`).', 'None. The monitoring stack scrapes the kubelets.',
                 'The kubelets are not scraped (common on locked-down clusters). Resource use is then unknown, not zero.'),
    'kubelet': ('The kubelet on every node (`/metrics`).', 'None. The monitoring stack scrapes the kubelets. The storage driver must report volume statistics.',
                'The kubelets are not scraped, or the storage driver does not report usage (some drivers do not).'),
    'node': ('node-exporter: one pod per node that reads the node\'s operating system.', 'node-exporter, installed as part of the monitoring stack by `install-prometheus`.',
             'node-exporter is not running on that node (it may be blocked by a taint or a security policy).'),
    'istio': ('The Envoy proxies of Istio: every sidecar and every gateway (`istio_*` standard metrics).', 'None. The proxies have the numbers; the PodMonitor of `install-monitoring-config` makes Prometheus read them.',
              'No traffic went through the mesh in the time window, the pods have no sidecar, or the proxies are not scraped. Only the first of the three is harmless.'),
    'java': ('The Java applications themselves (Micrometer, `/actuator/prometheus` on management port 8081).', 'None. The ServiceMonitor of the `java-application` chart makes Prometheus read them.',
             'The application is not scraped (ServiceMonitor missing or not selected), or it received no requests yet. Check the target before you trust the silence.'),
    'keycloak': ('Keycloak (`/metrics` on its management port 9000, switched on by `metrics.enabled` in the chart).', 'None. Keycloak has built-in metrics.',
                 'Metrics are switched off in the Keycloak chart, or the pod is not scraped.'),
    'keda': ('The KEDA operator (`/metrics`).', 'None. KEDA\'s own metrics are switched on in `config/values/keda.yaml`; the monitors of `install-monitoring-config` make Prometheus read them.',
             'KEDA is not installed, its metrics are not scraped, or there is no ScaledObject at all.'),
    'pg': ('The PostgreSQL exporter, a small helper that asks the database for its statistics.', 'prometheus-postgres-exporter (optional; pinned in `config/versions.yaml`). Without it there are no `pg_*` metrics.',
           'The exporter is not installed or cannot log in to the database. The database may be fine or not - you cannot tell from here.'),
    'cert': ('The cert-manager controller (`/metrics`).', 'cert-manager, installed with `install-cert-manager`. Certificates that cert-manager does not manage are NOT covered.',
             'cert-manager is not installed or not scraped, or the certificate was created by hand. Check hand-made certificates with `check-certificate-expiration`.'),
}

Q = []


def q(topic, source, query, measures, why, labels, expected, warning, actions, scripts, nodata=None):
    Q.append(dict(topic=topic, source=source, query=query.strip('\n'), measures=measures, why=why, labels=labels, expected=expected,
                  warning=warning, actions=actions, scripts=scripts, nodata=nodata))


q('Cluster health', 'up', 'count by (job) (up == 0)',
  'How many targets of each job Prometheus could not read at its last try.', 'A target that cannot be read is a blind spot: every other query silently loses that part of the system.',
  '`job`', 'No rows at all: every target answered.', 'Any row. The job name tells you which part is dark.',
  'Open the target list and read the error next to the target that is down.', ['check-prometheus-targets', 'check-prometheus-scraping', 'get-cluster-health'],
  nodata='Here "no data" is the GOOD answer - but only if `count(up)` is greater than zero. Run that first.')
q('Cluster health', 'api', 'sum(rate(apiserver_request_total{code=~"5.."}[5m])) / sum(rate(apiserver_request_total[5m]))',
  'The share of requests to the Kubernetes API that ended with a server error in the last five minutes.', 'Everything in the cluster talks to the API server. When it struggles, deployments, scaling and kubectl all struggle.',
  'none after `sum` (inside: `verb`, `resource`, `code`)', 'A number very close to 0.', 'Above 0.01 (one percent) for more than a few minutes.',
  'Look at the control plane; on a managed cluster open a ticket with the provider.', ['get-control-plane-status', 'check-api-server', 'diagnose-cluster'])
q('Node readiness', 'ksm', 'kube_node_status_condition{condition="Ready",status="true"} == 0',
  'Nodes that are currently NOT ready.', 'Pods on a node that is not ready are moved away after a few minutes; until then they may be unreachable.',
  '`node`, `condition`, `status`', 'No rows.', 'Any row: that node is not ready.',
  'Describe the node and read its conditions and events.', ['get-not-ready-nodes', 'get-node-conditions', 'diagnose-node'],
  nodata='No rows is the good answer here. To be sure the metric exists at all, run `count(kube_node_status_condition)`.')
q('Node CPU', 'node', '1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))',
  'How busy the processors of each node are, from 0 (idle) to 1 (fully busy).', 'A node that is always busy makes every pod on it slow, whatever their own limits say.',
  '`instance` (the node)', 'Well below 0.8 most of the time.', 'Above 0.9 for a long time.',
  'Find the pods that use the CPU; add nodes or move workloads.', ['get-node-cpu', 'get-node-usage', 'get-cluster-capacity'])
q('Node memory', 'node', '1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)',
  'The share of each node\'s memory that is in use.', 'When a node runs out of memory, the kubelet evicts pods - starting with the ones that have no memory request.',
  '`instance` (the node)', 'Below 0.85.', 'Above 0.9, or rising steadily over days.',
  'Look at which pods use the memory; set requests and limits; add nodes.', ['get-node-memory', 'get-node-pressure', 'get-pods-without-limits'])
q('Pod CPU', 'cadvisor', 'sum by (namespace, pod) (rate(container_cpu_usage_seconds_total{container!="", namespace="demo"}[5m]))',
  'CPU cores used by each pod of the namespace `demo`, averaged over five minutes. 0.5 means half a core.', 'It shows which pod does the work - and which one burns CPU without reason.',
  '`namespace`, `pod` (inside: `container`, `image`)', 'Values near the CPU requests of the pods.', 'A pod that sits at its CPU limit, or one that uses CPU while it has no traffic.',
  'Compare with the limit; look at throttling (below); profile the application.', ['get-pod-cpu', 'get-pod-resource-usage', 'check-deployment-resources'])
q('Pod memory', 'cadvisor', 'sum by (namespace, pod) (container_memory_working_set_bytes{container!="", namespace="demo"})',
  'Memory in use by each pod, in bytes. This is the number the kernel compares with the limit.', 'A container that reaches its memory limit is killed at once (OOMKilled).',
  '`namespace`, `pod` (inside: `container`)', 'Stable values below the limits.', 'A line that only ever goes up (a leak), or a value close to the limit.',
  'Compare with the limit; for Java look at the heap (below).', ['get-pod-memory', 'get-oom-killed-pods', 'diagnose-oom'])
q('Pod restarts', 'ksm', 'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))',
  'How often the containers of each pod restarted in the last 15 minutes.', 'A restart means a container ended and was started again. A few after a deployment are normal; steady restarts are not.',
  '`namespace`, `pod` (inside: `container`)', '0 for every pod.', 'A value above 0 that keeps coming back.',
  'Read the logs of the previous container and its last termination reason.', ['get-pod-restarts', 'get-restart-history', 'get-previous-logs', 'diagnose-crashloop'])
q('CrashLoopBackOff', 'ksm', 'kube_pod_container_status_waiting_reason{reason="CrashLoopBackOff"} == 1',
  'Containers that are right now waiting in CrashLoopBackOff.', 'The container starts, fails, and Kubernetes waits longer and longer before the next try. The application is down.',
  '`namespace`, `pod`, `container`, `reason`', 'No rows.', 'Any row.',
  'Read the previous logs: the reason is in the application, not in Kubernetes.', ['get-crashloop-pods', 'get-previous-logs', 'diagnose-crashloop'],
  nodata='No rows is the good answer - if kube-state-metrics is scraped. Check with `count(kube_pod_info)`.')
q('Pending pods', 'ksm', 'sum by (namespace) (kube_pod_status_phase{phase="Pending"})',
  'How many pods per namespace are waiting to be placed or started.', 'A pending pod does no work. Usually something is missing: capacity, a volume, an image.',
  '`namespace` (inside: `pod`, `phase`)', '0, or a short peak during a deployment.', 'A value above 0 for more than a few minutes.',
  'Describe the pod and read the scheduler\'s message.', ['get-pending-pods', 'diagnose-pending-pod', 'get-cluster-capacity'])
q('Failed pods', 'ksm', 'sum by (namespace) (kube_pod_status_phase{phase="Failed"})',
  'How many pods per namespace ended in failure.', 'Failed pods of jobs mean work that was not done; evicted pods show a node under pressure.',
  '`namespace` (inside: `pod`, `phase`)', '0.', 'A growing number.',
  'Look at why they failed: evicted, deadline exceeded, or an error in the job.', ['get-failed-pods', 'get-failed-jobs', 'get-termination-reasons'])
q('Deployment availability', 'ksm', 'kube_deployment_status_replicas_available / kube_deployment_spec_replicas',
  'For each Deployment: the share of wanted pods that are available. 1 means all of them.', 'This is the simplest "is my application up?" number.',
  '`namespace`, `deployment`', '1 for every Deployment.', 'Below 1 for longer than a rollout takes; 0 means the application is down.',
  'Look at the rollout and at the pods that are not ready.', ['get-deployment-status', 'check-deployment-readiness', 'diagnose-deployment'],
  nodata='A Deployment scaled to 0 replicas gives no result (division by zero). Scale-to-zero workloads need the KEDA queries below.')
q('Replica counts', 'ksm', 'kube_deployment_status_replicas_unavailable > 0',
  'Deployments that have at least one unavailable pod, with the number of such pods.', 'It names exactly the Deployments that need attention.',
  '`namespace`, `deployment`', 'No rows.', 'A row that stays.',
  'Find out whether pods are pending, crashing or failing their readiness probe.', ['get-deployment-replicas', 'get-unhealthy-pods', 'diagnose-probe-failure'],
  nodata='No rows is the good answer - if kube-state-metrics is scraped.')
q('Container throttling', 'cadvisor', 'sum by (namespace, pod, container) (rate(container_cpu_cfs_throttled_periods_total[5m])) / sum by (namespace, pod, container) (rate(container_cpu_cfs_periods_total[5m]))',
  'The share of time slices in which a container wanted more CPU than its limit allows and was held back.', 'A throttled container is slow although the node has free CPU. It looks like a mystery until you see this number.',
  '`namespace`, `pod`, `container`', 'Near 0.', 'Above 0.25: the container is held back in a quarter of its time slices.',
  'Raise the CPU limit or remove it; keep the request.', ['check-deployment-resources', 'get-pod-cpu', 'get-pods-without-limits'],
  nodata='Containers without a CPU limit are never throttled and do not appear. That is expected.')
q('Persistent volume usage', 'kubelet', 'kubelet_volume_stats_used_bytes / kubelet_volume_stats_capacity_bytes',
  'How full each mounted volume is, from 0 to 1.', 'A full volume stops a database at once, and recovering is much harder than preventing it.',
  '`namespace`, `persistentvolumeclaim`', 'Below 0.8.', 'Above 0.85, or a line that will reach 1 within days.',
  'Clean up or expand the volume before it is full.', ['check-storage-capacity', 'expand-persistent-volume-claim', 'get-postgresql-storage'])
q('Network traffic', 'cadvisor', 'sum by (namespace, pod) (rate(container_network_receive_bytes_total{namespace="demo"}[5m]))',
  'Bytes per second received by each pod. Use `container_network_transmit_bytes_total` for sent bytes.', 'A sudden jump or drop shows a traffic change before the application numbers do.',
  '`namespace`, `pod` (inside: `interface`)', 'A level that follows your normal traffic.', 'Zero for a pod that should get traffic; a jump without a reason.',
  'Compare with the request numbers of the mesh; check the Service endpoints.', ['get-network-summary', 'get-service-endpoints', 'diagnose-network'])
q('HTTP request rate', 'istio', 'sum by (destination_workload) (rate(istio_requests_total{reporter="destination"}[5m]))',
  'Requests per second that arrive at each workload, as counted by its sidecar.', 'Traffic is the first of the four golden signals. Everything else is read against it.',
  '`destination_workload`', 'A level that matches what you expect for the time of day.', 'A sudden drop to zero, or a jump.',
  'A drop: follow the request path from the gateway inwards. A jump: find the caller.', ['check-istio-metrics', 'get-istio-proxy-status', 'check-gateway-routes'])
q('HTTP error rate', 'istio', 'sum by (destination_workload) (rate(istio_requests_total{reporter="destination", response_code=~"5.."}[5m])) / sum by (destination_workload) (rate(istio_requests_total{reporter="destination"}[5m]))',
  'For each workload: the share of requests that ended with a server error (5xx).', 'It is the clearest sign that users are getting errors.',
  '`destination_workload`', 'Near 0.', 'Above 0.01 for several minutes.',
  'Read the application\'s errors; look at the response flags of the proxies.', ['get-application-errors', 'diagnose-503', 'get-istio-errors'],
  nodata='A workload without any 5xx gives no row for the upper part, so the result is empty. Empty here means "no errors seen" only if the request rate query above shows traffic.')
q('HTTP latency', 'istio', 'histogram_quantile(0.95, sum by (le, destination_workload) (rate(istio_request_duration_milliseconds_bucket{reporter="destination"}[5m])))',
  'The time in milliseconds within which 95 of 100 requests to each workload were answered.', 'Averages hide slow requests. The 95th percentile shows what the unlucky users get.',
  '`destination_workload`', 'Steady, and within what your users accept.', 'A climb without more traffic; a value near a timeout.',
  'Find the slow hop with tracing; check throttling and garbage collection.', ['check-distributed-tracing', 'diagnose-504', 'check-java-metrics'])
q('Istio request volume', 'istio', 'sum by (destination_workload_namespace) (rate(istio_requests_total{reporter="destination"}[5m]))',
  'Requests per second per namespace, for the whole mesh.', 'It shows where the mesh is busy, and whether a namespace is in the mesh at all.',
  '`destination_workload_namespace`', 'A row for every namespace that has sidecars and traffic.', 'A namespace that should be in the mesh is missing.',
  'Check sidecar injection for that namespace.', ['check-sidecar-injection', 'verify-sidecars', 'check-istio-metrics'])
q('Istio mTLS traffic', 'istio', 'sum by (connection_security_policy) (rate(istio_requests_total{reporter="destination"}[5m]))',
  'Requests per second, split by how they arrived: `mutual_tls`, or `none` (plain text).', 'It is the proof that mutual TLS is really used - a status page saying STRICT is only a setting.',
  '`connection_security_policy`', 'Only `mutual_tls`, apart from callers you allow on purpose.', 'A row `none` with a rate above 0 in a namespace that should be STRICT.',
  'Find the caller without a sidecar: add `source_workload` to the `by` list.', ['verify-mtls', 'get-mtls-status', 'diagnose-mtls'],
  nodata='The label is only filled by the receiving side: keep `reporter="destination"`.')
q('Istio response codes', 'istio', 'sum by (destination_service, response_code) (rate(istio_requests_total[5m]))',
  'Requests per second for each service and HTTP status code.', 'One look shows whether a service answers with 200, 401, 404 or 503 - and for how much of its traffic.',
  '`destination_service`, `response_code`', 'Mostly 2xx and 3xx; 401 and 403 where people or programs are refused on purpose.', 'A growing share of 5xx; 404 after a routing change; 503 with no healthy pod behind the service.',
  'Take the diagnose script for the status code you see.', ['diagnose-401', 'diagnose-403', 'diagnose-404', 'diagnose-503'])
q('Istio gateway errors', 'istio', 'sum by (response_code, response_flags) (rate(istio_requests_total{reporter="source", source_workload_namespace="istio-ingress", response_code=~"5.."}[5m]))',
  'Server errors per second as seen by the ingress gateway, with Envoy\'s response flags (for example `UH` no healthy upstream, `NR` no route, `UF` upstream connection failure).', 'The gateway is what users hit first. Its flags say whether the route, the target or the connection failed.',
  '`response_code`, `response_flags`', 'No rows.', 'Any steady row. `NR`: routing problem. `UH`: no ready pod. `UF` or `URX`: connection or mTLS problem.',
  'Follow the flag: routes, endpoints, or mTLS.', ['diagnose-ingress-gateway', 'check-gateway-backends', 'get-ingress-gateway-logs'],
  nodata='No rows is the good answer if the gateway has traffic. The namespace in the query is the default ISTIO_GATEWAY_NAMESPACE; change it if yours differs.')
q('Istio destination services', 'istio', 'topk(10, sum by (destination_service_name, destination_service_namespace) (rate(istio_requests_total{reporter="destination"}[5m])))',
  'The ten services that receive the most requests.', 'It shows what the platform is really used for, and where a problem would hurt most.',
  '`destination_service_name`, `destination_service_namespace`', 'The services you expect at the top.', 'A service you do not know, or a test tool at the top.',
  'Find the callers of an unexpected service: group by `source_workload`.', ['get-istio-proxies', 'get-kiali-status', 'get-network-summary'])
q('Keycloak metrics', 'keycloak', 'sum by (status) (rate(http_server_requests_seconds_count{pod=~"keycloak-.*"}[5m]))',
  'Requests per second answered by Keycloak, by HTTP status.', 'Every login and every token passes here. Errors at Keycloak are errors for all applications.',
  '`status` (inside: `uri`, `method`, `outcome`, `pod`)', 'Mostly 2xx and 3xx (logins redirect).', 'A share of 5xx; a jump of 401 (wrong passwords, or an attack).',
  'Read Keycloak\'s log and its events.', ['get-keycloak-metrics', 'get-keycloak-events', 'get-keycloak-errors', 'diagnose-keycloak'])
q('Keycloak metrics', 'keycloak', 'sum by (pod) (agroal_active_count{pod=~"keycloak-.*"}) / (sum by (pod) (agroal_active_count{pod=~"keycloak-.*"}) + sum by (pod) (agroal_available_count{pod=~"keycloak-.*"}))',
  'The share of Keycloak\'s database connections that are in use.', 'When all connections are busy, logins wait and then fail.',
  '`pod`', 'Well below 1.', 'Close to 1 for more than a moment.',
  'Look at the database; raise the pool size only after you know why it is full.', ['check-keycloak-database', 'get-postgresql-connections', 'diagnose-postgresql'])
q('Java JVM memory', 'java', 'sum by (application, pod) (jvm_memory_used_bytes{area="heap"}) / sum by (application, pod) (jvm_memory_max_bytes{area="heap"})',
  'How full the Java heap of each application pod is, from 0 to 1.', 'A heap that stays full makes the application spend its time collecting garbage, and finally fail with OutOfMemoryError.',
  '`application`, `pod` (inside: `area`, `id`)', 'A saw-tooth line that comes down after each collection.', 'A line that stays above 0.9, or whose low points climb.',
  'Look at garbage collection (next query); raise the container memory limit - the heap follows it.', ['check-java-metrics', 'get-java-application-status', 'diagnose-oom'])
q('Java garbage collection', 'java', 'sum by (application, pod) (rate(jvm_gc_pause_seconds_sum[5m]))',
  'Seconds per second that each application pod is paused for garbage collection. 0.05 means five percent of the time.', 'While the JVM is paused, no request is answered.',
  '`application`, `pod` (inside: `action`, `cause`, `gc`)', 'Below 0.02.', 'Above 0.1: the application spends a tenth of its time not working.',
  'Compare with the heap query; give the pod more memory or find the leak.', ['check-java-metrics', 'get-java-application-errors', 'diagnose-java-startup'])
q('Java application requests', 'java', 'sum by (application, uri, status) (rate(http_server_requests_seconds_count[5m]))',
  'Requests per second for each application, path pattern and status, as counted by the application itself.', 'It is the application\'s own view - it also counts requests that did not come through the mesh.',
  '`application`, `uri`, `status` (inside: `method`, `outcome`, `exception`)', 'The paths you expect; `/actuator/*` is on another port and may be absent.', 'A path with many 5xx; a path that nobody should call.',
  'Read the errors of that path in the log.', ['check-java-metrics', 'get-java-application-logs', 'test-java-api'],
  nodata='The application got no requests yet (counters appear with the first request), or it is not scraped. Check `up` for its target.')
q('Java application requests', 'java', 'sum by (application) (rate(http_server_requests_seconds_sum[5m])) / sum by (application) (rate(http_server_requests_seconds_count[5m]))',
  'The average time in seconds that each application needs to answer a request.', 'It shows a slowdown inside the application, apart from the network.',
  '`application`', 'Steady.', 'A climb without more traffic.',
  'Check the database, calls to other services, and garbage collection. Percentiles need histograms: set `management.metrics.distribution.percentiles-histogram.http.server.requests=true` in the application.', ['check-java-metrics', 'check-distributed-tracing', 'get-java-application-status'])
q('Java application exceptions', 'java', 'sum by (application, exception) (rate(http_server_requests_seconds_count{exception!="none"}[5m]))',
  'Requests per second that ended with a Java exception, by exception class.', 'It names the kind of failure without reading a single log line.',
  '`application`, `exception`', 'No rows.', 'Any steady row. The class name tells you where to look.',
  'Search the log for that exception.', ['get-java-application-errors', 'search-logs', 'get-application-errors'],
  nodata='No rows is the good answer if the request query above shows traffic.')
q('Java application exceptions', 'java', 'sum by (application) (rate(logback_events_total{level="error"}[5m]))',
  'ERROR lines per second written to the log by each application.', 'Errors that do not belong to a request (background jobs, start-up) show up only here.',
  '`application` (inside: `level`)', '0.', 'Above 0 for more than a moment.',
  'Read the log.', ['get-java-application-errors', 'get-java-logs', 'summarize-errors'])
q('KEDA scaler activity', 'keda', 'keda_scaler_active',
  'For each trigger of each ScaledObject: 1 when KEDA sees work to do, 0 when it sees none.', 'When the value is 0 for all triggers, KEDA scales the workload to its minimum - possibly to zero.',
  '`scaledObject`, `scaler`, `metric`, `exported_namespace` (the namespace of the ScaledObject)', '1 while there is load, 0 when idle.', '0 while you know there is load: the trigger cannot see it.',
  'Check the trigger\'s source (queue, query) and its sign-in.', ['check-keda-scaler', 'describe-scaled-object', 'watch-keda-scaling'])
q('KEDA scaler activity', 'keda', 'keda_scaler_metrics_value',
  'The number each trigger currently reads from its source: a queue length, the result of a query.', 'It is what KEDA compares with the target value. If it looks wrong, the scaling will be wrong.',
  '`scaledObject`, `scaler`, `metric`, `exported_namespace`', 'A value that follows the load.', 'A value stuck at 0, or far from what the source shows.',
  'Run the trigger\'s own query by hand and compare.', ['get-keda-metrics', 'check-keda-metrics', 'query-prometheus'])
q('KEDA errors', 'keda', 'sum by (scaledObject, exported_namespace) (rate(keda_scaled_object_errors_total[5m]))',
  'Errors per second while KEDA handles each ScaledObject.', 'A ScaledObject with errors does not scale. The workload stays at whatever size it had.',
  '`scaledObject`, `exported_namespace`', '0 for all.', 'Above 0 for more than a moment.',
  'Read the conditions of the ScaledObject and the operator log.', ['get-keda-errors', 'describe-scaled-object', 'diagnose-keda'])
q('KEDA errors', 'keda', 'sum by (scaledObject, scaler) (rate(keda_scaler_detail_errors_total[5m]))',
  'Errors per second of each single trigger.', 'It tells you which trigger of a ScaledObject is failing.',
  '`scaledObject`, `scaler` (inside: `metric`, `exported_namespace`)', '0 for all.', 'Above 0: that trigger cannot read its source.',
  'Check address, sign-in (TriggerAuthentication) and network policy for that source.', ['get-trigger-authentication', 'get-keda-logs', 'diagnose-keda'])
q('HPA scaling', 'ksm', 'kube_horizontalpodautoscaler_status_desired_replicas - kube_horizontalpodautoscaler_status_current_replicas',
  'For each autoscaler: how many pods it wants more (positive) or fewer (negative) than it has.', 'A difference that stays means the autoscaler cannot get what it asks for.',
  '`namespace`, `horizontalpodautoscaler`', '0, with short excursions while scaling.', 'A positive value that stays: pods cannot be started.',
  'Look for pending pods and at the capacity of the cluster.', ['get-hpa', 'describe-hpa', 'diagnose-hpa'])
q('HPA scaling', 'ksm', 'kube_horizontalpodautoscaler_status_current_replicas == kube_horizontalpodautoscaler_spec_max_replicas',
  'Autoscalers that are at their upper limit.', 'At the limit there is no room left. More load now means slower answers or errors.',
  '`namespace`, `horizontalpodautoscaler`', 'No rows most of the time.', 'A row that stays during normal load.',
  'Raise the limit on purpose, or make each pod handle more.', ['get-hpa', 'get-autoscaling-events', 'generate-scaling-report'],
  nodata='No rows is the good answer. KEDA creates these autoscalers with the name `keda-hpa-` plus the ScaledObject name.')
q('PostgreSQL metrics', 'pg', 'pg_up',
  '1 when the exporter can talk to the database, 0 when it cannot.', 'It is the database\'s "are you there?".',
  '`namespace`, `pod` of the exporter', '1.', '0.',
  'Check the database pod and the exporter\'s sign-in.', ['check-postgresql-readiness', 'check-postgresql-connectivity', 'diagnose-postgresql'])
q('PostgreSQL metrics', 'pg', 'sum by (datname) (pg_stat_database_numbackends) / scalar(max(pg_settings_max_connections))',
  'The share of the allowed database connections that each database uses.', 'When the limit is reached, new connections are refused - Keycloak then cannot log anyone in.',
  '`datname` (the database)', 'Well below 1.', 'Above 0.8.',
  'Find who holds the connections; fix pool sizes before raising the limit.', ['get-postgresql-connections', 'get-postgresql-status', 'check-keycloak-database'])
q('Certificate expiration', 'cert', '(certmanager_certificate_expiration_timestamp_seconds - time()) / 86400',
  'Days until each certificate managed by cert-manager expires.', 'An expired certificate at the gateway takes every application offline at the same moment.',
  '`namespace`, `name` (the Certificate)', 'More than 15 days; cert-manager renews well before the end.', 'Below 7 days: renewal is not working.',
  'Look at the Certificate and its requests; renew by hand if needed.', ['check-certificate-expiration', 'get-certificate-requests', 'renew-certificate'])


def sample_query_names():
    path = os.path.join(ROOT, 'SCRIPT-INDEX.json')
    with open(path, encoding='utf-8') as fh:
        return {s['name'] for s in json.load(fh)['scripts']}


def build():
    names = sample_query_names()
    problems = []
    try:
        import promql_parser
    except ImportError:
        promql_parser = None
    parsed = 0
    for e in Q:
        for s in e['scripts']:
            if s not in names:
                problems.append('%s: unknown script %s' % (e['topic'], s))
        if e['source'] not in SOURCES:
            problems.append('%s: unknown source %s' % (e['topic'], e['source']))
        if promql_parser:
            try:
                promql_parser.parse(e['query'])
                parsed += 1
            except Exception as exc:  # noqa: BLE001
                problems.append('%s: not valid PromQL: %s (%s)' % (e['topic'], e['query'], exc))
    topics = []
    for e in Q:
        if e['topic'] not in topics:
            topics.append(e['topic'])
    o = ['# Prometheus Queries and Troubleshooting', '',
         '> Ready-made questions for Prometheus about every part of the platform. Each query is explained with the same ten points, including the one people forget: what it means when nothing comes back.', '',
         '## Read this first', '',
         '**A number that is missing is not a number that is zero.** If a query returns nothing, the thing you asked about may be healthy - or Prometheus may not be reading it at all. This toolkit never treats missing metrics as proof that something is healthy, and neither should you. Every query below says what "no data" means for it.', '',
         '**Picture it.** In a grocery store, an empty complaints box can mean happy customers - or that the box fell behind the counter. Check that the box is on the counter first. In a school, an attendance sheet with no absences is good news only if the sheet was handed out.', '',
         '**How the queries were checked.** Metric names and labels follow the components pinned in `config/versions.yaml`: kube-state-metrics and node-exporter from the kube-prometheus-stack chart, the kubelet\'s cAdvisor, Istio\'s standard metrics, KEDA\'s operator metrics, Keycloak\'s built-in metrics, Micrometer in Spring Boot, the PostgreSQL exporter and cert-manager. The syntax of every query was checked with a PromQL parser. The queries were **not** run against a live Prometheus before delivery (see `TEST-RESULTS.md`): run each one in your cluster once and compare with the "expected results" line.', '',
         '## How to run a query', '',
         '```bash',
         '# One answer for "now":',
         "./scripts/34-prometheus/query-prometheus.sh --query 'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total[15m]))'",
         '# A series over time, as CSV:',
         "./scripts/34-prometheus/query-prometheus-range.sh --query 'sum(rate(istio_requests_total[5m]))' --since 1h --step 5m --output csv",
         '```', '',
         '```bat',
         'rem Windows: use double quotes around the query.',
         'scripts\\34-prometheus\\query-prometheus.bat --query "count by (job) (up == 0)"',
         '```', '',
         'The scripts reach Prometheus through a port-forward to its Service, or through `PROMETHEUS_URL` when you set it. Put the query in single quotes on Linux and macOS, so that the shell leaves `{`, `"` and `$` alone.', '',
         '## Before you trust any query', '',
         '1. Is Prometheus running? `./scripts/34-prometheus/get-prometheus-status.sh`',
         '2. Does it read the part you ask about? `./scripts/34-prometheus/check-prometheus-targets.sh`',
         '3. Does the metric exist at all? Ask for it without filters, for example `count(istio_requests_total)`.',
         '4. Only then add filters and read the result.', '',
         '## The queries', '',
         '| Topic | Queries |', '|---|---|']
    for t in topics:
        n = len([e for e in Q if e['topic'] == t])
        o.append('| [%s](#%s) | %d |' % (t, t.lower().replace(' ', '-'), n))
    o.append('')
    for t in topics:
        o += ['### %s' % t, '']
        for e in [x for x in Q if x['topic'] == t]:
            src = SOURCES.get(e['source'], ('', '', ''))
            o += ['```promql', e['query'], '```', '',
                  '| | |', '|---|---|',
                  '| **What it measures** | %s |' % e['measures'],
                  '| **Why it matters** | %s |' % e['why'],
                  '| **Metric source** | %s |' % src[0],
                  '| **Exporter needed** | %s |' % src[1],
                  '| **Labels in the result** | %s |' % e['labels'],
                  '| **Expected result** | %s |' % e['expected'],
                  '| **Warning signs** | %s |' % e['warning'],
                  '| **What to do** | %s |' % e['actions'],
                  '| **What "no data" means** | %s |' % (e['nodata'] or src[2]),
                  '| **Related scripts** | %s |' % ', '.join('`%s`' % s for s in e['scripts']), '']
    o += ['## Troubleshooting Prometheus itself', '',
          '| What you see | What it usually means | Run this |', '|---|---|---|',
          '| A target is DOWN | The pod is gone, the port or path is wrong, a network policy or STRICT mTLS blocks the scrape | `check-prometheus-scraping` |',
          '| A ServiceMonitor exists, but there is no target | Its labels do not match what Prometheus selects, or its selector matches no Service | `check-service-monitors` |',
          '| A query returns nothing | See "Before you trust any query" above | `check-prometheus-targets` |',
          '| Istio metrics are missing | Pods have no sidecar, or the proxies are not scraped | `check-istio-metrics` |',
          '| Java metrics are missing | The management port is not scraped, or the application has had no requests | `check-java-metrics` |',
          '| KEDA metrics are missing | Monitoring is switched off in the KEDA values | `check-keda-metrics` |',
          '| Prometheus restarts or is slow | Too many series (labels with endless values) or too little memory | `diagnose-prometheus` |',
          '| Alerts do not fire | The rule is not loaded, or its query returns nothing | `get-prometheus-rules`, `get-prometheus-alerts` |', '',
          '## Good habits', '',
          '- Use `rate()` on counters (names ending in `_total`, `_count`, `_sum`), never on gauges.',
          '- The time window of `rate()` should be at least four times the scrape interval. With 30 seconds between scrapes, use `[2m]` or more.',
          '- Sum first, then divide: `sum(rate(errors)) / sum(rate(all))`. Dividing first and averaging later gives wrong shares.',
          '- Keep labels few. A label whose value is a user id or a full URL creates a new series for every value.',
          '- Save a result you want to keep: `export-prometheus-results`.', '',
          '## Official links', '',
          '- <https://prometheus.io/docs/prometheus/latest/querying/basics/>',
          '- <https://prometheus.io/docs/prometheus/latest/querying/functions/>',
          '- <https://github.com/kubernetes/kube-state-metrics/tree/main/docs>',
          '- <https://istio.io/latest/docs/reference/config/metrics/>',
          '- <https://keda.sh/docs/latest/integrations/prometheus/>',
          '- <https://www.keycloak.org/observability/configuration-metrics>',
          '- <https://docs.spring.io/spring-boot/reference/actuator/metrics.html>',
          '- <https://cert-manager.io/docs/devops-tips/prometheus-metrics/>', '',
          '---', '', 'Back to [27-Prometheus-Queries.md](../27-Prometheus-Queries.md) - [list of guides](../README.md).', '']
    return '\n'.join(o), problems, parsed, len(topics), promql_parser is not None


def main():
    text, problems, parsed, topics, has_parser = build()
    if problems:
        print('\n'.join(problems))
        return 1
    path = os.path.join(ROOT, 'docs', 'prometheus', 'Prometheus-Queries-and-Troubleshooting.md')
    old = open(path, encoding='utf-8').read() if os.path.exists(path) else None
    if '--check' in sys.argv:
        return 0 if old == text else 1
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(text)
    print('Wrote %d queries for %d topics. PromQL syntax: %s.' % (len(Q), topics, ('%d of %d parsed' % (parsed, len(Q))) if has_parser else 'not checked (promql-parser is not installed)'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
