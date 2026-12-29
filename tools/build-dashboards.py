#!/usr/bin/env python3
"""Generate the Grafana dashboards in helm/monitoring/dashboards/.

The dashboards are plain Grafana JSON. Generating them keeps the five files
consistent (same data source variable, same layout rules) and valid JSON.
Edit the DASHBOARDS list below and run:  python3 tools/build-dashboards.py
"""
import json
import os

DS = {"type": "prometheus", "uid": "${datasource}"}


def panel(pid, title, exprs, x, y, w=12, h=8, kind="timeseries", unit="short", desc=""):
    targets = [{"refId": chr(65 + i), "datasource": DS, "expr": e, "legendFormat": leg, "instant": kind == "stat"}
               for i, (e, leg) in enumerate(exprs)]
    p = {"id": pid, "type": kind, "title": title, "description": desc, "datasource": DS,
         "gridPos": {"x": x, "y": y, "w": w, "h": h}, "targets": targets,
         "fieldConfig": {"defaults": {"unit": unit}, "overrides": []}, "options": {}}
    if kind == "timeseries":
        p["options"] = {"legend": {"displayMode": "table", "placement": "bottom", "calcs": ["lastNotNull", "max"]},
                        "tooltip": {"mode": "multi"}}
        p["fieldConfig"]["defaults"]["custom"] = {"lineWidth": 1, "fillOpacity": 8, "showPoints": "never"}
    else:
        p["options"] = {"reduceOptions": {"calcs": ["lastNotNull"], "fields": "", "values": False},
                        "colorMode": "value", "graphMode": "none", "textMode": "auto"}
        # A stat with no data must not look like a healthy zero.
        p["fieldConfig"]["defaults"]["noValue"] = "no data"
    return p


def dashboard(uid, title, description, variables, panels):
    templating = [{"name": "datasource", "label": "Data source", "type": "datasource", "query": "prometheus",
                   "current": {}, "hide": 0, "refresh": 1}]
    for name, label, query in variables:
        templating.append({"name": name, "label": label, "type": "query", "datasource": DS, "query": query,
                           "definition": query, "refresh": 2, "includeAll": True, "multi": True,
                           "allValue": ".*", "current": {}, "sort": 1})
    return {"uid": uid, "title": title, "description": description, "tags": ["k8s-platform-toolkit"],
            "schemaVersion": 39, "version": 1, "editable": True, "graphTooltip": 1, "refresh": "30s",
            "time": {"from": "now-1h", "to": "now"}, "timezone": "browser",
            "templating": {"list": templating}, "annotations": {"list": []}, "links": [], "panels": panels}


