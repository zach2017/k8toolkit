#!/usr/bin/env python3
"""check-references.py - make sure every script that is mentioned exists.

Scripts point at each other: "Related scripts" lists, the suggestions printed
under a failed check, notes, chart README files and the documentation. A name
that does not exist sends the reader nowhere, so this tool lists them.

Checked places
  1. registry/*.yaml : rel: lists and the suggestion words of check, wcheck
     and warned lines (structured - every word must be a script).
  2. registry/*.yaml, helm/**/NOTES.txt, helm/**/README.md, docs/*.md,
     examples/**/README.md, learn/*.md (the tutorial), *.md in the project
     root: words that look like a script name (verb-noun with a known verb)
     and are not one.

  3. Every text file of the project: paths of the form
     scripts/CATEGORY/NAME[.sh|.bat|.ps1] (structured - the script must exist
     in exactly that category folder).

  4. Every text file of the project outside registry/: options written after
     such a path, as in "scripts/07-pods/get-pods.sh --namespace demo"
     (structured - the script must accept every option).

Words from place 2 that were reviewed and are not scripts (option names, step
names, policy names, tool subcommands) are listed in
tools/reference-allowlist.txt, one per line.

Usage: python3 tools/check-references.py [--strict]
Exit code 0 = nothing missing, 1 = missing names (always for places 1, 3 and
4; for place 2 only with --strict).
"""
import os
import re
import shlex
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import yaml  # noqa: E402

VERBS = ('get', 'check', 'create', 'delete', 'install', 'uninstall', 'upgrade', 'describe', 'diagnose', 'test',
         'verify', 'generate', 'configure', 'deploy', 'restart', 'scale', 'watch', 'list', 'export', 'import',
         'backup', 'restore', 'rotate', 'enable', 'disable', 'set', 'add', 'remove', 'cleanup', 'run', 'start',
         'stop', 'port-forward', 'sync', 'assign', 'reset', 'logout', 'validate', 'allow', 'deny', 'load', 'build',
         'push', 'pull', 'renew', 'query', 'consume', 'pause', 'resume', 'update', 'decode', 'select', 'switch',
         'initialize', 'follow', 'exec', 'copy', 'wait', 'collect', 'compare', 'analyze', 'detect', 'rollback',
         'compile', 'package', 'clean', 'save', 'mirror', 'prepare', 'open', 'show', 'azure', 'drain', 'cordon',
         'uncordon', 'label', 'annotate', 'patch', 'apply', 'render', 'lint', 'search', 'download', 'tag', 'inspect',
         'prune', 'attach', 'debug', 'trace', 'explain', 'summarize', 'print', 'find', 'lookup')
# Words that look like script names but are something else (tool subcommands,
# flags without their dashes, API names, Helm values).
NOT_SCRIPTS = set('''
get-credentials set-context get-contexts use-context create-namespace set-cluster set-credentials get-clusters
rollback-on-failure create-token get-login-password get-access-token-url check-health get-roles add-roles
remove-roles set-password get-token list-keys get-upgrades get-versions list-locations set-image set-env
set-resources install-cli update-kubeconfig get-values get-manifest get-notes get-hooks get-all pull-secret
pull-secrets pull-policy push-gateway load-balancer load-test load-tests test-pod test-pods test-connection
build-time build-info run-as run-time start-up start-time stop-time update-strategy rotate-certs
export-values import-values scale-down scale-up scale-to-zero scale-target scale-in scale-out
watch-namespace get-started check-in check-out add-on add-ons set-up delete-after create-or-update
restart-policy enable-service-links disable-keda enable-keda enable-asm enable-azure-service-mesh
disable-azure-service-mesh enable-oidc-issuer enable-workload-identity enable-addons disable-addons
enable-managed-identity generate-ssh-keys attach-acr detach-acr update-credentials reset-credentials
remove-on-uninstall run-to-completion test-suite test-suites test-results test-namespace test-image
copy-paste get-or-create create-on-first-use apply-set server-side create-only check-interval
list-type list-map-keys set-based wait-for wait-for-jobs enable-prometheus-merge trace-id trace-context
query-frontend query-string debug-level export-clean decode-only print-join-command start-period
prepare-commit-msg tag-based label-selector annotate-only patch-file patch-type render-subchart-notes
lint-only search-path download-url inspect-only prune-allowlist debug-container show-labels show-kind
show-managed-fields find-by lookup-cache open-id open-source build-arg build-args build-context
'''.split())


