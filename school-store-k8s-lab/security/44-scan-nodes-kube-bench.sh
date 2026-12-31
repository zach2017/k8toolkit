#!/usr/bin/env bash
# =============================================================================
# Security 44 - Inspect one node with kube-bench.
#
# ONE TASK: run kube-bench on one node and save its report. The job is removed
#           afterwards; nothing else changes.
#
# Usage:   ./44-scan-nodes-kube-bench.sh                  (the control-plane node)
#          ./44-scan-nodes-kube-bench.sh school-worker    (a worker node)
#
# What it is: the other scanners look at YOUR apps. kube-bench looks at the
#          building itself: how Kubernetes was installed on the node, checked
#          against the CIS Benchmark (a long, public safety checklist).
# School:  the building inspector checks wiring and fire doors - not what the
#          students are doing.
#
# Expect some FAIL and WARN lines. kind is built for learning, not for
# production. The value is in reading WHAT is checked and why.
# The full report is saved in generated/kube-bench-<node>.txt
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster

node="${1:-${CLUSTER_NAME}-control-plane}"
kubectl get node "$node" >/dev/null 2>&1 \
  || die "There is no node called '${node}'. See the names with: kubectl get nodes"

mkdir -p "$OUT_DIR"
job_file="${OUT_DIR}/kube-bench-job-${node}.yaml"
report="${OUT_DIR}/kube-bench-${node}.txt"

say "Preparing the inspection job for ${node}"
kubectl create namespace "$SCANNERS_NS" --dry-run=client -o yaml | kubectl apply -f -
kubectl -n "$SCANNERS_NS" delete job kube-bench --ignore-not-found --wait=true
sed -e "s|__NODE__|${node}|g" -e "s|__IMAGE__|${KUBE_BENCH_IMAGE}|g" \
  "${SECURITY_DIR}/scanners/kube-bench-job.template.yaml" > "$job_file"

say "Starting kube-bench (the first run also downloads its image)"
kubectl apply -f "$job_file"
if ! kubectl -n "$SCANNERS_NS" wait --for=condition=complete job/kube-bench --timeout=300s; then
  kubectl -n "$SCANNERS_NS" get pods -l app=kube-bench -o wide || true
  die "kube-bench did not finish. Look closer with: kubectl -n ${SCANNERS_NS} describe pods -l app=kube-bench"
fi

kubectl -n "$SCANNERS_NS" logs job/kube-bench > "$report"
kubectl -n "$SCANNERS_NS" delete job kube-bench --wait=false >/dev/null

say "The totals for ${node}"
grep -E '^[0-9]+ checks (PASS|FAIL|WARN|INFO)' "$report" || warn "No totals found - open the report to see what happened."

say "The first failed checks"
grep -E '^\[FAIL\]' "$report" | sed -n '1,12p' || info "No [FAIL] lines."

echo
ok "Full report: generated/$(basename "$report")"
info "Each [FAIL] has a matching 'Remediation' section in the report that says how to fix it."
