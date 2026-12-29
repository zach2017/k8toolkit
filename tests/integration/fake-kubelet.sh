#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# fake-kubelet.sh - make a control-plane-only cluster look alive for tests.
#
# It registers simulated nodes and then, in a loop, marks scheduled pods as
# Running/Ready (or as a failure state chosen with an annotation) and removes
# pods that are being deleted. NO CONTAINER EVER RUNS: exec and port-forward
# do not work, and "kubectl logs" returns canned sample lines served by
# fake-kubelet-server.py. This is a test double, not a cluster.
#
#   tk.test/simulate: running (default) | notready | crashloop | imagepull |
#                     oom | failed | succeeded | pending
#   Pods owned by a Job default to "succeeded".
#
# Usage: fake-kubelet.sh [--nodes N | --node-names a,b] [--interval SECONDS] [--once]
# Needs: kubectl, jq, and KUBECONFIG pointing at the test control plane.
# ---------------------------------------------------------------------------
set -u
NODES=2; INTERVAL=1; ONCE=0; NODE_NAMES=""
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CP_DIR="${TK_CP_DIR:-${TMPDIR:-/tmp}/tk-control-plane}"
KUBELET_PORT="${TK_KUBELET_PORT:-16250}"
while [ $# -gt 0 ]; do
  case "$1" in
    --nodes) NODES="$2"; shift ;;
    --node-names) NODE_NAMES="$2"; shift ;;
    --interval) INTERVAL="$2"; shift ;;
    --once) ONCE=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
command -v jq >/dev/null 2>&1 || { echo "Missing dependency: jq" >&2; exit 3; }
command -v kubectl >/dev/null 2>&1 || { echo "Missing dependency: kubectl" >&2; exit 3; }

register_nodes() {
  local i name now
  now="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  i=1
  [ -n "$NODE_NAMES" ] && NODES="$(printf '%s' "$NODE_NAMES" | tr ',' '\n' | grep -c .)"
  while [ "$i" -le "$NODES" ]; do
    name="tk-node-$i"
    [ -n "$NODE_NAMES" ] && name="$(printf '%s' "$NODE_NAMES" | cut -d, -f"$i")"
    if ! kubectl get node "$name" >/dev/null 2>&1; then
      kubectl create -f - >/dev/null <<NODE
apiVersion: v1
kind: Node
metadata:
  name: $name
  labels:
    kubernetes.io/hostname: $name
    kubernetes.io/os: linux
    kubernetes.io/arch: amd64
    topology.kubernetes.io/zone: zone-$i
    tk.test/simulated: "true"
NODE
    fi
    kubectl patch node "$name" --subresource=status --type=merge -p "$(jq -n --arg now "$now" --arg ip "127.0.0.1" --argjson port "$KUBELET_PORT" '{
      status: {
        daemonEndpoints: {kubeletEndpoint: {Port: $port}},
        capacity: {cpu: "4", memory: "8Gi", pods: "110", "ephemeral-storage": "50Gi"},
        allocatable: {cpu: "3800m", memory: "7Gi", pods: "110", "ephemeral-storage": "45Gi"},
        addresses: [{type: "InternalIP", address: $ip}, {type: "Hostname", address: "localhost"}],
        nodeInfo: {kubeletVersion: "v0.0.0-simulated", containerRuntimeVersion: "simulated://0", osImage: "Simulated Linux",
                   operatingSystem: "linux", architecture: "amd64", kernelVersion: "0", kubeProxyVersion: "", machineID: "sim",
                   systemUUID: "sim", bootID: "sim"},
        conditions: [
          {type: "Ready", status: "True", reason: "KubeletReady", message: "simulated node is ready", lastHeartbeatTime: $now, lastTransitionTime: $now},
          {type: "MemoryPressure", status: "False", reason: "KubeletHasSufficientMemory", message: "simulated", lastHeartbeatTime: $now, lastTransitionTime: $now},
          {type: "DiskPressure", status: "False", reason: "KubeletHasNoDiskPressure", message: "simulated", lastHeartbeatTime: $now, lastTransitionTime: $now},
          {type: "PIDPressure", status: "False", reason: "KubeletHasSufficientPID", message: "simulated", lastHeartbeatTime: $now, lastTransitionTime: $now}
        ]
      }}')" >/dev/null
    # The API server taints new nodes as not-ready; no real kubelet removes it here.
    kubectl taint node "$name" node.kubernetes.io/not-ready:NoSchedule- >/dev/null 2>&1
    i=$((i + 1))
  done
}

