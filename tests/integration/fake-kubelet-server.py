#!/usr/bin/env python3
"""fake-kubelet-server.py - answer the kubelet "container logs" API for tests.

The test control plane has no kubelet, so "kubectl logs" would have nothing to
talk to. This small HTTPS server pretends to be the kubelet of every simulated
node and returns a fixed set of sample log lines, so that the log scripts
(get-pod-logs, search-logs, export-logs ...) can be tested through the real
API server. NO CONTAINER RUNS; the lines are canned. exec and port-forward are
not implemented.

Usage: fake-kubelet-server.py --port 16250 --cert FILE --key FILE
"""
import argparse
import ssl
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

SAMPLE = [
    "INFO  Starting application in pod {pod} container {container}",
    "INFO  GET /actuator/health 200 2ms",
    "WARN  Slow response from inventory-service: 1200 ms",
    "ERROR Request failed: java.net.ConnectException: Connection refused",
    "java.lang.IllegalStateException: order service unavailable",
    "\tat com.example.grocery.OrderService.place(OrderService.java:42)",
    "Caused by: java.net.ConnectException: Connection refused",
    "INFO  datasource url=jdbc:postgresql://postgresql:5432/app password=SuperSecret123 user=app",
    "INFO  outgoing header Authorization: Bearer eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJ1c2VyMSJ9.c2lnbmF0dXJl",
    "INFO  GET /api/hello 200 11ms",
    "INFO  GET /actuator/health 200 1ms",
    "INFO  Ready to serve requests",
]
PREVIOUS = [
    "INFO  Starting application in pod {pod} container {container}",
    "ERROR Could not connect to database: FATAL: password authentication failed for user \"app\"",
    "panic: giving up after 3 attempts",
]
STAMP = "2026-12-28T17:59:%02d.000000000Z"


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):       # keep the test output quiet
        pass

    def reply(self, code, body):
        data = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        url = urlparse(self.path)
        parts = [p for p in url.path.split("/") if p]
        if len(parts) != 4 or parts[0] != "containerLogs":
            self.reply(404, "not implemented by the simulated kubelet\n")
            return
        _, namespace, pod, container = parts
        q = {k: v[0] for k, v in parse_qs(url.query).items()}
        previous = q.get("previous") == "true"
        if previous and not pod.startswith(("crash", "oomer")):
            self.reply(400, 'previous terminated container "%s" in pod "%s" not found\n' % (container, pod))
            return
        if pod.startswith(("pullerr", "stuck")):
            self.reply(400, 'container "%s" in pod "%s" is waiting to start: ContainerCreating\n' % (container, pod))
            return
        lines = [l.format(pod=pod, container=container) for l in (PREVIOUS if previous else SAMPLE)]
        if q.get("timestamps") == "true":
            lines = [(STAMP % (i + 10)) + " " + l for i, l in enumerate(lines)]
        tail = q.get("tailLines")
        if tail is not None and tail.isdigit():
            lines = lines[-int(tail):] if int(tail) > 0 else []
        if q.get("follow") != "true":
            self.reply(200, "".join(l + "\n" for l in lines))
            return
        # follow: send the history, then one line per second for a while
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Transfer-Encoding", "chunked")
        self.end_headers()
        try:
            for l in lines + ["INFO  tick %d" % i for i in range(1, 600)]:
                data = (l + "\n").encode()
                self.wfile.write(b"%x\r\n%s\r\n" % (len(data), data))
                self.wfile.flush()
                if l.startswith("INFO  tick"):
                    time.sleep(1)
            self.wfile.write(b"0\r\n\r\n")
        except (BrokenPipeError, ConnectionResetError):
            pass


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--port", type=int, default=16250)
    ap.add_argument("--cert", required=True)
    ap.add_argument("--key", required=True)
    a = ap.parse_args()
    srv = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(a.cert, a.key)
    srv.socket = ctx.wrap_socket(srv.socket, server_side=True)
    srv.daemon_threads = True
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        sys.exit(0)


if __name__ == "__main__":
    main()
