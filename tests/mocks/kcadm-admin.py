#!/usr/bin/env python3
"""Mock of Keycloak's admin CLI (kcadm.sh) for testing the administration scripts.

It keeps a small "server" in $KCADM_MOCK_DIR/state.json and records every call
(arguments only) in calls.log. It understands the command forms that the
toolkit uses, as documented in Keycloak's Admin CLI guide:

  config credentials ...                 password must come from KC_CLI_PASSWORD
  get PATH [-r REALM] [-q K=V] [--fields A,B] [--format csv --noquotes] [--offset N --limit N]
  create PATH [-r REALM] [-s K=V] [-f FILE|-] [-i] [-o]
  update PATH [-r REALM] [-s K=V] [-f FILE|-] [-n] [-m]
  delete PATH [-r REALM]
  add-roles / remove-roles / get-roles   --uusername | --gname | --rname, --rolename ...

It is NOT Keycloak: it checks only what the scripts rely on (sign-in first, no
password on the command line, valid JSON bodies, duplicates and missing things).
KCADM_MOCK_SEED=demo starts with the demonstration realm.
"""
import json
import os
import sys
import uuid

D = os.environ.get('KCADM_MOCK_DIR')
if not D:
    sys.exit('KCADM_MOCK_DIR is not set')
os.makedirs(D, exist_ok=True)
STATE = os.path.join(D, 'state.json')
argv = sys.argv[1:]
with open(os.path.join(D, 'calls.log'), 'a') as f:
    f.write(' '.join(argv) + '\n')


def fail(msg, code=1):
    sys.stderr.write(msg + '\n')
    sys.exit(code)


def new_realm(name, **kw):
    r = {'id': name, 'realm': name, 'enabled': True, 'displayName': '', 'clients': {}, 'users': {}, 'roles': {},
         'groups': {}, 'client-scopes': {}, 'events': [], 'sessions': {}, 'eventsConfig': {'eventsEnabled': False}}
    r.update(kw)
    return r


def seed():
    st = {'realms': {'master': new_realm('master', displayName='Keycloak')}}
    if os.environ.get('KCADM_MOCK_SEED') == 'demo':
        r = new_realm('demorealm', displayName='Kubernetes Security Demo', accessTokenLifespan=300, ssoSessionIdleTimeout=1800)
        for i, n in enumerate(['admin', 'developer', 'user', 'viewer', 'service-reader', 'service-writer']):
            r['roles'][n] = {'id': 'role-%d' % i, 'name': n, 'description': 'Demonstration role ' + n}
        for i, n in enumerate(['administrators', 'developers', 'users', 'viewers']):
            r['groups']['group-%d' % i] = {'id': 'group-%d' % i, 'name': n, 'path': '/' + n, 'realmRoles': []}
        for i, (cid, public, flows) in enumerate([('java-web-client', False, 'standard'), ('java-api-server', False, 'none'),
                                                  ('java-service-client', False, 'service'), ('java-admin', False, 'standard')]):
            r['clients']['client-%d' % i] = {
                'id': 'client-%d' % i, 'clientId': cid, 'enabled': True, 'publicClient': public, 'protocol': 'openid-connect',
                'standardFlowEnabled': flows == 'standard', 'serviceAccountsEnabled': flows == 'service',
                'directAccessGrantsEnabled': False, 'implicitFlowEnabled': False, 'bearerOnly': False,
                'redirectUris': ['https://app.demo.local/login/oauth2/code/keycloak'] if flows == 'standard' else [],
                'webOrigins': ['https://app.demo.local'] if flows == 'standard' else [], 'secret': 'mock-secret-' + cid,
                'protocolMappers': [], 'attributes': {'pkce.code.challenge.method': 'S256'} if flows == 'standard' else {}}
        for i, (u, g, roles) in enumerate([('admin', 'administrators', ['admin', 'developer', 'user']), ('developer', 'developers', ['developer', 'user']),
                                           ('user1', 'users', ['user']), ('viewer', 'viewers', ['viewer'])]):
            r['users']['user-%d' % i] = {'id': 'user-%d' % i, 'username': u, 'enabled': True, 'email': u + '@demo.local',
                                         'firstName': u.capitalize(), 'lastName': 'Demo', 'emailVerified': True,
                                         'realmRoles': list(roles), 'groups': [g]}
        r['sessions']['user-2'] = [{'id': 'session-1', 'username': 'user1', 'userId': 'user-2', 'ipAddress': '10.0.0.7',
                                    'start': 1798400000000, 'lastAccess': 1798400300000, 'clients': {'client-0': 'java-web-client'}}]
        r['events'] = [{'time': 1798400000000, 'type': 'LOGIN', 'clientId': 'java-web-client', 'userId': 'user-2', 'ipAddress': '10.0.0.7'},
                       {'time': 1798400100000, 'type': 'LOGIN_ERROR', 'clientId': 'java-web-client', 'userId': '', 'ipAddress': '10.0.0.9', 'error': 'invalid_user_credentials'}]
        st['realms']['demorealm'] = r
    return st


