#!/bin/bash
# =============================================================================
# configure.sh - configure one Keycloak realm, safely repeatable.
#
# Runs in a Job that uses the Keycloak image, so the only tools are bash
# built-ins and kcadm.sh. What it does, in order:
#   1. waits for Keycloak and signs in (bounded retries)
#   2. creates the realm when it is missing (optionally updates its settings)
#   3. imports roles, groups, clients and users with "skip if it exists":
#      existing users keep their passwords, existing clients keep everything
#   4. keeps the listed client settings, client secrets and protocol mappers
#      in step with the chart values (only when the chart asks for it)
#   5. gives service accounts their roles
#   6. verifies that everything the chart describes exists
# It never deletes anything and never prints a password or secret.
# =============================================================================
set -u
shopt -u patsub_replacement 2>/dev/null || true      # keep "&" in passwords literal

KCADM="${KCADM:-/opt/keycloak/bin/kcadm.sh}"
CONFIG=/tmp/kcadm.config
CFG_DIR="${CONFIG_DIR:-/config}"
SEC_DIR="${SECRETS_DIR:-/secrets}"
REALM="${REALM_NAME:?REALM_NAME is not set}"
SERVER="${KEYCLOAK_URL:?KEYCLOAK_URL is not set}"

log()  { printf '[%(%H:%M:%S)T] %s\n' -1 "$*"; }
fail() { log "ERROR: $*"; exit 1; }
kc()   { "$KCADM" "$@" --config "$CONFIG"; }

# json_inner VALUE : VALUE escaped for use INSIDE a JSON string.
json_inner() {
  local s="$1"
  s="${s//\\/\\\\}"; s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
  printf '%s' "$s"
}
first_line() { local v="$1"; printf '%s' "${v%%$'\n'*}"; }

client_id_of() {     # CLIENT-ID -> internal id (empty when missing)
  first_line "$(kc get clients -r "$REALM" -q "clientId=$1" --fields id --format csv --noquotes 2>/dev/null)"
}
user_id_of() {
  first_line "$(kc get users -r "$REALM" -q "username=$1" -q exact=true --fields id --format csv --noquotes 2>/dev/null)"
}
named_id_of() {      # TYPE NAME -> id, for lists without an exact-name filter
  local line id rest
  kc get "$1" -r "$REALM" --fields id,name --format csv --noquotes 2>/dev/null | while IFS= read -r line; do
    id="${line%%,*}"; rest="${line#*,}"
    if [ "$rest" = "$2" ]; then printf '%s' "$id"; break; fi
  done
}

# ---------------------------------------------------------------- 1. sign in
log "Waiting for Keycloak at ${SERVER} (at most ${LOGIN_ATTEMPTS:-60} attempts, ${LOGIN_INTERVAL:-5}s apart)"
[ -r "${SEC_DIR}/admin/username" ] && [ -r "${SEC_DIR}/admin/password" ] \
  || fail "The configuration credentials are not mounted (check keycloak.credentialsSecret)."
attempt=0
until KC_CLI_PASSWORD="$(<"${SEC_DIR}/admin/password")" "$KCADM" config credentials --config "$CONFIG" \
        --server "$SERVER" --realm "${LOGIN_REALM:-master}" --user "$(<"${SEC_DIR}/admin/username")" >/tmp/login.out 2>&1; do
  attempt=$((attempt + 1))
  if [ "$attempt" -ge "${LOGIN_ATTEMPTS:-60}" ]; then
    while IFS= read -r l; do log "  $l"; done < /tmp/login.out
    fail "Could not sign in to Keycloak. Is it running, and does the credentials Secret match the administrator account?"
  fi
  sleep "${LOGIN_INTERVAL:-5}"
done
log "Signed in."

# ---------------------------------------------------------------- 2. realm
if kc get "realms/${REALM}" --fields realm >/dev/null 2>&1; then
  log "Realm '${REALM}' already exists."
  if [ "${UPDATE_REALM_SETTINGS:-false}" = true ]; then
    kc update "realms/${REALM}" -m -f "${CFG_DIR}/realm.json" || fail "Could not update the settings of realm '${REALM}'."
    log "Realm settings were updated from the chart values."
  else
    log "Realm settings were left as they are (manage.updateRealmSettings is false)."
  fi
else
  kc create realms -f "${CFG_DIR}/realm.json" || fail "Could not create realm '${REALM}'."
  log "Realm '${REALM}' was created."
fi

# ---------------------------------------------------------------- 3. import
content="$(<"${CFG_DIR}/import.json")"
while IFS= read -r name; do
  [ -n "$name" ] || continue
  f="${SEC_DIR}/users/${name}"
  [ -r "$f" ] || fail "No password for user '${name}': the users Secret has no key '${name}'. Create it with create-keycloak-demo-users-secret."
  content="${content//@@USER_PASSWORD:${name}@@/$(json_inner "$(<"$f")")}"
done < "${CFG_DIR}/users.list"
while IFS= read -r name; do
  [ -n "$name" ] || continue
  f="${SEC_DIR}/clients/${name}"
  [ -r "$f" ] || fail "No secret for client '${name}': mount its Secret (clients[].secretName) with the key 'client-secret'."
  content="${content//@@CLIENT_SECRET:${name}@@/$(json_inner "$(<"$f")")}"