NS = 'namespace=~"$namespace"'
DASHBOARDS = [
    ("kubernetes-overview", dashboard(
        "tk-kubernetes-overview", "Toolkit / Kubernetes overview",
        "Pods, restarts, CPU and memory per namespace. Needs kube-state-metrics and the kubelet metrics (kube-prometheus-stack).",
        [("namespace", "Namespace", "label_values(kube_pod_info, namespace)")],
        [
            panel(1, "Running pods", [(f'sum(kube_pod_status_phase{{phase="Running",{NS}}})', "running")], 0, 0, 6, 4, "stat"),
            panel(2, "Pods not running", [(f'sum(kube_pod_status_phase{{phase=~"Pending|Failed|Unknown",{NS}}})', "not running")], 6, 0, 6, 4, "stat",
                  desc="Pending, Failed or Unknown. Should be 0."),
            panel(3, "Container restarts (last hour)", [(f'sum(increase(kube_pod_container_status_restarts_total{{{NS}}}[1h]))', "restarts")], 12, 0, 6, 4, "stat"),
            panel(4, "Deployments short of replicas", [(f'count((kube_deployment_spec_replicas{{{NS}}} - kube_deployment_status_replicas_available{{{NS}}}) > 0) or vector(0)', "deployments")], 18, 0, 6, 4, "stat"),
            panel(5, "Pods by phase", [(f'sum by (phase) (kube_pod_status_phase{{{NS}}})', "{{phase}}")], 0, 4),
            panel(6, "Container restarts by pod", [(f'sum by (namespace, pod) (increase(kube_pod_container_status_restarts_total{{{NS}}}[5m])) > 0', "{{namespace}}/{{pod}}")], 12, 4),
            panel(7, "CPU used by namespace (cores)", [(f'sum by (namespace) (rate(container_cpu_usage_seconds_total{{{NS},container!=""}}[5m]))', "{{namespace}}")], 0, 12),
            panel(8, "Memory used by namespace", [(f'sum by (namespace) (container_memory_working_set_bytes{{{NS},container!=""}})', "{{namespace}}")], 12, 12, unit="bytes"),
            panel(9, "Replicas wanted and available", [(f'sum by (deployment) (kube_deployment_spec_replicas{{{NS}}})', "{{deployment}} wanted"),
                                                      (f'sum by (deployment) (kube_deployment_status_replicas_available{{{NS}}})', "{{deployment}} available")], 0, 20, 24),
        ])),
    ("java-applications", dashboard(
        "tk-java-applications", "Toolkit / Java applications",
        "Requests, errors, latency and JVM health of the Spring Boot applications (metrics from /actuator/prometheus).",
        [("application", "Application", "label_values(http_server_requests_seconds_count, application)")],
        [
            panel(1, "Requests per second", [('sum by (application) (rate(http_server_requests_seconds_count{application=~"$application"}[1m]))', "{{application}}")], 0, 0, unit="reqps"),
            panel(2, "Server errors (5xx) share", [('sum by (application) (rate(http_server_requests_seconds_count{application=~"$application",status=~"5.."}[5m])) / sum by (application) (rate(http_server_requests_seconds_count{application=~"$application"}[5m]))', "{{application}}")], 12, 0, unit="percentunit",
                  desc="Share of requests answered with HTTP 5xx."),
            panel(3, "Response time, 95th percentile", [('histogram_quantile(0.95, sum by (le, application) (rate(http_server_requests_seconds_bucket{application=~"$application"}[5m])))', "{{application}}")], 0, 8, unit="s"),
            panel(4, "Requests by status", [('sum by (application, status) (rate(http_server_requests_seconds_count{application=~"$application"}[1m]))', "{{application}} {{status}}")], 12, 8, unit="reqps",
                  desc="401 and 403 show authentication and authorization at work."),
            panel(5, "JVM heap used", [('sum by (application) (jvm_memory_used_bytes{application=~"$application",area="heap"})', "{{application}}")], 0, 16, unit="bytes"),
            panel(6, "Process CPU", [('avg by (application) (process_cpu_usage{application=~"$application"})', "{{application}}")], 12, 16, unit="percentunit"),
            panel(7, "Live threads", [('sum by (application) (jvm_threads_live_threads{application=~"$application"})', "{{application}}")], 0, 24),
            panel(8, "Garbage collection time per second", [('sum by (application) (rate(jvm_gc_pause_seconds_sum{application=~"$application"}[5m]))', "{{application}}")], 12, 24, unit="s"),
        ])),
    ("istio-mesh", dashboard(
        "tk-istio-mesh", "Toolkit / Istio service mesh",
        "Traffic between workloads as measured by the Istio sidecars, including how much of it uses mutual TLS.",
        [("namespace", "Destination namespace", "label_values(istio_requests_total, destination_workload_namespace)")],
        [
            panel(1, "Requests per second (mesh)", [('sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[1m]))', "requests")], 0, 0, 6, 4, "stat", "reqps"),
            panel(2, "Success rate (non-5xx)", [('sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace",response_code!~"5.."}[5m])) / sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[5m]))', "success")], 6, 0, 6, 4, "stat", "percentunit"),
            panel(3, "Share of requests with mutual TLS", [('sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace",connection_security_policy="mutual_tls"}[5m])) / sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[5m]))', "mTLS")], 12, 0, 6, 4, "stat", "percentunit",
                  desc="Should be 100% for traffic between sidecars in a STRICT namespace."),
            panel(4, "Denied by authorization (403)", [('sum(rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace",response_code="403"}[5m]))', "403")], 18, 0, 6, 4, "stat", "reqps"),
            panel(5, "Requests by destination workload", [('sum by (destination_workload) (rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[1m]))', "{{destination_workload}}")], 0, 4, unit="reqps"),
            panel(6, "Requests by response code", [('sum by (destination_workload, response_code) (rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[1m]))', "{{destination_workload}} {{response_code}}")], 12, 4, unit="reqps"),
            panel(7, "Request duration, 95th percentile", [('histogram_quantile(0.95, sum by (le, destination_workload) (rate(istio_request_duration_milliseconds_bucket{reporter="destination",destination_workload_namespace=~"$namespace"}[5m])))', "{{destination_workload}}")], 0, 12, unit="ms"),
            panel(8, "Who calls whom", [('sum by (source_workload, destination_workload) (rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[5m]))', "{{source_workload}} -> {{destination_workload}}")], 12, 12, unit="reqps"),
            panel(9, "Requests by security policy", [('sum by (connection_security_policy) (rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"$namespace"}[1m]))', "{{connection_security_policy}}")], 0, 20, 24, unit="reqps",
                  desc="mutual_tls = encrypted with workload identities; none = plain text."),
        ])),
    ("keda-scaling", dashboard(
        "tk-keda-scaling", "Toolkit / KEDA autoscaling",
        "What KEDA measures, what it decides and how many replicas run.",
        [("namespace", "Namespace", "label_values(keda_scaler_metrics_value, exported_namespace)")],
        [
            panel(1, "Active scalers", [('sum(keda_scaler_active{exported_namespace=~"$namespace"})', "active")], 0, 0, 6, 4, "stat",
                  desc="1 = the trigger is above its activation threshold."),
            panel(2, "Scaler errors (last 10 minutes)", [('sum(increase(keda_scaler_detail_errors_total{exported_namespace=~"$namespace"}[10m]))', "errors")], 6, 0, 6, 4, "stat",
                  desc="Errors mean KEDA cannot read a trigger. That is not the same as zero load."),
            panel(3, "ScaledObjects with errors", [('sum(increase(keda_scaled_object_errors_total{exported_namespace=~"$namespace"}[10m]))', "errors")], 12, 0, 6, 4, "stat"),
            panel(4, "Paused ScaledObjects", [('sum(keda_scaled_object_paused{exported_namespace=~"$namespace"})', "paused")], 18, 0, 6, 4, "stat"),
            panel(5, "Value measured by each trigger", [('keda_scaler_metrics_value{exported_namespace=~"$namespace"}', "{{scaledObject}} {{metric}}")], 0, 4,
                  desc="Compare with the threshold in the ScaledObject."),
            panel(6, "Replicas wanted by the autoscaler and running", [('kube_horizontalpodautoscaler_status_desired_replicas{namespace=~"$namespace"}', "{{horizontalpodautoscaler}} wanted"),
                                                                    ('kube_horizontalpodautoscaler_status_current_replicas{namespace=~"$namespace"}', "{{horizontalpodautoscaler}} running")], 12, 4),
            panel(7, "Time to read each trigger", [('keda_scaler_metrics_latency_seconds{exported_namespace=~"$namespace"}', "{{scaledObject}} {{scaler}}")], 0, 12, unit="s"),
            panel(8, "Autoscaler limits", [('kube_horizontalpodautoscaler_spec_min_replicas{namespace=~"$namespace"}', "{{horizontalpodautoscaler}} min"),
                                         ('kube_horizontalpodautoscaler_spec_max_replicas{namespace=~"$namespace"}', "{{horizontalpodautoscaler}} max")], 12, 12),
        ])),
    ("keycloak", dashboard(
        "tk-keycloak", "Toolkit / Keycloak",
        "Availability, requests and JVM memory of Keycloak (metrics from the management port, /metrics).",
        [("namespace", "Namespace", "label_values(up{pod=~\"keycloak-.*\"}, namespace)")],
        [
            panel(1, "Keycloak instances up", [('sum(up{namespace=~"$namespace",pod=~"keycloak-.*"})', "up")], 0, 0, 6, 4, "stat",
                  desc="'no data' means Prometheus does not scrape Keycloak at all."),
            panel(2, "Requests per second", [('sum(rate(http_server_requests_seconds_count{namespace=~"$namespace",pod=~"keycloak-.*"}[1m]))', "requests")], 6, 0, 6, 4, "stat", "reqps"),
            panel(3, "Server errors per second", [('sum(rate(http_server_requests_seconds_count{namespace=~"$namespace",pod=~"keycloak-.*",status=~"5.."}[5m]))', "5xx")], 12, 0, 6, 4, "stat", "reqps"),
            panel(4, "Database connections in use", [('sum(agroal_active_count{namespace=~"$namespace",pod=~"keycloak-.*"})', "active")], 18, 0, 6, 4, "stat"),
            panel(5, "Requests by status", [('sum by (status) (rate(http_server_requests_seconds_count{namespace=~"$namespace",pod=~"keycloak-.*"}[1m]))', "{{status}}")], 0, 4, unit="reqps"),
            panel(6, "Response time, average", [('sum(rate(http_server_requests_seconds_sum{namespace=~"$namespace",pod=~"keycloak-.*"}[5m])) / sum(rate(http_server_requests_seconds_count{namespace=~"$namespace",pod=~"keycloak-.*"}[5m]))', "average")], 12, 4, unit="s"),
            panel(7, "JVM heap used", [('sum by (pod) (jvm_memory_used_bytes{namespace=~"$namespace",pod=~"keycloak-.*",area="heap"})', "{{pod}}")], 0, 12, unit="bytes"),
            panel(8, "Database pool", [('sum by (pod) (agroal_active_count{namespace=~"$namespace",pod=~"keycloak-.*"})', "{{pod}} in use"),
                                     ('sum by (pod) (agroal_available_count{namespace=~"$namespace",pod=~"keycloak-.*"})', "{{pod}} free")], 12, 12),
        ])),
]

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(root, "helm", "monitoring", "dashboards")
os.makedirs(out, exist_ok=True)
for name, dash in DASHBOARDS:
    path = os.path.join(out, name + ".json")
    with open(path, "w", encoding="ascii", newline="\n") as f:
        json.dump(dash, f, indent=2, sort_keys=False)
        f.write("\n")
    print("wrote", os.path.relpath(path, root), "(%d panels)" % len(dash["panels"]))