def load():
    if os.path.exists(STATE):
        return json.load(open(STATE))
    return seed()


def save(st):
    with open(STATE, 'w') as f:
        json.dump(st, f, indent=1)


# ---------------------------------------------------------------- arguments
cmd = argv[0] if argv else ''
if cmd == 'config' and len(argv) > 1 and argv[1] == 'credentials':
    if '--password' in argv:
        fail('mock: password given on the command line')
    if not os.environ.get('KC_CLI_PASSWORD'):
        fail('mock: no password in KC_CLI_PASSWORD')
    if os.environ.get('KC_CLI_PASSWORD') == 'wrong-password':
        fail('Invalid user credentials [invalid_grant]')
    open(os.path.join(D, 'logins'), 'a').write('1\n')
    sys.exit(0)
if not os.path.exists(os.path.join(D, 'logins')):
    fail('mock: not signed in')

path = ''
realm = 'master'
sets, queries, rolenames = [], {}, []
fields = None
csv = noquotes = print_id = print_out = False
body = None
target = {}
i = 1
while i < len(argv):
    a = argv[i]
    nxt = argv[i + 1] if i + 1 < len(argv) else ''
    if a in ('-r', '--target-realm'):
        realm = nxt; i += 2
    elif a in ('-s', '--set'):
        sets.append(nxt); i += 2
    elif a in ('-q', '--query'):
        k, _, v = nxt.partition('='); queries[k] = v; i += 2
    elif a in ('-F', '--fields'):
        fields = nxt.split(','); i += 2
    elif a == '--format':
        csv = nxt == 'csv'; i += 2
    elif a == '--noquotes':
        noquotes = True; i += 1
    elif a in ('-f', '--file'):
        try:
            text = sys.stdin.read() if nxt == '-' else open(nxt).read()
            body = json.loads(text)
        except Exception as e:                      # noqa: BLE001
            fail('mock: body is not valid JSON: %s' % e)
        if '@@' in json.dumps(body):
            fail('mock: body still has placeholders')
        i += 2
    elif a in ('-i', '--id'):
        print_id = True; i += 1
    elif a in ('-o', '--output'):
        print_out = True; i += 1
    elif a in ('-n', '--no-merge', '-m', '--merge', '--effective', '--available', '--all'):
        target[a.lstrip('-')] = True; i += 1
    elif a in ('--uusername', '--gname', '--rname', '--cclientid', '--uid', '--offset', '--limit', '--config'):
        target[a.lstrip('-')] = nxt; i += 2
    elif a == '--rolename':
        rolenames.append(nxt); i += 2
    elif not path and not a.startswith('-'):
        path = a; i += 1
    else:
        i += 1


def set_values(obj):
    for s in sets:
        k, _, v = s.partition('=')
        try:
            val = json.loads(v)
        except ValueError:
            val = v
        cur = obj
        parts = k.split('.')
        for p in parts[:-1]:
            cur = cur.setdefault(p, {})
        cur[parts[-1]] = val
    if isinstance(body, dict):
        obj.update(body)
    return obj


def emit(data):
    rows = data if isinstance(data, list) else [data]
    if fields:
        rows = [{f: r.get(f) for f in fields if f in r or csv} for r in rows]
    if csv:
        for r in rows:
            cells = []
            for f in (fields or list(r)):
                v = r.get(f)
                cell = '' if v is None else (json.dumps(v) if isinstance(v, (list, dict, bool)) else str(v))
                if isinstance(v, bool):
                    cell = 'true' if v else 'false'
                cells.append(cell if noquotes else '"%s"' % cell)
            print(','.join(cells))
    else:
        print(json.dumps(rows if isinstance(data, list) else rows[0], indent=2))


st = load()
if cmd in ('get', 'create', 'update', 'delete') and path.startswith('realms'):
    R = None
else:
    R = st['realms'].get(realm)
    if R is None and cmd:
        fail('Resource not found for url: realm %s [404]' % realm)
seg = path.split('/')


def need(coll, key, what):
    if key not in coll:
        fail('Resource not found: %s %s [404]' % (what, key))
    return coll[key]


def by(coll, field, value):
    return [o for o in coll.values() if o.get(field) == value]


def public(o, hide=('secret',)):
    return {k: v for k, v in o.items() if k not in hide}


