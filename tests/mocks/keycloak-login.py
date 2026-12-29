#!/usr/bin/env python3
"""A tiny stand-in for Keycloak's OpenID Connect endpoints (tests only).

    python3 tests/mocks/keycloak-login.py PORT

It behaves like Keycloak in the places the toolkit's sign-in helper touches
(lib/common/oidc-login.sh and the token helpers):

  GET  /realms/demorealm/protocol/openid-connect/auth     the login page; sets "Secure" cookies
  POST /realms/demorealm/login-actions/authenticate       checks cookie, user name and password
  POST /realms/demorealm/protocol/openid-connect/token    authorization_code (with PKCE S256),
                                                          client_credentials and refresh_token
  POST /realms/demorealm/protocol/openid-connect/logout   ends a session (refresh token becomes invalid)

Users, clients and secrets below are test values, not real credentials.
Tokens are unsigned look-alikes: fine for testing how tokens are handled,
useless for signing in anywhere.
"""
import base64
import hashlib
import http.server
import json
import secrets
import sys
import time
import urllib.parse

REALM = '/realms/demorealm'
ISSUER = 'https://keycloak.demo.local/realms/demorealm'
CLIENTS = {
    'java-web-client': {'secret': 'web-client-test-secret', 'redirect': 'https://app.demo.local/login/oauth2/code/keycloak'},
    'java-admin': {'secret': 'admin-test-secret', 'redirect': 'https://admin.demo.local/login/oauth2/code/keycloak'},
    'java-service-client': {'secret': 'service "client" \\ secret', 'redirect': None},
}
USERS = {
    'admin': {'password': 'admin-test-password', 'roles': ['admin', 'developer', 'user'], 'groups': ['administrators']},
    'developer': {'password': 'developer-test-password', 'roles': ['developer', 'user'], 'groups': ['developers']},
    'user1': {'password': 'p"a ss&w=rd%\\1', 'roles': ['user'], 'groups': ['users']},
    'viewer': {'password': 'viewer-test-password', 'roles': ['viewer'], 'groups': ['viewers']},
}
SESSIONS = {}    # auth session id -> {client, redirect, challenge, session_code}
CODES = {}       # code -> {client, redirect, challenge, user}
REFRESH = {}     # refresh token -> user


def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b'=').decode()


