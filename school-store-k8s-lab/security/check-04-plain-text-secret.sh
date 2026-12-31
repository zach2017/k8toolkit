#!/usr/bin/env bash
# =============================================================================
# CHECK 04 - Is a password sitting where anyone can read it?
#
# ONE TASK: look for secret-looking names (password, token, key...) in the
#           ConfigMaps and plain variables of the practice namespace.
#
# A ConfigMap is a notice board. Everyone who can look at the namespace can
# read it, and it is often copied into git, chat and bug reports.
# School:  the locker combination written on the hallway whiteboard.
# Fix:     ./fix-04-plain-text-secret.sh
# =============================================================================
source "$(dirname "${BASH_SOURCE[0]}")/lib-security.sh"
require_cluster
require_messy

check_start 04 "Are passwords kept off the notice board (no secrets in ConfigMaps or plain variables)?"

looks_secret='pass(word|wd)?|secret|token|api[_-]?key|private[_-]?key|credential'

# shellcheck disable=SC2016   # the $n and $k below belong to the go-template, not to bash
board_hits="$(kubectl -n "$PRACTICE_NS" get configmaps \
  -o go-template='{{range .items}}{{$n := .metadata.name}}{{range $k, $v := .data}}{{$n}} / {{$k}}{{"\n"}}{{end}}{{end}}' \
  2>/dev/null | grep -iE "$looks_secret" || true)"

variable_hits="$(kubectl -n "$PRACTICE_NS" get deployment "$MESSY" \
  -o go-template='{{range .spec.template.spec.containers}}{{range .env}}{{if .value}}{{.name}}{{"\n"}}{{end}}{{end}}{{end}}' \
  2>/dev/null | grep -iE "$looks_secret" || true)"

if [ -n "$board_hits" ]; then
  while read -r line; do
    [ -z "$line" ] || bad "ConfigMap entry looks like a secret: ${line}"
  done <<EOF
$board_hits
EOF
else
  good "no secret-looking entries in ConfigMaps"
fi

if [ -n "$variable_hits" ]; then
  while read -r line; do
    [ -z "$line" ] || bad "plain variable looks like a secret: ${line}"
  done <<EOF
$variable_hits
EOF
else
  good "no secret-looking plain variables in the Deployment"
fi

check_end "A password on a notice board is not a secret. Treat any password that was ever stored this way as leaked: change it." \
          "fix-04-plain-text-secret.sh"