done < "${CFG_DIR}/confidential-clients.list"
( umask 077; printf '%s\n' "$content" > /tmp/import.json )
content=""
log "Importing roles, groups, clients and users (existing ones are skipped, never overwritten)"
kc create partialImport -r "$REALM" -s ifResourceExists=SKIP -o -f /tmp/import.json > /tmp/import.out 2>&1
rc=$?
rm -f /tmp/import.json
if [ "$rc" -ne 0 ]; then
  while IFS= read -r l; do log "  $l"; done < /tmp/import.out
  fail "The import was refused by Keycloak."
fi
# The answer lists what was added or skipped; it holds names and ids only.
while IFS= read -r l; do
  case "$l" in *'"added"'*|*'"skipped"'*|*'"overwritten"'*|*'"errors"'*) log "  ${l# }" ;; esac
done < /tmp/import.out

# ---------------------------------------------------------------- 4. managed settings
if [ "${UPDATE_CLIENTS:-false}" = true ]; then
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    cid="$(client_id_of "$name")"
    [ -n "$cid" ] || fail "Client '${name}' is missing after the import."
    kc update "clients/${cid}" -r "$REALM" -m -f "${CFG_DIR}/client__${name}.json" || fail "Could not update client '${name}'."
    log "Client '${name}': settings updated from the chart values."
  done < "${CFG_DIR}/clients.list"
fi
if [ "${SYNC_CLIENT_SECRETS:-true}" = true ]; then
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    cid="$(client_id_of "$name")"
    [ -n "$cid" ] || fail "Client '${name}' is missing after the import."
    ( umask 077; printf '{"secret":"%s"}\n' "$(json_inner "$(<"${SEC_DIR}/clients/${name}")")" > /tmp/client-secret.json )
    kc update "clients/${cid}" -r "$REALM" -m -f /tmp/client-secret.json >/dev/null 2>/tmp/err.out; rc=$?
    rm -f /tmp/client-secret.json
    [ "$rc" -eq 0 ] || { while IFS= read -r l; do log "  $l"; done < /tmp/err.out; fail "Could not set the secret of client '${name}'."; }
    log "Client '${name}': secret matches its Kubernetes Secret."
  done < "${CFG_DIR}/confidential-clients.list"
fi
while read -r client mapper; do
  [ -n "${client:-}" ] || continue
  cid="$(client_id_of "$client")"
  [ -n "$cid" ] || fail "Client '${client}' is missing, cannot add mapper '${mapper}'."
  found=no
  while IFS= read -r existing; do [ "$existing" = "$mapper" ] && found=yes; done \
    < <(kc get "clients/${cid}/protocol-mappers/models" -r "$REALM" --fields name --format csv --noquotes 2>/dev/null)
  if [ "$found" = yes ]; then
    log "Client '${client}': mapper '${mapper}' already exists."
  else
    kc create "clients/${cid}/protocol-mappers/models" -r "$REALM" -f "${CFG_DIR}/mapper__${client}__${mapper}.json" >/dev/null \
      || fail "Could not create mapper '${mapper}' of client '${client}'."
    log "Client '${client}': mapper '${mapper}' was created."
  fi
done < "${CFG_DIR}/mappers.list"

# ---------------------------------------------------------------- 5. service accounts
while read -r client kind role; do
  [ -n "${client:-}" ] || continue
  sa="service-account-${client}"
  if [ "$kind" = realm ]; then
    kc add-roles -r "$REALM" --uusername "$sa" --rolename "$role" >/dev/null 2>/tmp/err.out
  else
    kc add-roles -r "$REALM" --uusername "$sa" --cclientid "${kind#client:}" --rolename "$role" >/dev/null 2>/tmp/err.out
  fi || { while IFS= read -r l; do log "  $l"; done < /tmp/err.out; fail "Could not give role '${role}' to the service account of '${client}'."; }
  log "Service account of '${client}': has role '${role}' (${kind})."
done < "${CFG_DIR}/service-account-roles.list"

# ---------------------------------------------------------------- 6. verify
missing=0
check() { if [ -n "$2" ]; then log "  ok       $1"; else log "  MISSING  $1"; missing=$((missing + 1)); fi; }
log "Verifying realm '${REALM}'"
while IFS= read -r n; do [ -n "$n" ] && check "role ${n}" "$(named_id_of roles "$n")"; done < "${CFG_DIR}/roles.list"
while IFS= read -r n; do [ -n "$n" ] && check "group ${n}" "$(named_id_of groups "$n")"; done < "${CFG_DIR}/groups.list"
while IFS= read -r n; do [ -n "$n" ] && check "client ${n}" "$(client_id_of "$n")"; done < "${CFG_DIR}/clients.list"
while IFS= read -r n; do [ -n "$n" ] && check "user ${n}" "$(user_id_of "$n")"; done < "${CFG_DIR}/users.list"
[ "$missing" -eq 0 ] || fail "${missing} expected resource(s) are missing."
log "Realm '${REALM}' is configured. Nothing was deleted; passwords of existing users were not changed."
