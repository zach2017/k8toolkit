#!/usr/bin/env python3
"""build-guides.py - build the two Word guides and the PDF guide.

  docs/Kubernetes-Platform-Toolkit-Guide.docx   the guides of docs/ as one book
  docs/Kubernetes-Platform-Toolkit-Guide.pdf    the same book as PDF
  docs/Kubernetes-Troubleshooting-Guide.docx    method, error catalog, tables

The text comes from the same sources as docs/*.md (tools/docs_content.py, the
script registry, lib/common/error-catalog.tsv, config/versions.yaml), so the
books cannot drift away from the guides.

Steps: (1) this tool writes each book as JSON, (2) tools/guides/render-docx.js
turns the JSON into a .docx (Node.js with the "docx" package), (3) LibreOffice
converts it to PDF. That happens twice: the first pass finds the page of every
heading, the second writes those page numbers into the table of contents.
Diagrams are drawn from docs/diagrams/*.mmd with mermaid-cli (mmdc). Needs
Python with pypdf. Only this tool needs those programs; using the toolkit
does not.

Usage: python3 tools/build-guides.py [--json-only] [--work DIR]
"""
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from tkgen import meta  # noqa: E402
import docs_content as C  # noqa: E402

spec = importlib.util.spec_from_file_location('build_docs', os.path.join(ROOT, 'tools', 'build-docs.py'))
BD = importlib.util.module_from_spec(spec)
spec.loader.exec_module(BD)

PARTS = [('Part 1 - Start here', 1, 9), ('Part 2 - The tools underneath', 10, 13), ('Part 3 - Network and service mesh', 14, 18),
         ('Part 4 - Sign-in and tokens', 19, 22), ('Part 5 - The Java applications', 23, 25), ('Part 6 - Scaling and watching', 26, 29),
         ('Part 7 - Running the platform', 30, 38, (46,)), ('Part 8 - Reference', 39, 45)]
# A part is (title, first guide, last guide[, more guide numbers]). A guide that is
# in no part would silently be missing from the book, so that is checked below.
OPS = {'read': 'reads only', 'local': 'this computer only', 'change': 'changes something', 'destroy': 'deletes (asks first)'}


def plain(text):
    """Markdown links become their text; the rest of the light markup stays for the renderer."""
    text = re.sub(r'\[([^\]]+)\]\([^)]+\)', r'\1', text)
    return re.sub(r'<(https?://[^>]+)>', r'\1', text)


class Book:
    def __init__(self, b):
        self.b = b
        self.blocks = []

    def add(self, **kw):
        self.blocks.append(kw)

    def h1(self, t): self.add(t='h1', text=t)
    def h2(self, t): self.add(t='h2', text=t)
    def h3(self, t): self.add(t='h3', text=t)

    def p(self, value):
        for v in ([value] if isinstance(value, str) else value):
            self.add(t='p', text=plain(v))

    def note(self, t): self.add(t='note', text=plain(t))
    def bullets(self, items): self.add(t='bullets', items=[plain(i) for i in items])
    def steps(self, items): self.add(t='steps', items=[plain(i) for i in items])
    def code(self, lines): self.add(t='code', lines=lines)
    def table(self, head, rows, widths): self.add(t='table', head=head, rows=[[plain(c) for c in r] for r in rows], widths=widths)
    def image(self, key): self.add(t='image', file=key + '.png', title=C.DIAGRAMS[key][0])

    def scripts_table(self, names, with_kind=True):
        rows = []
        for n in names:
            t = self.b.by.get(n)
            if t:
                rows.append(['`%s`' % n, t.purpose] + ([OPS.get(t.op, t.op)] if with_kind else []))
        if with_kind:
            self.table(['Script', 'What it does', 'Kind'], rows, [0.28, 0.52, 0.20])
        else:
            self.table(['Script', 'What it does'], rows, [0.32, 0.68])


