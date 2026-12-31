#!/usr/bin/env bash
# =============================================================================
# CHECK 05 - What is the app's ID badge allowed to do?
#
# ONE TASK: check the Messy Store's service account (its ID badge). PASS/FAIL.
#
# Three questions:
#   1. Does it wear its OWN badge, or the shared "default" one?
#   2. Could that badge do ANYTHING in the whole cluster? (cluster-admin)
#   3. Is the app handed a key to the Kubernetes office it never uses?
#
# School:  a visitor badge that opens the server room, the safe and the
#          principal's office. If it is ever lost, everything is lost.
# Fix:     ./fix-05-service-account.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 05 "Does the app wear its own badge with only the powers it needs?"

badge="$(messy_field '{.spec.template.spec.serviceAccountName}')"
badge="${badge:-default}"

if [ "$badge" = "default" ]; then
  bad "uses the shared 'default' service account, so rules cannot tell it apart from other apps"
else
  good "has its own service account: ${badge}"
fi

can_do_all="$(kubectl auth can-i '*' '*' --all-namespaces \
  --as="system:serviceaccount:${PRACTICE_NS}:${badge}" 2>/dev/null || true)"
if [ "$can_do_all" = "yes" ]; then
  bad "the badge '${badge}' may do ANYTHING in the whole cluster (cluster-admin)"
else
  good "the badge '${badge}' is not a cluster-wide master key"
fi

pod_key="$(messy_field '{.spec.template.spec.automountServiceAccountToken}')"
badge_key="$(kubectl -n "$PRACTICE_NS" get serviceaccount "$badge" \
  -o jsonpath='{.automountServiceAccountToken}' 2>/dev/null || true)"
if [ "$pod_key" = "false" ] || [ "$badge_key" = "false" ]; then
  good "no Kubernetes API key is handed to the pod"
else
  bad "a Kubernetes API key (token) is mounted into the pod although the app never uses it"
fi

check_end "If someone breaks into the app, they get whatever its badge can do. A badge with no powers is worth nothing to a thief." \
          "fix-05-service-account.sh"