def token(kind, user, client, lifetime):
    now = int(time.time())
    claims = {'iss': ISSUER, 'sub': 'id-' + user, 'typ': kind, 'azp': client, 'iat': now, 'exp': now + lifetime,
              'preferred_username': user, 'scope': 'openid profile email'}
    if user in USERS:
        claims.update({'roles': USERS[user]['roles'], 'realm_access': {'roles': USERS[user]['roles']},
                       'groups': USERS[user]['groups'], 'email': user + '@demo.local', 'name': user.capitalize()})
    else:
        claims.update({'roles': ['service-reader'], 'realm_access': {'roles': ['service-reader']},
                       'resource_access': {'java-api-server': {'roles': ['orders-read']}}})
    claims['aud'] = ['java-api-server', 'account'] if kind == 'Bearer' else client
    head = b64(json.dumps({'alg': 'none', 'typ': 'JWT'}).encode())
    return head + '.' + b64(json.dumps(claims).encode()) + '.' + b64(b'not-a-real-signature')


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send(self, status, body, ctype='application/json', headers=()):
        data = body.encode()
        self.send_response(status)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(data)))
        for k, v in headers:
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(data)

    def form(self):
        length = int(self.headers.get('Content-Length') or 0)
        return {k: v[0] for k, v in urllib.parse.parse_qs(self.rfile.read(length).decode(), keep_blank_values=True).items()}

    def client(self, form):
        auth = self.headers.get('Authorization') or ''
        if auth.startswith('Basic '):
            cid, _, sec = base64.b64decode(auth[6:]).decode().partition(':')
        else:
            cid, sec = form.get('client_id', ''), form.get('client_secret', '')
        if cid in CLIENTS and secrets.compare_digest(CLIENTS[cid]['secret'], sec):
            return cid
        return None

    def login_page(self, sid, message=''):
        s = SESSIONS[sid]
        action = '%s/login-actions/authenticate?session_code=%s&amp;execution=e1&amp;client_id=%s&amp;tab_id=t1' % (ISSUER, s['session_code'], s['client'])
        html = ('<!DOCTYPE html>\n<html><body>\n<form id="kc-locale-form" action="https://keycloak.demo.local/other" method="get"></form>\n%s\n'
                '<form id="kc-form-login" class="pf-form" onsubmit="login.disabled = true; return true;"\n      action="%s" method="post" novalidate="novalidate">\n'
                '<input id="username" name="username"><input id="password" name="password" type="password"></form>\n</body></html>\n') % (message, action)
        cookies = [('Set-Cookie', 'AUTH_SESSION_ID=%s; Version=1; Path=/realms/demorealm/; SameSite=None; Secure; HttpOnly' % sid),
                   ('Set-Cookie', 'KC_RESTART=restart-%s; Version=1; Path=/realms/demorealm/; Secure; HttpOnly' % sid)]
        self.send(200, html, 'text/html;charset=utf-8', cookies)

    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        q = {k: v[0] for k, v in urllib.parse.parse_qs(url.query).items()}
        if url.path == REALM + '/protocol/openid-connect/auth':
            c = CLIENTS.get(q.get('client_id', ''))
            if (not c or c['redirect'] != q.get('redirect_uri') or q.get('response_type') != 'code'
                    or q.get('code_challenge_method') != 'S256' or not q.get('code_challenge')):
                return self.send(400, '<html><body><p>We are sorry... Invalid parameter: redirect_uri</p></body></html>', 'text/html')
            sid = secrets.token_hex(8)
            SESSIONS[sid] = {'client': q['client_id'], 'redirect': q['redirect_uri'], 'challenge': q['code_challenge'],
                             'state': q.get('state', ''), 'session_code': secrets.token_hex(6)}
            return self.login_page(sid)
        self.send(404, '{"error":"not_found"}')

    def do_POST(self):
        url = urllib.parse.urlsplit(self.path)
        q = {k: v[0] for k, v in urllib.parse.parse_qs(url.query).items()}
        form = self.form()
        if url.path == REALM + '/login-actions/authenticate':
            cookie = self.headers.get('Cookie') or ''
            sid = ''
            for part in cookie.split(';'):
                name, _, value = part.strip().partition('=')
                if name == 'AUTH_SESSION_ID':
                    sid = value
            s = SESSIONS.get(sid)
            if not s or q.get('session_code') != s['session_code'] or 'KC_RESTART=' not in cookie:
                return self.send(400, '<html><body><p>Cookie not found. Please make sure cookies are enabled.</p></body></html>', 'text/html')
            user = USERS.get(form.get('username', ''))
            if not user or not secrets.compare_digest(user['password'], form.get('password', '')):
                return self.login_page(sid, '<span id="input-error">Invalid username or password.</span>')
            code = secrets.token_hex(12)
            CODES[code] = dict(s, user=form['username'])
            where = '%s?state=%s&session_state=x&iss=%s&code=%s' % (s['redirect'], s['state'], urllib.parse.quote(ISSUER, safe=''), code)
            return self.send(302, '', 'text/html', [('Location', where)])
        if url.path == REALM + '/protocol/openid-connect/token':
            cid = self.client(form)
            if not cid:
                return self.send(401, '{"error":"unauthorized_client","error_description":"Invalid client or Invalid client credentials"}')
            grant = form.get('grant_type')
            if grant == 'client_credentials':
                return self.send(200, json.dumps({'access_token': token('Bearer', 'service-account-' + cid, cid, 300), 'expires_in': 300,
                                                  'token_type': 'Bearer', 'scope': 'profile email'}))
            if grant == 'authorization_code':
                c = CODES.pop(form.get('code', ''), None)
                digest = b64(hashlib.sha256(form.get('code_verifier', '').encode()).digest())
                if not c or c['client'] != cid or c['redirect'] != form.get('redirect_uri') or digest != c['challenge']:
                    return self.send(400, '{"error":"invalid_grant","error_description":"Code not valid"}')
                refresh = 'refresh-' + secrets.token_hex(12)
                REFRESH[refresh] = c['user']
                return self.send(200, json.dumps({'access_token': token('Bearer', c['user'], cid, 300), 'expires_in': 300,
                                                  'refresh_token': refresh, 'refresh_expires_in': 1800,
                                                  'id_token': token('ID', c['user'], cid, 300), 'token_type': 'Bearer'}))
            if grant == 'refresh_token':
                user = REFRESH.get(form.get('refresh_token', ''))
                if not user:
                    return self.send(400, '{"error":"invalid_grant","error_description":"Token is not active"}')
                return self.send(200, json.dumps({'access_token': token('Bearer', user, cid, 300), 'expires_in': 300, 'token_type': 'Bearer'}))
            return self.send(400, '{"error":"unsupported_grant_type"}')
        if url.path == REALM + '/protocol/openid-connect/logout':
            if not self.client(form):
                return self.send(401, '{"error":"unauthorized_client"}')
            REFRESH.pop(form.get('refresh_token', ''), None)
            return self.send(204, '')
        self.send(404, '{"error":"not_found"}')


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 18080
    http.server.ThreadingHTTPServer(('127.0.0.1', port), Handler).serve_forever()