def main_guide(b):
    k = Book(b)
    examples, step_files = b.examples, b.step_files
    k.h1('About this guide')
    k.p(['This book is the long form of the Kubernetes Platform Toolkit: a set of %d small scripts for Kubernetes, Istio, KEDA, Keycloak, mutual TLS and Java 25 Spring Boot. One script does one job. Every script exists for Linux and macOS (`.sh`) and for Windows (`.bat` with PowerShell).' % len(b.tasks),
         'The book has %d chapters in eight parts. Every chapter follows the same path: what the thing is, why it matters, how it works, two pictures - a grocery store and a school -, a diagram, the steps, the commands, the usual mistakes, and what to do when it fails.' % len(C.DOCS),
         'The same chapters exist as single files in the folder `docs/`. There each one also explains every command in detail and shows the expected output. This book leaves those two parts out to stay readable; use the files, or `--help` of a script, when you need them.'])
    k.h2('How to read the commands')
    k.p('Commands are written for Linux and macOS. On Windows the same command is a `.bat` file with the same options:')
    k.code(['./scripts/07-pods/get-pods.sh --namespace demo --output json', 'scripts\\07-pods\\get-pods.bat --namespace demo --output json'])
    k.table(['Option', 'What it does'],
            [['`--help`, `-h`, `/?`', 'Explains the script: purpose, options, examples, what it runs, exit codes. Needs no cluster.'],
             ['`--dry-run`', 'Previews a change. The API server checks it and stores nothing.'],
             ['`--yes`', 'Confirms a deletion or another change that cannot be undone.'],
             ['`--profile NAME`', 'Uses the settings in `config/NAME.env`.'],
             ['`--namespace`, `--context`', 'Chooses where the script works. What you type always wins over the profile.'],
             ['`--output FORMAT`', 'table, text, json, yaml, csv, markdown or html.'],
             ['`--debug`', 'Prints every command the script runs, with secrets masked.']], [0.30, 0.70])
    k.h2('What was tested before delivery')
    k.note('The toolkit was built and tested in a sandbox without Docker, without a cluster that has nodes, and without Windows, macOS or Azure. Read TEST-RESULTS.md before you rely on a part of it.')
    k.table(['Area', 'Status'],
            [['Bash and PowerShell scripts', 'All parse. Help is identical in both shells. Behaviour tests with stand-in tools pass in both shells.'],
             ['Scripts against a cluster', 'Many were run against a real Kubernetes API server without nodes, and against stand-ins for pods, Keycloak and Prometheus.'],
             ['Helm charts of the toolkit', 'Lint, render and pass their unit tests.'],
             ['Windows (.bat, Windows PowerShell 5.1), macOS', 'Not run.'],
             ['Live Istio, Keycloak, KEDA, Prometheus, Azure AKS', 'Not run.'],
             ['Java applications', 'Written and checked for syntax; not compiled, tests not run.'],
             ['Browser tests, CI pipelines', 'Written; not run.']], [0.42, 0.58])

    in_a_part = set()
    for part in PARTS:
        in_a_part.update(range(part[1], part[2] + 1))
        in_a_part.update(part[3] if len(part) > 3 else ())
    missing = [d['file'] for d in C.DOCS if int(d['file'][:2]) not in in_a_part]
    if missing:
        raise SystemExit('build-guides: these guides are in no part of the book (see PARTS): ' + ', '.join(missing))
    for part in PARTS:
        title, first, last = part[:3]
        more = part[3] if len(part) > 3 else ()
        k.add(t='part', text=title)
        for d in C.DOCS:
            n = int(d['file'][:2])
            if not (first <= n <= last or n in more):
                continue
            concept = b.common['concepts'].get(d['concept'], {'g': '', 's': ''})
            k.h1(d['title'])
            k.note(d['summary'])
            k.h2('What it is')
            k.p(d['what'])
            k.h2('Why it matters')
            k.p(d['why'])
            k.h2('How it works')
            k.p(d['how'])
            k.h2('Picture it')
            grocery, school = d.get('grocery') or concept['g'], d.get('school') or concept['s']
            if isinstance(grocery, str) and isinstance(school, str):
                k.bullets(['**In a grocery store:** ' + grocery, '**In a school:** ' + school])
            else:
                # A guide with its own, longer pictures: several paragraphs each.
                for label, text in (('**In a grocery store:** ', grocery), ('**In a school:** ', school)):
                    paras = [text] if isinstance(text, str) else list(text)
                    k.p([label + paras[0]] + paras[1:])
            if d.get('extra_commands') != 'x_diagrams':
                for key in (d['diagram'] if isinstance(d['diagram'], (list, tuple)) else [d['diagram']]):
                    k.image(key)
            k.h2('Before you start')
            k.bullets(d['prereq'])
            k.h2('Steps')
            k.steps(d['install'])
            if d.get('config'):
                k.h2('Settings')
                k.table(['Setting', 'Default', 'Meaning'], [['`%s`' % key, '`%s`' % (b.cfg.get(key) or '(empty)'), m] for key, m in d['config']], [0.34, 0.24, 0.42])
            k.h2('Commands')
            k.scripts_table(d['scripts'])
            t = b.by.get(d['scripts'][0])
            if t:
                unix, win = b.cmd(t)
                k.p('For example:')
                k.code([unix, win])
            extra = d.get('extra_commands')
            if extra == 'x_script_reference':
                k.h2('All categories')
                k.table(['Folder', 'Topic', 'Scripts'], [['`scripts/%s`' % c['category'], c['title'], str(len(c['task_objs']))] for c in b.cats], [0.40, 0.46, 0.14])
                k.p('The full list with every script is in `SCRIPT-INDEX.md` and, searchable, in `SCRIPT-INDEX.html`.')
            elif extra == 'x_diagrams':
                k.h2('All diagrams')
                for key in C.DIAGRAMS:
                    k.image(key)
            elif extra == 'x_glossary':
                k.h2('Words used in this toolkit')
                k.table(['Word', 'Meaning'], [['**%s**' % w, m] for w, m in sorted(C.GLOSSARY, key=lambda x: x[0].lower())], [0.26, 0.74])
            elif extra == 'x_compatibility':
                k.h2('Pinned versions')
                rows = {}
                for comp, field, value in BD.versions():
                    rows.setdefault(comp, {})[field] = value
                k.table(['Component', 'Version', 'Chart'], [[c.replace('_', '-'), f.get('version', ''), ('%s %s' % (f.get('chart', ''), f.get('chart_version', ''))).strip() or '-']
                                                            for c, f in rows.items() if c not in ('toolkit', 'images', 'test_tools')], [0.34, 0.26, 0.40])
                k.p('Where every version was checked is written in `VERSION-MATRIX.md`.')
            elif extra == 'x_labs':
                k.h2('The labs')
                k.table(['Lab', 'Goal', 'Check yourself'], [['%s %s' % (ex['id'][:2], ex['title']), ex['learn'], C.LAB_QUESTIONS.get(ex['id'], '')] for ex in examples], [0.24, 0.42, 0.34])
            elif extra == 'x_common_errors':
                k.p('The error catalog itself - every message with its meaning, possible causes and the scripts that confirm them - is printed in the Kubernetes Troubleshooting Guide and in `docs/34-Common-Errors.md`.')
            elif extra in ('x_kubectl_reference', 'x_helm_reference'):
                k.p('The complete list of commands the scripts run, made from the scripts themselves, is in `docs/%s`.' % d['file'])
            k.h2('Check your work')
            k.scripts_table(d['verify'], with_kind=False)
            k.h2('Common mistakes')
            k.table(['Mistake', 'What to do instead'], d['mistakes'], [0.42, 0.58])
            k.h2('Troubleshooting')
            k.table(['What you see', 'Run this', 'What that script does'],
                    [[a, '`%s`' % s if s in b.by else s, b.by[s].purpose if s in b.by else ''] for a, s in d['trouble']], [0.30, 0.28, 0.42])
            k.h2('Security')
            k.bullets(d['security'])
            k.h2('Cleanup')
            if d.get('cleanup_text'):
                k.p(d['cleanup_text'])
            if d.get('cleanup'):
                k.scripts_table(d['cleanup'], with_kind=False)
    return dict(title='Kubernetes Platform Toolkit', subtitle='Guide',
                tagline='Kubernetes, Istio, KEDA, Keycloak, mutual TLS and Java 25 Spring Boot - one script per task, for Linux, macOS and Windows',
                footer='Kubernetes Platform Toolkit - Guide', blocks=k.blocks)


