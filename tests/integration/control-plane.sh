#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# control-plane.sh - start or stop a local, control-plane-only Kubernetes
# (etcd + kube-apiserver + controller-manager + scheduler, NO kubelet).
#
# Why: integration tests can exercise real API behaviour (RBAC, validation,
# CRDs, server-side dry run, Helm installs) without Docker, Kind or a cloud.
# Limits: no containers run. Logs, exec and port-forward are unavailable.
# Pods are marked Running by a tiny simulator (see fake-kubelet.sh).
#
# Usage: control-plane.sh start|stop|status [--dir DIR] [--port PORT]
# Needs: etcd, kube-apiserver, kube-controller-manager, kube-scheduler,
#        kubectl, openssl on PATH.
# ---------------------------------------------------------------------------
set -u
ACTION="${1:-status}"; shift || true
CP_DIR="${TK_CP_DIR:-${TMPDIR:-/tmp}/tk-control-plane}"
PORT="${TK_CP_PORT:-16443}"
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) CP_DIR="$2"; shift ;;
    --port) PORT="$2"; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
PKI="$CP_DIR/pki"; LOGS="$CP_DIR/logs"; PIDS="$CP_DIR/pids"
ETCD_PORT=$((PORT + 1000)); ETCD_PEER=$((PORT + 1001))

need() { command -v "$1" >/dev/null 2>&1 || { echo "Missing dependency: $1" >&2; exit 3; }; }

gen_cert() { # name subject [san-ext]
  local name="$1" subj="$2" ext="${3:-}"
  openssl genrsa -out "$PKI/$name.key" 2048 >/dev/null 2>&1
  openssl req -new -key "$PKI/$name.key" -subj "$subj" -out "$PKI/$name.csr" >/dev/null 2>&1
  if [ -n "$ext" ]; then
    printf '%s\n' "$ext" > "$PKI/$name.ext"
    openssl x509 -req -in "$PKI/$name.csr" -CA "$PKI/ca.crt" -CAkey "$PKI/ca.key" -CAcreateserial \
      -out "$PKI/$name.crt" -days 30 -extfile "$PKI/$name.ext" >/dev/null 2>&1
  else
    openssl x509 -req -in "$PKI/$name.csr" -CA "$PKI/ca.crt" -CAkey "$PKI/ca.key" -CAcreateserial \
      -out "$PKI/$name.crt" -days 30 >/dev/null 2>&1
  fi
}

kubeconfig() { # file user-cert-name context-name
  local f="$1" u="$2" ctx="$3"
  kubectl config --kubeconfig="$f" set-cluster tk-local --server="https://127.0.0.1:$PORT" \
    --certificate-authority="$PKI/ca.crt" --embed-certs=true >/dev/null
  kubectl config --kubeconfig="$f" set-credentials "$u" --client-certificate="$PKI/$u.crt" \
    --client-key="$PKI/$u.key" --embed-certs=true >/dev/null
  kubectl config --kubeconfig="$f" set-context "$ctx" --cluster=tk-local --user="$u" >/dev/null
  kubectl config --kubeconfig="$f" use-context "$ctx" >/dev/null
  chmod 600 "$f"
}

