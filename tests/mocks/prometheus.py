#!/usr/bin/env python3
"""Mock Prometheus HTTP API for tests (no real Prometheus needed).

    python3 tests/mocks/prometheus.py PORT

Serves canned answers on 127.0.0.1:PORT for the calls the toolkit makes:
/-/ready, /api/v1/query, /api/v1/query_range, /api/v1/targets, /api/v1/rules,
/api/v1/alerts and /api/v1/label/NAME/values. The data describes a small demo
platform. A query that contains
    tk_no_data      answers with an empty result,
    tk_bad_query(   answers HTTP 400 with a Prometheus parse error.
A metric name that this mock does not know answers with an empty result, like
a real Prometheus does for a metric nobody exports.
"""
import json
import sys
import urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer

NOW = 1798500000
KNOWN = {
    'up': [({'__name__': 'up', 'job': 'istio-system/envoy-stats-monitor', 'namespace': 'demo', 'pod': 'java-api-server-7d9c-abcde'}, '1'),
           ({'__name__': 'up', 'job': 'monitoring/keda-operator', 'namespace': 'keda', 'pod': 'keda-operator-5f6b-xyz12'}, '1'),
           ({'__name__': 'up', 'job': 'kubelet', 'namespace': 'kube-system', 'instance': '10.0.0.4:10250'}, '0')],
    'istio_requests_total': [({'connection_security_policy': 'mutual_tls', 'destination_workload': 'java-api-server', 'response_code': '200'}, '12.5'),
                             ({'connection_security_policy': 'mutual_tls', 'destination_workload': 'java-api-server', 'response_code': '503'}, '0.25')],
    'istio_request_duration_milliseconds_bucket': [({'destination_workload': 'java-api-server'}, '48.2')],
    'istio_tcp_connections_opened_total': [({'destination_workload': 'postgresql'}, '3')],
    'pilot_xds': [({}, '9')],
    'pilot_proxy_convergence_time_bucket': [({}, '0.1')],
    'http_server_requests_seconds_count': [({'application': 'java-api-server', 'status': '200', 'uri': '/api/hello'}, '4.2')],
    'jvm_memory_used_bytes': [({'application': 'java-api-server', 'area': 'heap'}, '73400320')],
    'jvm_gc_pause_seconds_count': [({'application': 'java-api-server'}, '0.02')],
    'process_uptime_seconds': [({'application': 'java-api-server'}, '3600')],
    'keda_scaler_active': [({'scaledObject': 'java-api-server', 'scaler': 'prometheusScaler'}, '1')],
    'keda_scaler_metrics_value': [({'scaledObject': 'java-api-server', 'metric': 's0-prometheus'}, '18')],
    'keda_scaled_object_errors_total': [({'scaledObject': 'java-api-server'}, '0')],
    'keda_build_info': [({'version': '2.21.2'}, '1')],
    'kube_pod_container_status_restarts_total': [({'namespace': 'demo', 'pod': 'java-api-server-7d9c-abcde'}, '0')],
    'kube_deployment_status_replicas_available': [({'namespace': 'demo', 'deployment': 'java-api-server'}, '2')],
    'node_cpu_seconds_total': [({'instance': 'node-1'}, '0.31')],
    'container_cpu_usage_seconds_total': [({'namespace': 'demo', 'pod': 'java-api-server-7d9c-abcde'}, '0.05')],
    'prometheus_build_info': [({'version': '3.9.1'}, '1')],
}
TARGETS = [
    {'scrapePool': 'podMonitor/monitoring/envoy-stats-monitor/0', 'labels': {'namespace': 'demo', 'pod': 'java-api-server-7d9c-abcde'}, 'health': 'up', 'lastError': ''},
    {'scrapePool': 'podMonitor/monitoring/keda-operator/0', 'labels': {'namespace': 'keda', 'pod': 'keda-operator-5f6b-xyz12'}, 'health': 'up', 'lastError': ''},
    {'scrapePool': 'serviceMonitor/monitoring/monitoring-kube-prometheus-kubelet/0', 'labels': {'namespace': 'kube-system', 'instance': '10.0.0.4:10250'}, 'health': 'down', 'lastError': 'Get "https://10.0.0.4:10250/metrics": context deadline exceeded'},
]
RULES = {'groups': [{'name': 'toolkit.platform', 'rules': [
    {'name': 'TargetDown', 'type': 'alerting', 'state': 'firing', 'health': 'ok'},
    {'name': 'IstioMetricsMissing', 'type': 'alerting', 'state': 'inactive', 'health': 'ok'},
    {'name': 'toolkit:http_requests:rate5m', 'type': 'recording', 'health': 'ok'}]}]}
ALERTS = {'alerts': [{'labels': {'alertname': 'TargetDown', 'severity': 'warning'}, 'state': 'firing', 'annotations': {'summary': 'A scrape target is down'}}]}


def result_for(query):
    if 'tk_no_data' in query:
        return []
    out = []
    for name in sorted(KNOWN, key=len, reverse=True):
        if name in query:
            agg = query.lstrip().startswith(('count(', 'sum(', 'max(', 'min(', 'avg('))
            if agg:
                vals = [float(v) for _l, v in KNOWN[name]]
                val = len(vals) if query.lstrip().startswith('count(') else sum(vals)
                text = ('%d' % val) if float(val).is_integer() else repr(val)
                return [({}, text)]
            out = KNOWN[name]
            break
    return out


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def send(self, code, body, ctype='application/json'):
        data = body.encode('utf-8')
        self.send_response(code)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def ok(self, data):
        self.send(200, json.dumps({'status': 'success', 'data': data}, separators=(',', ':')))

    def do_GET(self):
        u = urllib.parse.urlsplit(self.path)
        q = urllib.parse.parse_qs(u.query)
        query = (q.get('query') or [''])[0]
        if u.path == '/-/ready':
            return self.send(200, 'Prometheus Server is Ready.\n', 'text/plain')
        if u.path in ('/api/v1/query', '/api/v1/query_range') and 'tk_bad_query(' in query:
            return self.send(400, json.dumps({'status': 'error', 'errorType': 'bad_data', 'error': 'invalid parameter "query": 1:1: parse error: unknown function with name "tk_bad_query"'}, separators=(',', ':')))
        if u.path == '/api/v1/query':
            return self.ok({'resultType': 'vector', 'result': [{'metric': m, 'value': [NOW, v]} for m, v in result_for(query)]})
        if u.path == '/api/v1/query_range':
            start = int(float((q.get('start') or [NOW - 300])[0])); end = int(float((q.get('end') or [NOW])[0])); step = int(float((q.get('step') or [60])[0]))
            pts = list(range(start, end + 1, step))[:5]
            return self.ok({'resultType': 'matrix', 'result': [{'metric': m, 'values': [[t, v] for t in pts]} for m, v in result_for(query)]})
        if u.path == '/api/v1/targets':
            return self.ok({'activeTargets': TARGETS, 'droppedTargets': []})
        if u.path == '/api/v1/rules':
            return self.ok(RULES)
        if u.path == '/api/v1/alerts':
            return self.ok(ALERTS)
        if u.path.startswith('/api/v1/label/') and u.path.endswith('/values'):
            label = urllib.parse.unquote(u.path[len('/api/v1/label/'):-len('/values')])
            if label == '__name__':
                return self.ok(sorted(KNOWN))
            vals = sorted({m[label] for series in KNOWN.values() for m, _v in series if label in m})
            return self.ok(vals)
        return self.send(404, '404 page not found\n', 'text/plain')


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 19090
    HTTPServer(('127.0.0.1', port), Handler).serve_forever()
