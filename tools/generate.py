#!/usr/bin/env python3
"""generate.py - build every task script and the script catalog from registry/.

Usage:
  python3 tools/generate.py            regenerate scripts/ and SCRIPT-INDEX.*
  python3 tools/generate.py --check    fail (exit 8) when generated files are stale
  python3 tools/generate.py --list     print the script names

The registry (registry/NN-category.yaml) is the single source of truth for the
.sh, .ps1 and .bat files of each task, their help screens and the catalog.
Requires Python 3.8+ and PyYAML.
"""
import argparse
import filecmp
import os
import re
import shutil
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tkgen import dsl, emit, index, model  # noqa: E402


def lib_verbs(root):
    bash, ps = set(), set()
    for name in os.listdir(os.path.join(root, 'lib', 'bash')):
        if name.endswith('.sh'):
            bash.update(re.findall(r'^(tk_[a-z0-9_]+)\(\)', open(os.path.join(root, 'lib', 'bash', name), encoding='utf-8').read(), re.M))
    for name in os.listdir(os.path.join(root, 'lib', 'powershell')):
        if name.endswith('.ps1'):
            ps.update(re.findall(r'^function ([A-Za-z]+-Tk[A-Za-z0-9]+)', open(os.path.join(root, 'lib', 'powershell', name), encoding='utf-8').read(), re.M))
    return bash, ps


def check_verbs(root, tasks):
    bash, ps = lib_verbs(root)
    problems = []
    for t in tasks:
        for v in sorted(t.info['verbs']):
            if dsl.sh_fn(v) not in bash:
                problems.append('%s: verb "%s" has no Bash function %s' % (t.name, v, dsl.sh_fn(v)))
            if dsl.ps_fn(v) not in ps:
                problems.append('%s: verb "%s" has no PowerShell function %s' % (t.name, v, dsl.ps_fn(v)))
        # Functions used as "fn" probes must exist on both platforms too.
        for st in t.stmts:
            groups = []
            if st.kind == 'let':
                groups.append(st.words)
            elif st.kind == 'call':
                groups.append(st.words)
            elif st.kind in ('if', 'elif'):
                stack = [st.cond]
                while stack:
                    c = stack.pop()
                    if c[0] == 'join':
                        stack.extend(c[2])
                    elif c[0] == 'ok':
                        groups.append(c[2])
            for ws in groups:
                for w in ws:
                    text = ''.join(p[1] for p in w.parts if p[0] == 'lit')
                    if w.kind == 'normal' and text in ('*', '?', '**'):
                        problems.append('%s: a bare wildcard argument %r is expanded by PowerShell on Linux and macOS; '
                                        'use a different probe.' % (t.name, text))
                    if '"' in text and (text.startswith('-') or 'jsonpath=' in text):
                        problems.append('%s: argument %r contains a double quote; Windows PowerShell 5.1 cannot pass it '
                                        'to a native tool reliably. Use a go-template probe (tpl/ctpl/ktpl) instead.' % (t.name, text))
                lits = [w.literal() if w.kind == 'normal' else None for w in ws]
                for i, lit in enumerate(lits[:-1]):
                    if lit == 'fn' and lits[i + 1] and lits[i + 1].startswith('tk_'):
                        fn = lits[i + 1]
                        psn = 'Invoke-Tk' + ''.join(p[:1].upper() + p[1:] for p in fn[3:].split('_'))
                        if fn not in bash:
                            problems.append('%s: fn probe %s has no Bash function' % (t.name, fn))
                        if psn not in ps:
                            problems.append('%s: fn probe %s has no PowerShell function %s' % (t.name, fn, psn))
    return sorted(set(problems))


def check_ascii(tasks):
    problems = []
    for t in tasks:
        text = t.purpose + ''.join(t.blocks.values()) + (t.raw_ps or '') + ''.join(a.desc for a in t.args)
        bad = sorted(set(c for c in text if ord(c) > 126))
        if bad:
            problems.append('%s: non-ASCII characters %r (Windows PowerShell 5.1 reads scripts as ANSI)' % (t.name, ''.join(bad)))
    return problems


