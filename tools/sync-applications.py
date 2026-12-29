#!/usr/bin/env python3
"""Copy the shared application files into every demonstration application.

    python3 tools/sync-applications.py            copy
    python3 tools/sync-applications.py --check    compare only; exit 1 on a difference

The list of applications, their ports and which of them have web pages is in
APPS below. See applications/_shared/README.md.
"""
import os
import stat
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHARED = os.path.join(ROOT, 'applications', '_shared')

# name: (description, exposed ports, has web pages)
APPS = {
    'java-home': ('Public landing page of the demonstration', '8080 8081', True),
    'java-web-client': ('Web application with Keycloak sign-in (OpenID Connect)', '8080 8081', True),
    'java-api-server': ('Grocery store REST API protected by OAuth 2.0 access tokens', '8080 8081', False),
    'java-service-client': ('Machine client that calls the API with client credentials', '8080 8081', False),
    'java-admin': ('Administrator-only web application', '8080 8081', True),
    'java-mtls-server': ('HTTPS server that requires a client certificate', '8443 8081', False),
    'java-mtls-client': ('HTTPS client that presents a client certificate', '8080 8081', False),
}


def read(path):
    with open(path, 'rb') as handle:
        return handle.read()


def planned(app):
    """Yield (target path relative to the application, bytes, executable)."""
    description, ports, pages = APPS[app]

    def render(name):
        text = read(os.path.join(SHARED, name)).decode('utf-8')
        return text.replace('@APP@', app).replace('@DESCRIPTION@', description).replace('@PORTS@', ports).encode('utf-8')

    wrapper = os.path.join(SHARED, 'maven-wrapper')
    yield 'mvnw', read(os.path.join(wrapper, 'mvnw')), True
    yield 'mvnw.cmd', read(os.path.join(wrapper, 'mvnw.cmd')), False
    yield '.mvn/wrapper/maven-wrapper.properties', read(os.path.join(wrapper, '.mvn', 'wrapper', 'maven-wrapper.properties')), False
    yield 'Dockerfile', render('Dockerfile.template'), False
    yield 'Dockerfile.prebuilt', render('Dockerfile.prebuilt.template'), False
    yield 'Dockerfile.prebuilt.dockerignore', render('dockerignore.prebuilt.template'), False
    yield '.dockerignore', read(os.path.join(SHARED, 'dockerignore')), False
    yield '.gitignore', read(os.path.join(SHARED, 'gitignore')), False
    if pages:
        static = os.path.join(SHARED, 'static')
        for folder, _dirs, files in os.walk(static):
            for name in sorted(files):
                full = os.path.join(folder, name)
                rel = os.path.relpath(full, static).replace(os.sep, '/')
                yield 'src/main/resources/static/' + rel, read(full), False


def main():
    check = '--check' in sys.argv[1:]
    different = 0
    for app in sorted(APPS):
        base = os.path.join(ROOT, 'applications', app)
        if not os.path.isdir(base):
            print('missing application folder: applications/%s' % app)
            different += 1
            continue
        for rel, data, executable in planned(app):
            target = os.path.join(base, *rel.split('/'))
            same = os.path.isfile(target) and read(target) == data
            if check:
                if not same:
                    print('differs: applications/%s/%s' % (app, rel))
                    different += 1
                continue
            if not same:
                os.makedirs(os.path.dirname(target), exist_ok=True)
                with open(target, 'wb') as handle:
                    handle.write(data)
            mode = 0o755 if executable else 0o644
            if stat.S_IMODE(os.stat(target).st_mode) != mode:
                os.chmod(target, mode)
    if check:
        print('shared application files: %s' % ('in sync' if not different else '%d difference(s); run tools/sync-applications.py' % different))
    else:
        print('shared application files copied into %d applications' % len(APPS))
    return 1 if different else 0


if __name__ == '__main__':
    sys.exit(main())