def script_names():
    names = set()
    with open(os.path.join(ROOT, 'lib', 'common', 'script-map.tsv'), encoding='utf-8') as fh:
        for line in fh:
            if line.strip():
                names.add(line.split('\t')[0])
    return names


def script_folders():
    folders = {}
    with open(os.path.join(ROOT, 'lib', 'common', 'script-map.tsv'), encoding='utf-8') as fh:
        for line in fh:
            parts = line.rstrip('\n').split('\t')
            if len(parts) >= 2:
                folders[parts[0]] = parts[1]
    return folders


def reviewed_words():
    path = os.path.join(ROOT, 'tools', 'reference-allowlist.txt')
    words = set()
    if os.path.isfile(path):
        with open(path, encoding='utf-8') as fh:
            for line in fh:
                line = line.split('#', 1)[0].strip()
                if line:
                    words.add(line)
    return words


PATH_REF = re.compile(r'scripts[/\\]([0-9]{2}-[a-z0-9-]+)[/\\]([a-z0-9][a-z0-9-]*[a-z0-9])(?:\.sh|\.bat|\.ps1)?(?![A-Za-z0-9-])')
SKIP_DIRS = ('scripts', os.path.join('docs', 'html'), 'output', 'reports', 'backups')
SKIP_SUFFIXES = ('.png', '.jpg', '.docx', '.pdf', '.jar', '.zip', '.tgz', '.tsv', '.json', '.csv', '.html', '.pyc')


GLOBAL_OPTIONS = {'help', 'version', 'examples', 'explain', 'profile', 'verbose', 'debug', 'no-color', 'non-interactive'}
OPTION = re.compile(r'(?<![A-Za-z0-9-])--([a-z][a-z0-9-]*)')
COMMAND_END = re.compile(r'`|\s\|\s|&&|\s#\s|;|\)[,.:]?(?:\s|$)|</code>')


def accepted_options():
    """{script name: set of option names}, read from the script catalog."""
    import json
    with open(os.path.join(ROOT, 'SCRIPT-INDEX.json'), encoding='utf-8') as fh:
        doc = json.load(fh)
    return dict((s['name'], set(a['name'] for a in s['arguments']) | GLOBAL_OPTIONS) for s in doc['scripts'])


def path_refs():
    """Problems with scripts/CATEGORY/NAME paths written anywhere in the project,
    and with the options that follow such a path on the same line."""
    folders = script_folders()
    accepted = accepted_options()
    categories = set(os.listdir(os.path.join(ROOT, 'scripts')))
    problems = {}
    count = 0
    for dp, dn, fns in os.walk(ROOT):
        rel = os.path.relpath(dp, ROOT)
        dn[:] = [d for d in dn if d not in ('node_modules', '__pycache__', '.git')
                 and os.path.normpath(os.path.join(rel, d)) not in SKIP_DIRS]
        for f in fns:
            if f.endswith(SKIP_SUFFIXES):
                continue
            path = os.path.join(dp, f)
            try:
                with open(path, encoding='utf-8') as fh:
                    lines = fh.read().splitlines()
            except (OSError, UnicodeDecodeError):
                continue
            for n, line in enumerate(lines, 1):
                for m in PATH_REF.finditer(line):
                    cat, name = m.group(1), m.group(2)
                    if name.lower() == 'readme' or '<<' in line:
                        continue
                    count += 1
                    if name in accepted and not rel.startswith('registry'):
                        rest = COMMAND_END.split(line[m.end():])[0]
                        for option in OPTION.findall(rest):
                            if option not in accepted[name]:
                                problems.setdefault('scripts/%s/%s --%s (the script has no such option)' % (cat, name, option), []).append(
                                    '%s:%d' % (os.path.relpath(path, ROOT), n))
                    if cat not in categories:
                        why = 'there is no folder scripts/%s' % cat
                    elif name not in folders:
                        why = 'there is no script with this name'
                    elif folders[name] != 'scripts/' + cat:
                        why = 'the script is in %s' % folders[name]
                    else:
                        continue
                    problems.setdefault('scripts/%s/%s (%s)' % (cat, name, why), []).append(
                        '%s:%d' % (os.path.relpath(path, ROOT), n))
    return count, problems


def walk_tasks(doc):
    """Yield (task-name, task-dict) for plain tasks and family tasks (names with <<x>> are expanded lazily)."""
    for name, task in (doc.get('tasks') or {}).items():
        yield name, task, {}
    for fam in doc.get('families') or []:
        for row in fam.get('rows') or []:
            for name, task in (fam.get('tasks') or {}).items():
                yield name, task, row