AREAS = [('Cluster and nodes', ['02', '09', '44']), ('Pods, deployments and images', ['13', '23', '34']), ('Network and services', ['14']),
         ('Istio: installation, routing, policies', ['15', '16', '17']), ('Mutual TLS and certificates', ['18', '25', '30']),
         ('Keycloak, tokens and single sign-on', ['19', '20', '21', '22', '24']), ('Autoscaling with KEDA', ['26']),
         ('Monitoring, dashboards and tracing', ['27', '28', '29']), ('Image versions and upgrades', ['46']), ('Backup, restore and recovery', ['31', '43']),
         ('Air gap, Kind and Azure AKS', ['35', '07', '08', '42']), ('The toolkit itself', ['01', '03', '04', '05', '06', '37', '38'])]


def troubleshooting_guide(b):
    k = Book(b)
    by_no = {d['file'][:2]: d for d in C.DOCS}
    k.h1('How to troubleshoot')
    k.p(['Troubleshooting is finding out why reality differs from what you asked for. Under pressure people change things at random - and then nobody knows what fixed it, or what made it worse. This guide gives you a fixed path instead: look, understand, then change one thing.',
         '**In a grocery store:** a freezer is warm. You do not replace the store. You check the plug, the door and the thermostat - in that order - and write down what you saw.',
         '**In a school:** a pupil is missing from class. You check the register, the sick list and the corridor before you call home.'])
    k.h2('The path')
    k.image('troubleshooting-flow')
    k.steps(['Start broad: `get-cluster-health`, then `diagnose-namespace`.', 'Follow the request from outside to inside: gateway, Service, pod.', 'Take the `diagnose-` script for the thing that fails. It only reads.',
             'Separate what was confirmed from what is only a possible cause. Confirm a possible cause with the script named next to it.', 'Change one thing. Test. Then the next.', 'Write down what you saw and what you changed.'])
    k.h2('Rules')
    k.bullets(['Diagnose scripts never change anything. They do not restart, delete or "fix".', 'Do not restart things until it works: the logs of the crashed container and the events are the evidence.',
               'The first error is usually the cause. Later errors are consequences.', 'A number that is missing is not a number that is zero. "No data" from Prometheus is not proof of health.',
               'Never paste a token, a password or a kubeconfig into a chat or a ticket.'])
    k.h1('Reading what a script tells you')
    k.h2('PASS, WARN, FAIL')
    k.table(['Line starts with', 'Meaning'], [['`[PASS]`', 'The check was made and the result is good.'], ['`[WARN]`', 'It works, but something deserves a decision. With `--fail-on-warning` the script ends with exit code 20.'],
                                              ['`[FAIL]`', 'The check was made and the result is bad. "Observed evidence" shows what was seen, "What this means" explains it, "Suggested verification" names the next scripts.'],
                                              ['`[SKIP]`', 'The check could not be made (not installed, not allowed). That is different from PASS.']], [0.26, 0.74])
    k.h2('Exit codes')
    k.table(['Code', 'Meaning', 'Usual next step'],
            [['0', 'Success', '-'], ['2', 'Wrong arguments, or a change was not confirmed', 'Read `--help`; add `--yes` only if you mean it'], ['3', 'A required tool is missing', '`check-prerequisites`'],
             ['4', 'The cluster did not answer', '`check-cluster-connectivity`'], ['5', 'Permission denied', '`check-user-permission`'], ['6', 'Not found', 'Check name, namespace and context'],
             ['7', 'Timeout', 'A larger `--timeout`; `get-cluster-events`'], ['8', 'Validation failed', 'Read the message; fix the input'], ['9', 'Deployment failed', '`diagnose-deployment`'],
             ['10', 'Sign-in problem', 'Refresh credentials; `diagnose-oidc`'], ['11', 'Network problem', '`diagnose-network`'], ['12', 'TLS or certificate problem', '`diagnose-certificate`'],
             ['13', 'Helm problem', '`diagnose-helm`'], ['14', 'Configuration or context problem', '`validate-config`, `list-contexts`'], ['15', 'A health check failed', 'Read the FAIL lines'],
             ['16', 'Not supported here, or protected', 'Read the message'], ['17', 'Conflict', 'Read the object again before retrying'], ['18', 'Cancelled by you', '-'],
             ['19', 'Partly done; for tests: some could not run', 'Read which part is missing'], ['20', 'Finished with warnings', 'Read the WARN lines']], [0.10, 0.42, 0.48])
    k.h1('First aid: what you see, what to run')
    k.p('The tables below collect the most common situations by area. Almost every script named here only reads. The few that change something say so in bold in the last column: read their help (`--help`) first, and where the script offers `--dry-run`, use it.')
    for area, nos in AREAS:
        rows, seen = [], set()
        for no in nos:
            for a, s in by_no[no]['trouble']:
                if s in b.by and (a, s) not in seen:
                    seen.add((a, s))
                    changes = ' **This script changes something.**' if b.by[s].op in ('change', 'destroy') else ''
                    rows.append([a, '`%s`' % s, b.by[s].purpose + changes])
        k.h2(area)
        k.table(['What you see', 'Run this', 'What that script does'], rows, [0.30, 0.28, 0.42])
    k.h1('HTTP status codes')
    k.p('A status code tells you which part refused or failed. Each of these scripts follows the request for that one code and names the part.')
    k.table(['Code', 'It usually means', 'Run this'],
            [['401', 'No token, or a token that is not valid for this API (signature, issuer, audience, expiry).', '`diagnose-401`'],
             ['403', 'A valid token or identity without the right to do this: a missing role, or an authorization policy.', '`diagnose-403`'],
             ['404', 'No route for this host and path, or the application has no such path.', '`diagnose-404`'],
             ['502', 'The gateway reached something that answered badly: wrong port or protocol, or the pod crashed mid-request.', '`diagnose-502`'],
             ['503', 'No healthy pod behind the Service, or the connection to it failed (often mutual TLS settings).', '`diagnose-503`'],
             ['504', 'The target did not answer in time.', '`diagnose-504`']], [0.10, 0.62, 0.28])
    k.h1('The error catalog')
    k.p('Messages you will meet, in plain words. "Possible causes" are possibilities, not findings: confirm them with the scripts in the last row. "You see" shows the text the scripts search for; `.*` stands for "any text". The same catalog is used by `summarize-errors` and by the diagnose scripts.')
    for line in open(os.path.join(ROOT, 'lib', 'common', 'error-catalog.tsv'), encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        f = line.rstrip('\n').split('\t')
        if len(f) < 8:
            continue
        k.h2(f[2])
        k.p(f[3])
        k.table(['', ''], [['You see', ' or '.join('`%s`' % x for x in f[1].split('|'))], ['Possible causes', '; '.join(x for x in f[4].split(';') if x)],
                           ['How to confirm', '; '.join(x for x in f[5].split(';') if x)], ['What to do', '; '.join(x for x in f[6].split(';') if x)],
                           ['Scripts', ', '.join('`%s`' % s for s in f[7].split() if s)]], [0.22, 0.78])
    k.h1('Mistakes that cause most problems')
    for area, nos in AREAS:
        rows = []
        for no in nos:
            rows += [list(m) for m in by_no[no]['mistakes']]
        k.h2(area)
        k.table(['Mistake', 'What to do instead'], rows, [0.42, 0.58])
    k.h1('All diagnose scripts')
    k.p('Every one of these reads only. Start any of them with `--help` to see what it checks.')
    diag = [t for t in b.tasks if t.category == '43-troubleshooting']
    k.table(['Script', 'What it does'], [['`%s`' % t.name, t.purpose] for t in diag], [0.32, 0.68])
    k.h1('Prometheus says nothing')
    k.note('Never treat missing metrics as proof that the platform is healthy.')
    k.table(['What you see', 'What it usually means', 'Run this'],
            [['A target is DOWN', 'The pod is gone, the port or path is wrong, a network policy or STRICT mutual TLS blocks the scrape', '`check-prometheus-scraping`'],
             ['A monitor exists, but there is no target', 'Its labels do not match what Prometheus selects, or its selector matches no Service', '`check-service-monitors`'],
             ['A query returns nothing', 'The part is not scraped, the metric has another name, or there was no traffic', '`check-prometheus-targets`'],
             ['Istio metrics are missing', 'Pods have no sidecar, or the proxies are not scraped', '`check-istio-metrics`'],
             ['Java metrics are missing', 'The management port is not scraped, or the application has had no requests', '`check-java-metrics`'],
             ['KEDA metrics are missing', 'Monitoring is switched off in the KEDA values', '`check-keda-metrics`']], [0.28, 0.44, 0.28])
    k.p('Every ready-made query, with what "no data" means for it, is in `docs/prometheus/Prometheus-Queries-and-Troubleshooting.md`.')
    k.h1('Asking for help')
    k.p('Collect the facts first. This writes a folder with states, events and masked logs - no secret values:')
    k.code(['./scripts/43-troubleshooting/collect-support-bundle.sh --namespace demo', 'scripts\\43-troubleshooting\\collect-support-bundle.bat --namespace demo'])
    k.p('Then tell your colleague:')
    k.steps(['The exact command, without secrets.', 'The output and the exit code.', 'Your operating system and shell, and the output of `get-tool-versions`.', 'The kind of cluster and its version (`get-cluster-version`).', 'What you expected to happen.'])
    k.p('A support bundle is still internal information: it names workloads, hosts and images. Share it inside your organisation only.')
    return dict(title='Kubernetes Troubleshooting', subtitle='Guide',
                tagline='From "it does not work" to a cause - a method, the error catalog, and the script for every situation',
                footer='Kubernetes Platform Toolkit - Troubleshooting Guide', blocks=k.blocks)


def to_pdf(docx, outdir):
    """Convert with LibreOffice, in a profile folder of its own."""
    profile = os.path.join(outdir, 'lo-profile')
    env = dict(os.environ, SAL_USE_VCLPLUGIN='svp')
    # Headings become PDF bookmarks, and the PDF is tagged for screen readers.
    options = 'pdf:writer_pdf_Export:{"ExportBookmarks":{"type":"boolean","value":"true"},"UseTaggedPDF":{"type":"boolean","value":"true"}}'
    subprocess.run(['soffice', '-env:UserInstallation=file://' + profile, '--headless', '--convert-to', options, '--outdir', outdir, docx],
                   check=True, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=900)


def heading_pages(pdf):
    from pypdf import PdfReader
    pages = {}
    for number, page in enumerate(PdfReader(pdf).pages, 1):
        for marker in re.findall(r'\[\[(toc_\d+)\]\]', page.extract_text() or ''):
            pages.setdefault(marker, number)
    return pages


def page_count(pdf):
    from pypdf import PdfReader
    return len(PdfReader(pdf).pages)


def strip_folder_entries(docx):
    """Some services refuse a .docx whose ZIP lists folders as entries."""
    import zipfile
    tmp = docx + '.tmp'
    with zipfile.ZipFile(docx) as src, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as dst:
        for item in src.infolist():
            if not item.filename.endswith('/'):
                dst.writestr(item, src.read(item.filename))
    os.replace(tmp, docx)


def main():
    work = os.path.join(ROOT, 'output', 'guides')
    if '--work' in sys.argv:
        work = sys.argv[sys.argv.index('--work') + 1]
    os.makedirs(os.path.join(work, 'png'), exist_ok=True)
    b = BD.Builder()
    version = dict(((c, f), v) for c, f, v in BD.versions())
    books = {'Kubernetes-Platform-Toolkit-Guide': main_guide(b), 'Kubernetes-Troubleshooting-Guide': troubleshooting_guide(b)}
    for name, book in books.items():
        book['version'] = version.get(('toolkit', 'version'), '')
        book['date'] = version.get(('toolkit', 'verified'), '')
        with open(os.path.join(work, name + '.json'), 'w', encoding='utf-8') as fh:
            json.dump(book, fh, indent=1)
        print('%s: %d blocks' % (name, len(book['blocks'])))
    if '--json-only' in sys.argv:
        return 0
    mmdc = shutil.which('mmdc')
    if not mmdc:
        print('mmdc (mermaid-cli) is not installed: cannot draw the diagrams.')
        return 3
    for key in C.DIAGRAMS:
        png = os.path.join(work, 'png', key + '.png')
        src = os.path.join(ROOT, 'docs', 'diagrams', key + '.mmd')
        if not os.path.exists(png) or os.path.getmtime(png) < os.path.getmtime(src):
            subprocess.run([mmdc, '-i', src, '-o', png, '-b', 'white', '-s', '2'], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    render = os.path.join(ROOT, 'tools', 'guides', 'render-docx.js')
    for name in books:
        js = os.path.join(work, name + '.json')
        # Pass 1: a copy with invisible markers in the headings, as PDF, to learn the page of every heading.
        raw = os.path.join(work, name + '.pass1.docx')
        subprocess.run(['node', render, js, os.path.join(work, 'png'), raw, '--markers'], check=True)
        to_pdf(raw, work)
        pages = heading_pages(os.path.join(work, name + '.pass1.pdf'))
        with open(os.path.join(work, name + '.pages.json'), 'w', encoding='utf-8') as fh:
            json.dump(pages, fh)
        # Pass 2: the real document, with those page numbers in the table of contents.
        out = os.path.join(ROOT, 'docs', name + '.docx')
        subprocess.run(['node', render, js, os.path.join(work, 'png'), out, '--pages', os.path.join(work, name + '.pages.json')], check=True)
        strip_folder_entries(out)
        to_pdf(out, work)
        first, second = page_count(os.path.join(work, name + '.pass1.pdf')), page_count(os.path.join(work, name + '.pdf'))
        if first != second:
            print('WARNING: %s has %d pages in pass 1 and %d in pass 2: the page numbers in the table of contents may be off.' % (name, first, second))
        if name == 'Kubernetes-Platform-Toolkit-Guide':
            shutil.copyfile(os.path.join(work, name + '.pdf'), os.path.join(ROOT, 'docs', name + '.pdf'))
        print('wrote docs/%s.docx (%d pages, %d headings in the table of contents)' % (name, second, len(pages)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
