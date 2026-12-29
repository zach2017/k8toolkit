#!/bin/bash
# ---------------------------------------------------------------------------
# Mock of Keycloak's kcadm.sh for unit tests. It keeps a tiny "server state"
# in $KCADM_MOCK_DIR and records every call (arguments only) in calls.log.
# It checks the things the real tool would reject: missing sign-in, bodies
# that are not valid JSON, and leftover @@...@@ placeholders.
#   KCADM_MOCK_FAIL_LOGINS=N   the first N sign-in attempts fail
# ---------------------------------------------------------------------------
D="${KCADM_MOCK_DIR:?KCADM_MOCK_DIR is not set}"
mkdir -p "$D"; touch "$D/realms" "$D/clients" "$D/users" "$D/roles" "$D/groups" "$D/mappers"
printf '%s\n' "$*" >> "$D/calls.log"
args=("$@"); file=""; query=""
for ((i = 0; i < ${#args[@]}; i++)); do
  case "${args[i]}" in
    -f) file="${args[i+1]}" ;;
    -q) query="${query} ${args[i+1]}" ;;
  esac
done
body_ok() {
  [ -n "$file" ] || return 0
  python3 -c 'import json,sys; t=open(sys.argv[1]).read(); json.loads(t); sys.exit(1 if "@@" in t else 0)' "$file" \
    || { echo "mock: body is not valid JSON or still has placeholders: $file" >&2; return 1; }
}
case "$1 $2" in
  "config credentials")
    n="$(cat "$D/logins" 2>/dev/null || echo 0)"; n=$((n + 1)); echo "$n" > "$D/logins"
    [ -n "${KC_CLI_PASSWORD:-}" ] || { echo "mock: no password in KC_CLI_PASSWORD" >&2; exit 1; }
    case " $* " in *" --password "*) echo "mock: password given on the command line" >&2; exit 1 ;; esac
    [ "$n" -le "${KCADM_MOCK_FAIL_LOGINS:-0}" ] && { echo "Failed to send request - Connection refused" >&2; exit 1; }
    echo "$KC_CLI_PASSWORD" > "$D/last-password"; exit 0 ;;
esac
[ -f "$D/logins" ] || { echo "mock: not signed in" >&2; exit 1; }
case "$1" in
  get)
    case "$2" in
      realms/*) grep -qx "${2#realms/}" "$D/realms" || { echo "Resource not found" >&2; exit 1; }; echo "${2#realms/}" ;;
      clients)
        want="${query#* clientId=}"; want="${want%% *}"
        awk -F, -v w="$want" '$2 == w { print $1 }' "$D/clients" ;;
      clients/*/protocol-mappers/models)
        cid="${2#clients/}"; cid="${cid%%/*}"; awk -F, -v c="$cid" '$1 == c { print $2 }' "$D/mappers" ;;
      users)
        want="${query#* username=}"; want="${want%% *}"
        awk -F, -v w="$want" '$2 == w { print $1 }' "$D/users" ;;
      roles|groups) cat "$D/$2" ;;
      *) echo "mock: unsupported get $2" >&2; exit 1 ;;
    esac ;;
  create)
    body_ok || exit 1
    case "$2" in
      realms) python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["realm"])' "$file" >> "$D/realms" ;;
      partialImport)
        python3 - "$file" "$D" <<'PY'
import json, sys, os
doc = json.load(open(sys.argv[1])); d = sys.argv[2]
def have(f): return [l.strip().split(',')[-1] for l in open(os.path.join(d, f)) if l.strip()]
added = skipped = 0
def add(f, name, extra=''):
    global added, skipped
    if name in have(f): skipped += 1; return False
    n = sum(1 for _ in open(os.path.join(d, f))) + 1
    open(os.path.join(d, f), 'a').write('%s-%d,%s\n' % (f[:-1], n, name)); added += 1; return True
for r in doc.get('roles', {}).get('realm', []): add('roles', r['name'])
for g in doc.get('groups', []): add('groups', g['name'])
for c in doc.get('clients', []):
    if add('clients', c['clientId']):
        cid = [l.split(',')[0] for l in open(os.path.join(d, 'clients')) if l.strip().endswith(',' + c['clientId'])][0]
        for m in c.get('protocolMappers', []): open(os.path.join(d, 'mappers'), 'a').write('%s,%s\n' % (cid, m['name']))
        if c.get('secret'): open(os.path.join(d, 'secret-' + c['clientId']), 'w').write(c['secret'])
for u in doc.get('users', []):
    if add('users', u['username']):
        open(os.path.join(d, 'password-' + u['username']), 'w').write(u['credentials'][0]['value'])
print(json.dumps({"overwritten": 0, "added": added, "skipped": skipped, "errors": 0}, indent=1))
PY
        ;;
      clients/*/protocol-mappers/models)
        cid="${2#clients/}"; cid="${cid%%/*}"
        echo "${cid},$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["name"])' "$file")" >> "$D/mappers" ;;
      *) echo "mock: unsupported create $2" >&2; exit 1 ;;
    esac ;;
  update)
    body_ok || exit 1
    case "$2" in
      clients/*)
        cid="${2#clients/}"
        name="$(awk -F, -v c="$cid" '$1 == c { print $2 }' "$D/clients")"
        [ -n "$name" ] || { echo "Resource not found" >&2; exit 1; }
        python3 -c 'import json,sys
d=json.load(open(sys.argv[1]))
if "secret" in d: open(sys.argv[2],"w").write(d["secret"])' "$file" "$D/secret-$name" ;;
      users/*/reset-password)
        uid="${2#users/}"; uid="${uid%%/*}"
        name="$(awk -F, -v c="$uid" '$1 == c { print $2 }' "$D/users")"
        [ -n "$name" ] || { echo "Resource not found" >&2; exit 1; }
        python3 -c 'import json,sys; open(sys.argv[2],"w").write(json.load(open(sys.argv[1]))["value"])' "$file" "$D/password-$name" ;;
      realms/*) : ;;
      *) echo "mock: unsupported update $2" >&2; exit 1 ;;
    esac ;;
  add-roles) : ;;
  *) echo "mock: unsupported command $1" >&2; exit 1 ;;
esac
exit 0