# ---------------------------------------------------------------- commands
if cmd == 'get':
    if path == 'realms':
        emit([{k: v for k, v in r.items() if not isinstance(v, (dict, list))} for r in st['realms'].values()])
    elif seg[0] == 'realms' and len(seg) == 2:
        r = need(st['realms'], seg[1], 'realm')
        emit({k: v for k, v in r.items() if k not in ('clients', 'users', 'roles', 'groups', 'client-scopes', 'events', 'sessions')})
    elif path == 'serverinfo':
        emit({'systemInfo': {'version': '26.8.4'}})
    elif path == 'clients':
        rows = list(R['clients'].values())
        if 'clientId' in queries:
            rows = [c for c in rows if c['clientId'] == queries['clientId']]
        emit(rows)
    elif seg[0] == 'clients' and len(seg) == 2:
        emit(need(R['clients'], seg[1], 'client'))
    elif seg[0] == 'clients' and seg[2:] == ['client-secret']:
        emit({'type': 'secret', 'value': need(R['clients'], seg[1], 'client').get('secret', '')})
    elif seg[0] == 'clients' and seg[2:] == ['protocol-mappers', 'models']:
        emit(need(R['clients'], seg[1], 'client').get('protocolMappers', []))
    elif path == 'users':
        rows = list(R['users'].values())
        if 'username' in queries:
            q = queries['username']
            rows = [u for u in rows if (u['username'] == q if queries.get('exact') == 'true' else q in u['username'])]
        off = int(target.get('offset', 0)); lim = int(target.get('limit', 1000))
        emit([public(u, ('realmRoles', 'groups')) for u in rows[off:off + lim]])
    elif seg[0] == 'users' and len(seg) == 2:
        emit(public(need(R['users'], seg[1], 'user'), ('realmRoles', 'groups')))
    elif seg[0] == 'users' and seg[2:] == ['sessions']:
        need(R['users'], seg[1], 'user'); emit(R['sessions'].get(seg[1], []))
    elif seg[0] == 'users' and seg[2:] == ['groups']:
        u = need(R['users'], seg[1], 'user'); emit([g for g in R['groups'].values() if g['name'] in u.get('groups', [])])
    elif path == 'roles':
        emit(list(R['roles'].values()))
    elif seg[0] == 'roles' and len(seg) == 2:
        emit(need(R['roles'], seg[1], 'role'))
    elif path == 'groups':
        emit(list(R['groups'].values()))
    elif seg[0] == 'groups' and len(seg) == 2:
        emit(need(R['groups'], seg[1], 'group'))
    elif path == 'client-scopes':
        emit(list(R['client-scopes'].values()))
    elif path == 'events':
        off = int(target.get('offset', 0)); lim = int(target.get('limit', 100))
        emit(R['events'][off:off + lim])
    elif path == 'events/config':
        emit(R['eventsConfig'])
    else:
        fail('mock: unsupported get ' + path)
elif cmd == 'create':
    def add(coll, keyfield, obj, what):
        if by(coll, keyfield, obj.get(keyfield)):
            fail('%s exists with same %s [409 Conflict]' % (what, keyfield))
        obj.setdefault('id', '%s-%s' % (what, uuid.uuid4().hex[:8]))
        coll[obj['id']] = obj
        if print_id:
            print(obj['id'])
        else:
            sys.stderr.write("Created new %s with id '%s'\n" % (what, obj['id']))
    if path == 'realms':
        o = set_values({})
        if o.get('realm') in st['realms']:
            fail('Conflict detected. See logs for details [409 Conflict]')
        st['realms'][o['realm']] = new_realm(o['realm'], **{k: v for k, v in o.items() if k != 'realm'})
        sys.stderr.write("Created new realm with id '%s'\n" % o['realm'])
    elif path == 'clients':
        add(R['clients'], 'clientId', set_values({'enabled': True, 'protocol': 'openid-connect', 'protocolMappers': []}), 'client')
    elif path == 'users':
        add(R['users'], 'username', set_values({'enabled': True, 'realmRoles': [], 'groups': []}), 'user')
    elif path == 'roles':
        o = set_values({})
        if o.get('name') in R['roles']:
            fail('Role with name %s already exists [409 Conflict]' % o.get('name'))
        o.setdefault('id', 'role-' + uuid.uuid4().hex[:8]); R['roles'][o['name']] = o
        sys.stderr.write("Created new role with id '%s'\n" % o['name'])
    elif path == 'groups':
        add(R['groups'], 'name', set_values({'realmRoles': []}), 'group')
    elif path == 'client-scopes':
        add(R['client-scopes'], 'name', set_values({'protocol': 'openid-connect'}), 'client-scope')
    elif seg[0] == 'clients' and seg[2:] == ['protocol-mappers', 'models']:
        c = need(R['clients'], seg[1], 'client'); m = set_values({})
        if any(x.get('name') == m.get('name') for x in c.setdefault('protocolMappers', [])):
            fail('Protocol mapper exists with same name [409 Conflict]')
        m.setdefault('id', 'mapper-' + uuid.uuid4().hex[:8]); c['protocolMappers'].append(m)
        sys.stderr.write("Created new model with id '%s'\n" % m['id'])
    elif seg[0] == 'clients' and seg[2:] == ['client-secret']:
        c = need(R['clients'], seg[1], 'client'); c['secret'] = 'regenerated-' + uuid.uuid4().hex
        if print_out:
            emit({'type': 'secret', 'value': c['secret']})
    elif seg[0] == 'users' and seg[2:] == ['logout']:
        need(R['users'], seg[1], 'user'); R['sessions'].pop(seg[1], None)
    elif path == 'partialImport':
        added = skipped = 0
        for c in (body or {}).get('clients', []):
            if by(R['clients'], 'clientId', c['clientId']):
                skipped += 1
            else:
                c.setdefault('id', 'client-' + uuid.uuid4().hex[:8]); R['clients'][c['id']] = c; added += 1
        for role in (body or {}).get('roles', {}).get('realm', []):
            if role['name'] in R['roles']:
                skipped += 1
            else:
                R['roles'][role['name']] = dict(role, id='role-' + uuid.uuid4().hex[:8]); added += 1
        print(json.dumps({'overwritten': 0, 'added': added, 'skipped': skipped, 'errors': 0}, indent=1))
    else:
        fail('mock: unsupported create ' + path)
    save(st)
