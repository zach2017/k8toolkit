#!/usr/bin/env bash
# =============================================================================
# FIX 09 - Switch on the pod safety rules for the namespace.
#
# ONE TASK: label the practice namespace so Kubernetes enforces the
#           "restricted" Pod Security Standard.
#
# Safe order: the script first does a DRY RUN. If pods that are running now
# would break the rules, it stops and tells you which fixes to do first
# (01, 02 and 03). Otherwise the next restart of those pods would be refused.
#
# Three labels are set:
#   enforce = refuse pods that break the rules
#   warn    = show a warning to whoever applies such YAML
#   audit   = write it in the cluster's audit log
#
# Then it PROVES the rule works by trying to sneak in a privileged pod
# (as a dry run, so nothing is really created).
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

level="restricted"

say "Dry run first: would any pod running now break the '${level}' rules?"
preview="$(kubectl label --dry-run=server --overwrite namespace "$PRACTICE_NS" \
  "pod-security.kubernetes.io/enforce=${level}" 2>&1 || true)"
printf '%s\n' "$preview"
if printf '%s\n' "$preview" | grep -qi 'violate'; then
  die "Some running pods still break the '${level}' rules (see the warnings above).
     Fix them first:  ./fix-01-runs-as-root.sh  ./fix-02-too-much-power.sh  ./fix-03-host-path.sh
     Then run this script again."
fi
ok "Every running pod already follows the '${level}' rules."

say "Switching the rules on for '${PRACTICE_NS}'"
kubectl label --overwrite namespace "$PRACTICE_NS" \
  "pod-security.kubernetes.io/enforce=${level}" \
  "pod-security.kubernetes.io/warn=${level}" \
  "pod-security.kubernetes.io/audit=${level}"

say "Proof: trying to sneak in a privileged pod (dry run - nothing is created)"
if kubectl -n "$PRACTICE_NS" run sneaky-pod --image="$(image_for 25)" --privileged \
     --dry-run=server 2>&1; then
  warn "The unsafe pod was NOT refused. Check the namespace labels: kubectl get namespace ${PRACTICE_NS} --show-labels"
else
  ok "Refused at the door. That 'Forbidden' message above is the rule doing its job."
fi

run_check check-09-pod-security.sh