start() {
  for t in etcd kube-apiserver kube-controller-manager kube-scheduler kubectl openssl; do need "$t"; done
  mkdir -p "$PKI" "$LOGS" "$PIDS"; chmod 700 "$CP_DIR" "$PKI"
  if [ ! -f "$PKI/ca.crt" ]; then
    openssl genrsa -out "$PKI/ca.key" 2048 >/dev/null 2>&1
    openssl req -x509 -new -key "$PKI/ca.key" -subj "/CN=tk-local-ca" -days 30 -out "$PKI/ca.crt" >/dev/null 2>&1
    gen_cert apiserver "/CN=kube-apiserver" "subjectAltName=DNS:localhost,DNS:kubernetes,DNS:kubernetes.default,DNS:kubernetes.default.svc,IP:127.0.0.1,IP:10.96.0.1"
    gen_cert admin "/O=system:masters/CN=tk-admin"
    gen_cert viewer "/O=tk-viewers/CN=tk-viewer"
    openssl genrsa -out "$PKI/sa.key" 2048 >/dev/null 2>&1
    openssl rsa -in "$PKI/sa.key" -pubout -out "$PKI/sa.pub" >/dev/null 2>&1
  fi
  nohup etcd --data-dir "$CP_DIR/etcd" --listen-client-urls "http://127.0.0.1:$ETCD_PORT" \
    --advertise-client-urls "http://127.0.0.1:$ETCD_PORT" --listen-peer-urls "http://127.0.0.1:$ETCD_PEER" \
    --initial-advertise-peer-urls "http://127.0.0.1:$ETCD_PEER" --initial-cluster "default=http://127.0.0.1:$ETCD_PEER" \
    > "$LOGS/etcd.log" 2>&1 &
  echo $! > "$PIDS/etcd.pid"
  nohup kube-apiserver --etcd-servers="http://127.0.0.1:$ETCD_PORT" --secure-port="$PORT" --bind-address=127.0.0.1 \
    --tls-cert-file="$PKI/apiserver.crt" --tls-private-key-file="$PKI/apiserver.key" --client-ca-file="$PKI/ca.crt" \
    --service-account-key-file="$PKI/sa.pub" --service-account-signing-key-file="$PKI/sa.key" \
    --service-account-issuer=https://kubernetes.default.svc.cluster.local \
    --authorization-mode=Node,RBAC --service-cluster-ip-range=10.96.0.0/16 --allow-privileged=true \
    > "$LOGS/apiserver.log" 2>&1 &
  echo $! > "$PIDS/apiserver.pid"
  kubeconfig "$CP_DIR/admin.kubeconfig" admin tk-local
  kubeconfig "$CP_DIR/viewer.kubeconfig" viewer tk-local-viewer
  local i=0
  until kubectl --kubeconfig "$CP_DIR/admin.kubeconfig" get --raw=/readyz >/dev/null 2>&1; do
    i=$((i + 1)); [ "$i" -gt 90 ] && { echo "API server did not become ready (see $LOGS)" >&2; exit 7; }
    sleep 1
  done
  nohup kube-controller-manager --kubeconfig="$CP_DIR/admin.kubeconfig" \
    --service-account-private-key-file="$PKI/sa.key" --root-ca-file="$PKI/ca.crt" \
    --cluster-signing-cert-file="$PKI/ca.crt" --cluster-signing-key-file="$PKI/ca.key" \
    --use-service-account-credentials=true --controllers='*,-node-lifecycle-controller,-taint-eviction-controller' \
    --leader-elect=false --bind-address=127.0.0.1 --secure-port=$((PORT + 2000)) \
    > "$LOGS/controller-manager.log" 2>&1 &
  echo $! > "$PIDS/controller-manager.pid"
  nohup kube-scheduler --kubeconfig="$CP_DIR/admin.kubeconfig" --leader-elect=false \
    --bind-address=127.0.0.1 --secure-port=$((PORT + 2001)) > "$LOGS/scheduler.log" 2>&1 &
  echo $! > "$PIDS/scheduler.pid"
  echo "Control plane ready."
  echo "  export KUBECONFIG=$CP_DIR/admin.kubeconfig"
}

stop() {
  local f p
  for f in fake-kubelet scheduler controller-manager apiserver etcd; do
    if [ -f "$PIDS/$f.pid" ]; then
      p="$(cat "$PIDS/$f.pid")"
      kill "$p" 2>/dev/null
      rm -f "$PIDS/$f.pid"
    fi
  done
  echo "Control plane stopped. Data kept in $CP_DIR (delete it to reset)."
}

status() {
  local f p
  for f in etcd apiserver controller-manager scheduler fake-kubelet; do
    if [ -f "$PIDS/$f.pid" ] && p="$(cat "$PIDS/$f.pid")" && kill -0 "$p" 2>/dev/null; then
      echo "$f: running (pid $p)"
    else
      echo "$f: stopped"
    fi
  done
}

case "$ACTION" in
  start) start ;;
  stop) stop ;;
  status) status ;;
  *) echo "Usage: control-plane.sh start|stop|status [--dir DIR] [--port PORT]" >&2; exit 2 ;;
esac
