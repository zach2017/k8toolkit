#!/bin/bash
# =============================================================================
# kc-admin.sh - run the Keycloak admin CLI (kcadm.sh) INSIDE the Keycloak pod.
#
# The toolkit scripts call this helper with "kubectl exec". It signs in with
# the administrator name and password that are mounted from a Kubernetes
# Secret, so the password never leaves the pod, never appears on a command
# line and is never printed. Secret values that must be sent in (a new user
# password, a client secret) are read from standard input.
#
# Usage:
#   kc-admin.sh KCADM-ARGS...                      any kcadm.sh command
#   kc-admin.sh id clients REALM CLIENT-ID         print the internal id
#   kc-admin.sh id users REALM USERNAME
#   kc-admin.sh id groups REALM GROUP-NAME
#   kc-admin.sh id client-scopes REALM SCOPE-NAME
#   kc-admin.sh set-password REALM USERNAME [temporary]    password on stdin
#   kc-admin.sh set-client-secret REALM CLIENT-ID          secret on stdin
#   kc-admin.sh health [ready|live|started]            health check of this pod (no sign-in)
#   kc-admin.sh metrics                                 Prometheus metrics of this pod (no sign-in)
#   kc-admin.sh oidc REALM FIELD                        one value of the realm's OIDC discovery document
#   kc-admin.sh jwks REALM                              key ids (kid) of the realm's token-signing keys
#   kc-admin.sh tcp-check HOST PORT                     can this pod open a TCP connection?
#   kc-admin.sh ping                               "ok" when sign-in works
# Uses only bash built-ins and kcadm.sh (the image has no jq, grep or sed).
# =============================================================================
set -u
KCADM="${KCADM:-/opt/keycloak/bin/kcadm.sh}"
CONFIG="${KC_ADMIN_CONFIG:-/tmp/kcadm.config}"
SERVER="${KC_ADMIN_SERVER:-http://localhost:${KC_HTTP_PORT:-8080}${KC_HTTP_RELATIVE_PATH:-}}"
CRED_DIR="${KC_ADMIN_CREDENTIALS_DIR:-/etc/keycloak-admin}"

die() { printf '%s\n' "$2" >&2; exit "$1"; }

login() {
  local user err
  [ -r "${CRED_DIR}/username" ] && [ -r "${CRED_DIR}/password" ] \
    || die 14 "Administrator credentials are not mounted at ${CRED_DIR} (check admin.existingSecret of the chart)."
  user="$(<"${CRED_DIR}/username")"
  if ! err="$(KC_CLI_PASSWORD="$(<"${CRED_DIR}/password")" "$KCADM" config credentials \
        --config "$CONFIG" --server "$SERVER" --realm master --user "$user" 2>&1)"; then
    printf '%s\n' "$err" >&2
    die 10 "Could not sign in to Keycloak as '${user}'. The password in the Secret may no longer match the administrator account, or Keycloak is still starting."
  fi
}

# json_string VALUE : print VALUE as a JSON string literal.
json_string() {
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
  printf '"%s"' "$s"
}

# resource_id TYPE REALM NAME : print the internal id, or nothing.
resource_id() {
  local type="$1" realm="$2" name="$3" line id rest
  case "$type" in
    clients)
      "$KCADM" get clients --config "$CONFIG" -r "$realm" -q "clientId=${name}" --fields id --format csv --noquotes 2>/dev/null ;;
    users)
      "$KCADM" get users --config "$CONFIG" -r "$realm" -q "username=${name}" -q exact=true --fields id --format csv --noquotes 2>/dev/null ;;
    groups|client-scopes|roles)
      # These lists have no exact-name filter: read "id,name" lines and compare.
      "$KCADM" get "$type" --config "$CONFIG" -r "$realm" --fields id,name --format csv --noquotes 2>/dev/null \
        | while IFS= read -r line; do
            id="${line%%,*}"; rest="${line#*,}"
            if [ "$rest" = "$name" ]; then printf '%s\n' "$id"; break; fi
          done ;;
    *) die 2 "Unknown resource type '${type}' (use clients, users, groups, client-scopes or roles)." ;;
  esac
}

read_secret_stdin() {
  local v=""
  IFS= read -r v || true
  v="${v%$'\r'}"        # Windows pipes end lines with CR LF
  [ -n "$v" ] || die 2 "No value was received on standard input."
  printf '%s' "$v"
}

# http_get PORT PATH : plain-HTTP GET to this pod itself, with bash only (the
# image has no curl). Prints the status code on the first line, then the body.
http_get() {
  local port="$1" path="$2" status="" line
  exec 3<>"/dev/tcp/127.0.0.1/${port}" || die 15 "Nothing answers on port ${port} of this pod."
  printf 'GET %s HTTP/1.0\r\nHost: localhost\r\nAccept: */*\r\nConnection: close\r\n\r\n' "$path" >&3
  IFS= read -r status <&3 || true
  status="${status#* }"; status="${status%% *}"
  while IFS= read -r line <&3; do line="${line%$'\r'}"; [ -z "$line" ] && break; done
  printf '%s\n' "${status:-000}"
  cat <&3
  exec 3<&- 3>&-
}
# http_body PORT PATH : the body; fails unless the status is 200.
http_body() {
  local out status
  out="$(http_get "$1" "$2")" || exit $?
  status="${out%%$'\n'*}"
  [ "$status" = 200 ] || die 15 "GET $2 on port $1 answered with HTTP ${status}."
  printf '%s\n' "${out#*$'\n'}"
}
HTTP_PORT="${KC_HTTP_PORT:-8080}"
MGMT_PORT="${KC_HTTP_MANAGEMENT_PORT:-9000}"
REL="${KC_HTTP_RELATIVE_PATH:-}"; REL="${REL%/}"