def generate(root, out_root):
    common, cats, tasks = model.load(root)
    problems = check_verbs(root, tasks) + check_ascii(tasks)
    if problems:
        for p in problems:
            print('ERROR: ' + p, file=sys.stderr)
        sys.exit(8)
    scripts_dir = os.path.join(out_root, 'scripts')
    wanted = set()
    for t in tasks:
        emit.write_task(out_root, t, common)
        for ext in ('.sh', '.ps1', '.bat'):
            wanted.add(os.path.join(scripts_dir, t.category, t.name + ext))
    for t in tasks:
        bad = sorted(set(c for c in t.help if ord(c) > 126))
        if bad:
            print('ERROR: %s: non-ASCII characters in help text: %r' % (t.name, ''.join(bad)), file=sys.stderr)
            sys.exit(8)
    # Remove files of tasks that no longer exist in the registry.
    removed = 0
    for d, _, files in os.walk(scripts_dir):
        for f in files:
            p = os.path.join(d, f)
            if f.endswith(('.sh', '.ps1', '.bat')) and p not in wanted:
                os.remove(p)
                removed += 1
    os.makedirs(os.path.join(out_root, 'lib', 'common'), exist_ok=True)
    os.makedirs(os.path.join(out_root, 'tests', 'results'), exist_ok=True)
    if out_root != root:
        src = os.path.join(root, 'tests', 'results', 'script-status.tsv')
        if os.path.exists(src):
            shutil.copy(src, os.path.join(out_root, 'tests', 'results', 'script-status.tsv'))
    index.write_all(out_root, common, cats, tasks)
    return common, cats, tasks, removed


def main():
    ap = argparse.ArgumentParser(description='Generate task scripts and the script catalog from registry/.')
    ap.add_argument('--root', default=os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap.add_argument('--check', action='store_true', help='verify that generated files are up to date')
    ap.add_argument('--list', action='store_true', help='list script names and exit')
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    try:
        if a.list:
            _, _, tasks = model.load(root)
            for t in tasks:
                print('%s\t%s\t%s' % (t.name, t.category, t.purpose))
            return 0
        if a.check:
            tmp = tempfile.mkdtemp(prefix='tkgen.')
            try:
                _, _, tasks, _ = generate(root, tmp)
                stale = []
                for t in tasks:
                    for ext in ('.sh', '.ps1', '.bat'):
                        rel = os.path.join('scripts', t.category, t.name + ext)
                        if not os.path.exists(os.path.join(root, rel)) or not filecmp.cmp(os.path.join(root, rel), os.path.join(tmp, rel), shallow=False):
                            stale.append(rel)
                for rel in ('SCRIPT-INDEX.json', 'SCRIPT-INDEX.csv', 'SCRIPT-INDEX.md', 'SCRIPT-INDEX.html', os.path.join('lib', 'common', 'script-map.tsv')):
                    if not os.path.exists(os.path.join(root, rel)) or not filecmp.cmp(os.path.join(root, rel), os.path.join(tmp, rel), shallow=False):
                        stale.append(rel)
                if stale:
                    print('STALE: %d generated file(s) differ from the registry, for example:' % len(stale), file=sys.stderr)
                    for s in stale[:15]:
                        print('  ' + s, file=sys.stderr)
                    print('Run: python3 tools/generate.py', file=sys.stderr)
                    return 8
                print('OK: %d scripts (%d files) match the registry.' % (len(tasks), len(tasks) * 3))
                return 0
            finally:
                shutil.rmtree(tmp, ignore_errors=True)
        _, cats, tasks, removed = generate(root, root)
        print('Generated %d scripts (%d files) in %d categories; removed %d stale file(s).' % (len(tasks), len(tasks) * 3, len(cats), removed))
        return 0
    except (model.RegistryError, dsl.DslError) as e:
        print('ERROR: %s' % e, file=sys.stderr)
        return 8


if __name__ == '__main__':
    sys.exit(main())