elif cmd == 'update':
    if seg[0] == 'realms' and len(seg) == 2:
        set_values(need(st['realms'], seg[1], 'realm'))
    elif seg[0] == 'clients' and len(seg) == 2:
        set_values(need(R['clients'], seg[1], 'client'))
    elif seg[0] == 'users' and len(seg) == 2:
        set_values(need(R['users'], seg[1], 'user'))
    elif seg[0] == 'users' and seg[2:] == ['reset-password']:
        u = need(R['users'], seg[1], 'user')
        open(os.path.join(D, 'password-' + u['username']), 'w').write((body or {}).get('value', ''))
    elif seg[0] == 'users' and len(seg) == 4 and seg[2] == 'groups':
        u = need(R['users'], seg[1], 'user'); g = need(R['groups'], seg[3], 'group')
        if g['name'] not in u.setdefault('groups', []):
            u['groups'].append(g['name'])
    elif path == 'events/config':
        set_values(R['eventsConfig'])
    else:
        fail('mock: unsupported update ' + path)
    save(st)
elif cmd == 'delete':
    if seg[0] == 'realms' and len(seg) == 2:
        need(st['realms'], seg[1], 'realm'); del st['realms'][seg[1]]
    elif seg[0] in ('clients', 'users', 'groups') and len(seg) == 2:
        need(R[seg[0]], seg[1], seg[0][:-1]); del R[seg[0]][seg[1]]
    elif seg[0] == 'roles' and len(seg) == 2:
        need(R['roles'], seg[1], 'role'); del R['roles'][seg[1]]
    elif seg[0] == 'users' and len(seg) == 4 and seg[2] == 'groups':
        u = need(R['users'], seg[1], 'user'); g = need(R['groups'], seg[3], 'group')
        u['groups'] = [x for x in u.get('groups', []) if x != g['name']]
    elif seg[0] == 'sessions' and len(seg) == 2:
        for uid in list(R['sessions']):
            R['sessions'][uid] = [s for s in R['sessions'][uid] if s['id'] != seg[1]]
    elif path == 'events':
        R['events'] = []
    else:
        fail('mock: unsupported delete ' + path)
    save(st)
elif cmd in ('add-roles', 'remove-roles', 'get-roles'):
    if 'uusername' in target:
        found = by(R['users'], 'username', target['uusername'])
        if not found:
            fail('User not found for username: %s' % target['uusername'])
        holder = found[0]
    elif 'gname' in target:
        found = by(R['groups'], 'name', target['gname'])
        if not found:
            fail('Group not found for name: %s' % target['gname'])
        holder = found[0]
    elif 'rname' in target:
        holder = need(R['roles'], target['rname'], 'role'); holder.setdefault('realmRoles', [])
    else:
        holder = None
    if cmd == 'get-roles':
        names = list(R['roles']) if holder is None else holder.get('realmRoles', [])
        emit([R['roles'][n] for n in names if n in R['roles']])
    else:
        for n in rolenames:
            if n not in R['roles'] and 'cclientid' not in target:
                fail('Role not found for name: %s' % n)
            roles = holder.setdefault('realmRoles', [])
            if cmd == 'add-roles' and n not in roles:
                roles.append(n)
            if cmd == 'remove-roles' and n in roles:
                roles.remove(n)
        save(st)
else:
    fail('mock: unsupported command ' + cmd)
sys.exit(0)