cmd="${1:-}"
[ -n "$cmd" ] || die 2 "Usage: kc-admin.sh KCADM-ARGS... | id TYPE REALM NAME | set-password REALM USER | set-client-secret REALM CLIENT | ping | health [ready|live|started] | metrics | oidc REALM FIELD | jwks REALM | tcp-check HOST PORT"
case "$cmd" in
  health)
    case "${2:-ready}" in ready|live|started) ;; *) die 2 "Usage: kc-admin.sh health [ready|live|started]" ;; esac
    out="$(http_get "$MGMT_PORT" "${REL}/health/${2:-ready}")" || exit $?
    printf '%s\n' "${out#*$'\n'}"
    [ "${out%%$'\n'*}" = 200 ] || exit 15 ;;
  metrics)
    http_body "$MGMT_PORT" "${REL}/metrics" ;;
  oidc)
    [ $# -eq 3 ] || die 2 "Usage: kc-admin.sh oidc REALM FIELD   (for example: issuer, jwks_uri, token_endpoint)"
    body="$(http_body "$HTTP_PORT" "${REL}/realms/$2/.well-known/openid-configuration")" || exit $?
    v="${body#*\"$3\":\"}"
    [ "$v" != "$body" ] || die 6 "The discovery document of realm '$2' has no text field '$3'."
    printf '%s\n' "${v%%\"*}" ;;
  jwks)
    [ $# -eq 2 ] || die 2 "Usage: kc-admin.sh jwks REALM"
    rest="$(http_body "$HTTP_PORT" "${REL}/realms/$2/protocol/openid-connect/certs")" || exit $?
    n=0
    while [[ $rest == *'"kid":"'* ]]; do
      rest="${rest#*\"kid\":\"}"; printf '%s\n' "${rest%%\"*}"; n=$((n + 1))
    done
    [ "$n" -gt 0 ] || die 15 "Realm '$2' publishes no signing keys." ;;
  tcp-check)
    [ $# -eq 3 ] || die 2 "Usage: kc-admin.sh tcp-check HOST PORT"
    if (exec 3<>"/dev/tcp/$2/$3") 2>/dev/null; then echo "open"; else die 15 "Cannot connect to $2:$3 from this pod."; fi ;;
  ping)
    login
    echo ok ;;
  id)
    [ $# -eq 4 ] || die 2 "Usage: kc-admin.sh id TYPE REALM NAME"
    login
    out="$(resource_id "$2" "$3" "$4")"
    [ -n "$out" ] || die 6 "Not found: $2 '$4' in realm '$3'."
    printf '%s\n' "${out%%$'\n'*}" ;;
  set-password)
    [ $# -ge 3 ] || die 2 "Usage: kc-admin.sh set-password REALM USERNAME [temporary]   (password on standard input)"
    realm="$2"; user="$3"; temporary=false
    [ "${4:-}" = temporary ] && temporary=true
    pw="$(read_secret_stdin)" || exit $?
    login
    uid="$(resource_id users "$realm" "$user")"; uid="${uid%%$'\n'*}"
    [ -n "$uid" ] || die 6 "User '${user}' was not found in realm '${realm}'."
    body="/tmp/kc-password.$$.json"
    ( umask 077; printf '{"type":"password","temporary":%s,"value":%s}\n' "$temporary" "$(json_string "$pw")" > "$body" )
    pw=""
    "$KCADM" update "users/${uid}/reset-password" --config "$CONFIG" -r "$realm" -n -f "$body"; rc=$?
    rm -f "$body"
    [ "$rc" -eq 0 ] || die 1 "Keycloak refused the new password (it may not satisfy the realm's password policy)."
    echo "Password of user '${user}' was set." ;;
  set-client-secret)
    [ $# -eq 3 ] || die 2 "Usage: kc-admin.sh set-client-secret REALM CLIENT-ID   (secret on standard input)"
    realm="$2"; client="$3"
    secret="$(read_secret_stdin)" || exit $?
    login
    cid="$(resource_id clients "$realm" "$client")"; cid="${cid%%$'\n'*}"
    [ -n "$cid" ] || die 6 "Client '${client}' was not found in realm '${realm}'."
    body="/tmp/kc-client.$$.json"
    ( umask 077; printf '{"secret":%s}\n' "$(json_string "$secret")" > "$body" )
    secret=""
    "$KCADM" update "clients/${cid}" --config "$CONFIG" -r "$realm" -m -f "$body"; rc=$?
    rm -f "$body"
    [ "$rc" -eq 0 ] || die 1 "Keycloak refused the new client secret."
    echo "Secret of client '${client}' was set." ;;
  *)
    login
    exec "$KCADM" "$@" --config "$CONFIG" ;;
esac