JQ_STATUS='
def cstatus($sim; $now):
  {name: .name, image: .image, imageID: ("simulated://" + .image), containerID: ("simulated://" + .name)} +
  (if $sim == "crashloop" then {ready: false, started: false, restartCount: 5,
        state: {waiting: {reason: "CrashLoopBackOff", message: ("back-off 5m0s restarting failed container=" + .name)}},
        lastState: {terminated: {exitCode: 1, reason: "Error", startedAt: $now, finishedAt: $now}}}
   elif $sim == "imagepull" then {ready: false, started: false, restartCount: 0,
        state: {waiting: {reason: "ImagePullBackOff", message: ("Back-off pulling image \"" + .image + "\"")}}}
   elif $sim == "oom" then {ready: true, started: true, restartCount: 2, state: {running: {startedAt: $now}},
        lastState: {terminated: {exitCode: 137, reason: "OOMKilled", startedAt: $now, finishedAt: $now}}}
   elif $sim == "failed" then {ready: false, started: false, restartCount: 0,
        state: {terminated: {exitCode: 1, reason: "Error", startedAt: $now, finishedAt: $now}}}
   elif $sim == "succeeded" then {ready: false, started: false, restartCount: 0,
        state: {terminated: {exitCode: 0, reason: "Completed", startedAt: $now, finishedAt: $now}}}
   elif $sim == "notready" then {ready: false, started: true, restartCount: 0, state: {running: {startedAt: $now}}}
   else {ready: true, started: true, restartCount: 0, state: {running: {startedAt: $now}}} end);
.items | to_entries[] | .key as $n | .value
| select(.spec.nodeName != null and .metadata.deletionTimestamp == null and (.status.containerStatuses == null))
| (.metadata.annotations["tk.test/simulate"] // (if ((.metadata.ownerReferences // []) | map(.kind) | index("Job")) then "succeeded" else "running" end)) as $sim
| select($sim != "pending")
| ($sim == "running" or $sim == "oom") as $ready
| {ns: .metadata.namespace, name: .metadata.name,
   patch: {status: {
     phase: (if $sim == "failed" then "Failed" elif $sim == "succeeded" then "Succeeded" elif $sim == "imagepull" then "Pending" else "Running" end),
     hostIP: "10.0.0.11", podIP: ($net + "." + (($n % 240) + 10 | tostring)), podIPs: [{ip: ($net + "." + (($n % 240) + 10 | tostring))}], startTime: $now,
     conditions: [
       {type: "PodScheduled", status: "True", lastTransitionTime: $now},
       {type: "Initialized", status: "True", lastTransitionTime: $now},
       {type: "ContainersReady", status: (if $ready then "True" else "False" end), lastTransitionTime: $now, reason: (if $ready then null else "ContainersNotReady" end)},
       {type: "Ready", status: (if $ready then "True" else "False" end), lastTransitionTime: $now, reason: (if $ready then null else "ContainersNotReady" end)}],
     initContainerStatuses: [(.spec.initContainers // [])[] | {name: .name, image: .image, imageID: ("simulated://" + .image), ready: true, restartCount: 0,
        state: {terminated: {exitCode: 0, reason: "Completed", startedAt: $now, finishedAt: $now}}}],
     containerStatuses: [.spec.containers[] | cstatus($sim; $now)]}}}
| @json'

sync_pods() {
  local now line ns name patch
  now="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  # Pods being deleted: no kubelet will ever confirm, so remove them.
  kubectl get pods -A -o json 2>/dev/null \
    | jq -r '.items[] | select(.metadata.deletionTimestamp != null) | "\(.metadata.namespace) \(.metadata.name)"' \
    | while read -r ns name; do
        [ -n "$name" ] && kubectl delete pod -n "$ns" "$name" --grace-period=0 --force >/dev/null 2>&1
      done
  kubectl get pods -A -o json 2>/dev/null \
    | jq -r --arg now "$now" --arg net "10.244.$((RANDOM % 250))" "$JQ_STATUS" \
    | while IFS= read -r line; do
        ns="$(printf '%s' "$line" | jq -r '.ns')"; name="$(printf '%s' "$line" | jq -r '.name')"
        patch="$(printf '%s' "$line" | jq -c '.patch')"
        kubectl patch pod -n "$ns" "$name" --subresource=status --type=merge -p "$patch" >/dev/null 2>&1
      done
}

# Simulated kubelet log endpoint (canned lines) so that "kubectl logs" answers.
start_log_server() {
  command -v python3 >/dev/null 2>&1 && command -v openssl >/dev/null 2>&1 || return 0
  mkdir -p "$CP_DIR/pki" 2>/dev/null || return 0
  if [ ! -f "$CP_DIR/pki/kubelet.crt" ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -subj "/CN=localhost" -days 30 \
      -keyout "$CP_DIR/pki/kubelet.key" -out "$CP_DIR/pki/kubelet.crt" >/dev/null 2>&1 || return 0
  fi
  python3 "$HERE/fake-kubelet-server.py" --port "$KUBELET_PORT" --cert "$CP_DIR/pki/kubelet.crt" --key "$CP_DIR/pki/kubelet.key" &
  LOG_SERVER_PID=$!
}
LOG_SERVER_PID=""
register_nodes
if [ "$ONCE" = 1 ]; then sync_pods; exit 0; fi
start_log_server
trap '[ -n "$LOG_SERVER_PID" ] && kill "$LOG_SERVER_PID" 2>/dev/null; exit 0' INT TERM EXIT
while :; do
  sync_pods
  sleep "$INTERVAL"
done
