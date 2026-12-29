#!/usr/bin/env python3
"""build-images-doc.py - write IMAGES.md, a readable copy of the global image list.

The rows are not worked out here: the tool asks the toolkit's own script
(list-images --output json), so the page can never say something else than
the script. The extra columns of a service (namespace, strategy, steps) are
read from the image list itself.

Run it after a version changed (upgrade-image and set-image-version change
config/images.yaml). With --check it only says whether IMAGES.md is up to date.

Usage: python3 tools/build-images-doc.py [--check]
Needs: PyYAML, and bash or PowerShell to run the script.
"""
import json
import os
import shutil
import subprocess
import sys

import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPT = os.path.join(ROOT, 'scripts', '49-image-upgrades', 'list-images')
# Settings that would change the answer on this computer only.
LOCAL_SETTINGS = ('TK_PROFILE', 'IMAGE_LIST_FILE', 'REGISTRY_HOST', 'AZURE_CONTAINER_REGISTRY', 'OUTPUT_FORMAT')


def rows():
    env = {k: v for k, v in os.environ.items() if k not in LOCAL_SETTINGS}
    env['NO_COLOR'] = '1'
    if os.name != 'nt' and shutil.which('bash'):
        cmd = ['bash', SCRIPT + '.sh', '--output', 'json']
    else:
        exe = shutil.which('pwsh') or shutil.which('powershell')
        if not exe:
            sys.exit('build-images-doc: neither bash nor PowerShell was found to run list-images.')
        cmd = [exe, '-NoLogo', '-NoProfile', '-File', SCRIPT + '.ps1', '--output', 'json']
    done = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, universal_newlines=True)
    if done.returncode != 0:
        sys.exit('build-images-doc: list-images ended with exit code %d:\n%s' % (done.returncode, done.stderr))
    return json.loads(done.stdout)['items']


def cell(text):
    text = str(text if text not in (None, '') else '-')
    return text.replace('|', '\\|')


def table(head, body):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    out += ['| ' + ' | '.join(cell(c) for c in r) + ' |' for r in body]
    return out + ['']


def script_link(name):
    return '`%s`' % name if name and name != '-' else '-'


def build():
    items = rows()
    with open(os.path.join(ROOT, 'config', 'images.yaml'), encoding='utf-8') as fh:
        entries = yaml.safe_load(fh) or {}
    o = ['# Image list', '',
         'Which image version every service runs, and which versions the platform is pinned to.', '',
         '> This page is a copy for reading. The list itself is [`config/images.yaml`](config/images.yaml) (your services) and',
         '> [`config/versions.yaml`](config/versions.yaml) (the platform). After a version changed, write the page again with',
         '> `python3 tools/build-images-doc.py`.', '',
         'The scripts give the live answers:', '',
         '| Question | Script |', '|---|---|',
         '| What does the list say? | `scripts/49-image-upgrades/list-images` |',
         '| What do the pods really run? | `scripts/49-image-upgrades/get-running-images` |',
         '| Do list and cluster agree? | `scripts/49-image-upgrades/compare-images` |',
         '| Bring a service to a new version, without downtime | `scripts/49-image-upgrades/upgrade-image --name SERVICE --tag VERSION` |',
         '| Go back | `scripts/49-image-upgrades/rollback-image-upgrade --name SERVICE` |', '',
         'How the upgrade works is explained in [docs/46-Image-List-and-Upgrades.md](docs/46-Image-List-and-Upgrades.md).', '']

    apps = [i for i in items if i['kind'] == 'application']
    o += ['## Your services', '',
          'From `config/images.yaml`. "Version in use" is what `upgrade-image` rolled out last; "version before" is where `rollback-image-upgrade` goes back to.', '']
    body = []
    for i in apps:
        e = entries.get(i['service']) or {}
        strategy = e.get('strategy') or 'route'
        steps = (e.get('steps') or '10,50,100') if strategy == 'route' else '-'
        how = {'route': 'two lanes, requests moved by Istio', 'rolling': 'pods replaced one by one'}.get(strategy, strategy)
        body.append(['`%s`' % i['service'], '`%s`' % i['image'], i['version'], i['previous'], e.get('namespace') or 'DEMO_NAMESPACE', how, steps])
    o += table(['Service', 'Image', 'Version in use', 'Version before', 'Namespace', 'How it is upgraded', 'Steps (% of requests)'], body)
    o += ['A namespace in capital letters is the name of a profile setting: `DEMO_NAMESPACE` is `demo` unless your profile says otherwise.',
          'An image without a registry gets the registry of your profile in front (`REGISTRY_HOST`).', '']

    o += ['## Platform images', '', 'Pinned in `config/versions.yaml`. Each has its own install or upgrade script.', '']
    o += table(['Component', 'Image', 'Version', 'Upgrade with'],
               [['`%s`' % i['service'], '`%s`' % i['image'], i['version'], script_link(i['upgradeWith'])] for i in items if i['kind'] == 'platform'])

    o += ['## Helper and base images', '',
          'Helper images run the test pods of the toolkit. Base images are what the Java applications are built on (the Dockerfiles name them).', '']
    o += table(['Name', 'Kind', 'Image', 'Version'],
               [['`%s`' % i['service'], i['kind'], '`%s`' % i['image'], i['version']] for i in items if i['kind'] in ('helper', 'base')])

    o += ['## Components installed by a chart', '',
          'For these the toolkit pins the **chart** version; the chart chooses the images. `get-running-images` shows the images that result in your cluster.', '']
    o += table(['Component', 'Chart', 'Chart version', 'Upgrade with'],
               [['`%s`' % i['service'], '`%s`' % i['image'].replace('chart ', '', 1), i['version'], script_link(i['upgradeWith'])] for i in items if i['kind'] == 'chart'])

    o += ['## Rules', '',
          '- A version is a fixed tag such as `1.0.1`. The tag `latest` is refused everywhere: nobody can say which build it is.',
          '- One place per version: a service in `config/images.yaml`, a platform component in `config/versions.yaml`.',
          '- Keep both files in version control. Then every version change has an author, a date and a way back.',
          '- The list holds names and versions only - never a password.', '']
    return '\n'.join(o)


def main():
    text = build()
    path = os.path.join(ROOT, 'IMAGES.md')
    old = open(path, encoding='utf-8').read() if os.path.exists(path) else None
    if '--check' in sys.argv[1:]:
        if old != text:
            sys.exit('IMAGES.md is out of date. Run: python3 tools/build-images-doc.py')
        print('OK: IMAGES.md matches the image list.')
        return
    if old != text:
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
    print('Wrote IMAGES.md (%s).' % ('changed' if old != text else 'unchanged'))


if __name__ == '__main__':
    main()