def subst(text, row):
    def rep(m):
        v = row.get(m.group(1))
        return str(v) if v is not None and not isinstance(v, (list, dict)) else m.group(0)
    return re.sub(r'<<([a-z0-9_-]+)>>', rep, text)


def structured_refs(doc):
    out = []
    for name, task, row in walk_tasks(doc):
        tname = subst(name, row)
        for r in task.get('rel') or []:
            out.append((tname, 'rel', subst(str(r), row)))
        body = task.get('b') or ''
        if isinstance(body, str):
            for line in subst(body, row).splitlines():
                s = line.strip()
                m = re.match(r'(check|wcheck|warned)\s', s)
                if not m:
                    continue
                try:
                    words = shlex.split(s)
                except ValueError:
                    continue
                idx = 6 if words[0] in ('check', 'wcheck') else 4
                if len(words) > idx:
                    for h in words[idx].split():
                        out.append((tname, 'hint', h))
    return out


WORD = re.compile(r'(?<![A-Za-z0-9_./=<>{}$%-])((?:' + '|'.join(sorted(VERBS, key=len, reverse=True)) + r')(?:-[a-z0-9]+)+)(?![A-Za-z0-9_/=-])')


def free_text_refs(path, names):
    out = []
    try:
        with open(path, encoding='utf-8') as fh:
            text = fh.read()
    except (OSError, UnicodeDecodeError):
        return out
    for n, line in enumerate(text.splitlines(), 1):
        for m in WORD.finditer(line):
            w = m.group(1)
            if w in names or w in NOT_SCRIPTS or w in REVIEWED:
                continue
            before = line[max(0, m.start() - 2):m.start()]
            if before.endswith('--') or before.endswith('-'):
                continue  # a command-line flag such as --create-namespace
            if '<<' in line[m.start():m.end() + 2]:
                continue
            out.append((path, n, w))
    return out


REVIEWED = set()


def main():
    strict = '--strict' in sys.argv
    names = script_names()
    REVIEWED.update(reviewed_words())
    missing = {}
    reg = os.path.join(ROOT, 'registry')
    for fn in sorted(os.listdir(reg)):
        if not fn.endswith('.yaml'):
            continue
        with open(os.path.join(reg, fn), encoding='utf-8') as fh:
            doc = yaml.safe_load(fh)
        for task, kind, ref in structured_refs(doc):
            if ref not in names:
                missing.setdefault(ref, []).append('%s:%s(%s)' % (fn, task, kind))
    loose = {}
    files = [os.path.join(reg, f) for f in sorted(os.listdir(reg)) if f.endswith('.yaml')]
    for base in ('helm', 'docs', 'examples', 'config', 'manifests', 'ci', 'tests', 'learn'):
        for dp, _dn, fns in os.walk(os.path.join(ROOT, base)):
            for f in fns:
                if f in ('NOTES.txt',) or f.endswith('.md') or (base == 'helm' and f.endswith(('.yaml', '.tpl'))):
                    files.append(os.path.join(dp, f))
    files += [os.path.join(ROOT, f) for f in sorted(os.listdir(ROOT)) if f.endswith('.md') and not f.startswith('SCRIPT-INDEX')]
    for path in files:
        for p, n, w in free_text_refs(path, names):
            if w in missing:
                continue
            loose.setdefault(w, []).append('%s:%d' % (os.path.relpath(p, ROOT), n))
    if missing:
        print('MISSING (named in rel: lists or check suggestions, but no such script): %d' % len(missing))
        for ref in sorted(missing):
            where = missing[ref]
            print('  %-42s %s%s' % (ref, ', '.join(where[:3]), ' ...' if len(where) > 3 else ''))
    if loose:
        print('POSSIBLE (looks like a script name in free text): %d' % len(loose))
        for ref in sorted(loose):
            where = loose[ref]
            print('  %-42s %s%s' % (ref, ', '.join(where[:2]), ' ...' if len(where) > 2 else ''))
    count, wrong_paths = path_refs()
    if wrong_paths:
        print('WRONG PATH OR OPTION (a scripts/CATEGORY/NAME path that leads nowhere, or an option the script does not accept): %d' % len(wrong_paths))
        for ref in sorted(wrong_paths):
            where = wrong_paths[ref]
            print('  %s  %s%s' % (ref, ', '.join(where[:3]), ' ...' if len(where) > 3 else ''))
    if not missing and not loose and not wrong_paths:
        print('All script names that are mentioned exist (%d scripts, %d script paths checked).' % (len(names), count))
    return 1 if missing or wrong_paths or (strict and loose) else 0


if __name__ == '__main__':
    sys.exit(main())
