#!/usr/bin/env python3
"""build-docs.py - write docs/*.md from tools/docs_content.py and the registry.

Each guide has the same 18 parts. The words that only a person can write
(what, why, how, mistakes, security) live in docs_content.py. Everything that
can be derived is derived: the commands, what each command runs, the expected
output and the official links come from the same registry that generates the
scripts, so the guides cannot drift away from the scripts.

The tool refuses to write a guide that names a script, a diagram or a
configuration key that does not exist.

Usage: python3 tools/build-docs.py [--check]
"""
import importlib.util
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from tkgen import meta, model  # noqa: E402
import docs_content as C  # noqa: E402

OP_WORDS = {'read': 'reads only', 'local': 'works on this computer only', 'change': 'changes the cluster (preview with `--dry-run`)',
            'destroy': 'deletes something (asks for `--yes`; preview with `--dry-run`)'}
PARTS = ['What it is', 'Why it matters', 'How it works', 'Grocery store analogy', 'School analogy', 'Architecture diagram',
         'Prerequisites', 'Installation steps', 'Configuration', 'Commands', 'Explanation of every command', 'Expected output',
         'Verification', 'Common mistakes', 'Troubleshooting', 'Security considerations', 'Cleanup', 'Official links']


def number_word(n):
    """46 -> 'Forty-six' (the guides and examples are counted in words)."""
    ones = ['', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen',
            'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen']
    tens = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety']
    if n < 20:
        word = ones[n]
    elif n < 100:
        word = tens[n // 10] + ('-' + ones[n % 10] if n % 10 else '')
    else:
        word = str(n)
    return word[:1].upper() + word[1:]


def load_examples():
    spec = importlib.util.spec_from_file_location('build_examples', os.path.join(ROOT, 'tools', 'build-examples.py'))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.EXAMPLES, mod.STEP_FILES


def config_defaults():
    out = {}
    for line in open(os.path.join(ROOT, 'config', 'defaults.env'), encoding='utf-8'):
        m = re.match(r'^([A-Z][A-Z0-9_]*)=(.*)$', line.rstrip('\n'))
        if m:
            out[m.group(1)] = m.group(2)
    return out


def versions():
    out, cur = [], None
    for line in open(os.path.join(ROOT, 'config', 'versions.yaml'), encoding='utf-8'):
        if line.startswith('#') or not line.strip():
            continue
        m = re.match(r'^([a-z0-9_]+):\s*$', line)
        if m:
            cur = m.group(1)
            continue
        m = re.match(r'^\s+([a-z0-9_]+):\s*"?(.*?)"?\s*$', line)
        if m and cur:
            out.append((cur, m.group(1), m.group(2)))
    return out


class Builder:
    def __init__(self):
        self.common, self.cats, self.tasks = model.load(ROOT)
        self.by = {t.name: t for t in self.tasks}
        self.cfg = config_defaults()
        self.problems = []
        self.examples, self.step_files = load_examples()

    # ------------------------------------------------------------ helpers
    def task(self, doc, name):
        if name not in self.by:
            self.problems.append('%s: unknown script %s' % (doc, name))
            return None
        return self.by[name]

    def cmd(self, t, which=0):
        args = meta.example_args(t, self.common)
        a = args[which] if which < len(args) else (args[0] if args else '')
        unix = ('./scripts/%s/%s.sh %s' % (t.category, t.name, a)).strip()
        win = ('scripts\\%s\\%s.bat %s' % (t.category, t.name, meta.win_args(a))).strip()
        return unix, win

    def linkify(self, doc, text):
        """`script-name` in prose must be a real script (or look like something else)."""
        for name in re.findall(r'`([a-z][a-z0-9]*(?:-[a-z0-9]+)+)`', text):
            if name not in self.by and name.split('-')[0] in C.SCRIPT_VERBS and name not in C.NOT_SCRIPTS:
                self.problems.append('%s: `%s` looks like a script but is not one' % (doc, name))
        return text

    def diagram(self, doc, key):
        if isinstance(key, (list, tuple)):        # a guide may show several diagrams
            out = []
            for k in key:
                out += self.diagram(doc, k) + ['']
            return out[:-1]
        if key not in C.DIAGRAMS:
            self.problems.append('%s: unknown diagram %s' % (doc, key))
            return []
        title, src = C.DIAGRAMS[key]
        return ['**%s**' % title, '', '```mermaid', src.strip('\n'), '```']

    def para(self, doc, value):
        if isinstance(value, str):
            value = [value]
        out = []
        for v in value:
            out += [self.linkify(doc, v), '']
        return out

    def bullets(self, doc, items):
        return ['- ' + self.linkify(doc, i) for i in items] + ['']

    # ------------------------------------------------------------ parts
    def part_commands(self, doc, names):
        o = ['Run the commands from the toolkit folder. Every script has `--help`; add `--profile NAME` to use one of your profiles.', '',
             '| What you want | Linux and macOS | Windows |', '|---|---|---|']
        for n in names:
            t = self.task(doc, n)
            if not t:
                continue
            unix, win = self.cmd(t)
            o.append('| %s | `%s` | `%s` |' % (t.purpose.rstrip('.').replace('|', '\\|'), unix.replace('|', '\\|'), win.replace('|', '\\|')))
        o.append('')
        return o

    def part_explain(self, doc, names):
        o = []
        for n in names:
            t = self.task(doc, n)
            if not t:
                continue
            o += ['### `%s`' % n, '', t.purpose, '', meta.explain(t, self.common), '']
            o.append('- **Kind of operation:** %s' % OP_WORDS.get(t.op, t.op))
            runs = meta.runs(t)
            if runs:
                o.append('- **What it runs for you:**')
                for r in runs[:6]:
                    o.append('  - `%s`' % r.replace('`', "'"))
                if len(runs) > 6:
                    o.append('  - ... and %d more (see `--help`)' % (len(runs) - 6))
            args = meta.example_args(t, self.common)
            if len(args) > 1:
                unix, _ = self.cmd(t, 1)
                o.append('- **Another example:** `%s`' % unix)
            o.append('')
        return o

    def part_expected(self, doc, names):
        o = ['| Script | What you should see |', '|---|---|']
        for n in names:
            t = self.task(doc, n)
            if t:
                o.append('| `%s` | %s |' % (n, ' '.join(meta.expected(t)).replace('|', '\\|')))
        o += ['', 'Every script ends with an exit code: `0` means success, anything else is explained in its `--help` under EXIT CODES. Messages and progress go to the error stream, so the normal output can be saved or piped.', '']
        return o

    def part_config(self, doc, keys):
        if not keys:
            return ['This topic has no settings of its own. The general settings (profile, context, namespace, timeout, output format) are explained in [04-Configuration-Profiles.md](04-Configuration-Profiles.md).', '']
        o = ['Settings live in a profile file (`config/NAME.env`). An option on the command line always wins over the profile; the profile wins over the built-in default.', '',
             '| Setting | Built-in default | Meaning |', '|---|---|---|']
        for key, meaning in keys:
            if key not in self.cfg:
                self.problems.append('%s: unknown configuration key %s' % (doc, key))
                continue
            o.append('| `%s` | `%s` | %s |' % (key, self.cfg[key] or '(empty)', meaning))
        o += ['', 'Show what is in effect, with secrets masked: `./scripts/01-configuration/display-config.sh --profile NAME`.', '']
        return o

    def part_table(self, doc, head, rows):
        o = ['| %s | %s |' % head, '|---|---|']
        for a, b in rows:
            o.append('| %s | %s |' % (self.linkify(doc, a).replace('|', '\\|'), self.linkify(doc, b).replace('|', '\\|')))
        o.append('')
        return o

    def part_scripts_list(self, doc, names, lead):
        o = [lead, '']
        for n in names:
            t = self.task(doc, n)
            if t:
                unix, win = self.cmd(t)
                o.append('- `%s` - %s' % (unix, t.purpose))
        o.append('')
        return o

    def links(self, doc, d):
        seen, o = [], []
        for n in d['scripts'] + d['verify']:
            t = self.by.get(n)
            for l in (t.links if t else []):
                if l not in seen:
                    seen.append(l)
        for l in d.get('links', []):
            if l not in seen:
                seen.insert(0, l)
        for l in seen[:10]:
            o.append('- <%s>' % l)
        if not o:
            o.append('- <https://kubernetes.io/docs/home/>')
        o.append('')
        return o

    # ------------------------------------------------------------ one guide
    def guide(self, d):
        doc = d['file']
        concept = self.common['concepts'].get(d['concept'])
        if not concept:
            self.problems.append('%s: unknown concept %s' % (doc, d['concept']))
            concept = {'g': '', 's': ''}
        o = ['# %s' % d['title'], '', '> ' + d['summary'], '',
             'This guide has 18 parts, always in the same order. New to the topic? Read parts 1 to 6. In a hurry? Go to part 10.', '']
        o += ['| | | |', '|---|---|---|']
        for i in range(0, 18, 3):
            o.append('| ' + ' | '.join('[%d. %s](#%s)' % (j + 1, PARTS[j], anchor(j)) for j in range(i, i + 3)) + ' |')
        o.append('')

        def head(i):
            return ['## %d. %s' % (i + 1, PARTS[i]), '']
        o += head(0) + self.para(doc, d['what'])
        o += head(1) + self.para(doc, d['why'])
        o += head(2) + self.para(doc, d['how'])
        o += head(3) + self.para(doc, d.get('grocery') or concept['g'])
        o += head(4) + self.para(doc, d.get('school') or concept['s'])
        o += head(5) + self.diagram(doc, d['diagram']) + ['', 'All diagrams of the toolkit are collected in [39-Architecture-Diagrams.md](39-Architecture-Diagrams.md).', '']
        o += head(6) + self.bullets(doc, d['prereq']) + ['Check them without changing anything: `./scripts/00-prerequisites/check-prerequisites.sh` (Windows: `scripts\\00-prerequisites\\check-prerequisites.bat`).', '']
        o += head(7)
        for i, step in enumerate(d['install'], 1):
            o.append('%d. %s' % (i, self.linkify(doc, step)))
        o += ['', 'Nothing is installed on your computer or in the cluster unless you start a script that says so. Scripts that change something accept `--dry-run`.', '']
        o += head(8) + self.part_config(doc, d.get('config', []))
        o += head(9) + self.part_commands(doc, d['scripts'])
        if d.get('extra_commands'):
            o += getattr(self, d['extra_commands'])(doc)
        o += head(10) + self.part_explain(doc, d['scripts'])
        o += head(11) + self.part_expected(doc, d['scripts'])
        o += head(12) + self.part_scripts_list(doc, d['verify'], d.get('verify_lead', 'These scripts only read. Run them after every change; each one says PASS, WARN or FAIL and what to do next.'))
        o += head(13) + self.part_table(doc, ('Mistake', 'What to do instead'), d['mistakes'])
        o += head(14) + self.part_table(doc, ('What you see', 'Run this'), [(a, '`%s`' % b if b in self.by else b) for a, b in d['trouble']])
        for _, b in d['trouble']:
            if re.match(r'^[a-z0-9-]+$', b) and b not in self.by:
                self.problems.append('%s: unknown script in troubleshooting: %s' % (doc, b))
        o += ['The diagnose scripts never change anything. They separate what they confirmed from what are only possible causes. More: [33-Troubleshooting.md](33-Troubleshooting.md) and [34-Common-Errors.md](34-Common-Errors.md).', '']
        o += head(15) + self.bullets(doc, d['security']) + ['The rules for the whole toolkit are in [32-Security-Best-Practices.md](32-Security-Best-Practices.md) and in `SECURITY.md`.', '']
        o += head(16)
        if d.get('cleanup_text'):
            o += self.para(doc, d['cleanup_text'])
        if d.get('cleanup'):
            o += self.part_scripts_list(doc, d['cleanup'], 'Deleting asks for `--yes`. Look first with `--dry-run`. Only what the toolkit created is removed.')
        o += head(17) + self.links(doc, d)
        o += ['---', '', 'Next: [%s](%s) - Back to the [list of guides](README.md).' % (d['next'][1], d['next'][0]), '']
        return '\n'.join(o)

    # ------------------------------------------------- generated sections
    def x_script_reference(self, doc):
        o = ['### All categories', '', '| Folder | Topic | Scripts |', '|---|---|---|']
        for c in self.cats:
            o.append('| [`scripts/%s`](../scripts/%s/README.md) | %s | %d |' % (c['category'], c['category'], c['title'], len(c['task_objs'])))
        o += ['', 'Total: %d scripts in %d categories, each as `.sh` (Linux, macOS), `.ps1` and `.bat` (Windows).' % (len(self.tasks), len(self.cats)), '']
        for c in self.cats:
            o += ['### %s - %s' % (c['category'], c['title']), '', '| Script | Kind | Purpose |', '|---|---|---|']
            for t in c['task_objs']:
                o.append('| `%s` | %s | %s |' % (t.name, t.op, t.purpose.replace('|', '\\|')))
            o.append('')
        return o

    def _tool_reference(self, tool, words):
        groups = {}
        for t in self.tasks:
            for r in meta.runs(t):
                if r.startswith(tool + ' '):
                    parts = r.split(' ')
                    sub = parts[1] if len(parts) > 1 else ''
                    if tool == 'kubectl' and sub in ('rollout', 'config', 'auth', 'top', 'create') and len(parts) > 2 and not parts[2].startswith(('-', '<', '[')):
                        sub = sub + ' ' + parts[2]
                    groups.setdefault(sub, {}).setdefault(r, []).append(t.name)
        o = []
        for sub in sorted(groups):
            if not re.match(r'^[a-z][a-z -]*$', sub):
                continue
            uses = groups[sub]
            n_scripts = len({s for v in uses.values() for s in v})
            o += ['### `%s %s`' % (tool, sub), '', words.get(sub.split(' ')[0], words.get(sub, 'Used by the scripts listed here.')), '',
                  'Used by %d script(s). Typical forms:' % n_scripts, '']
            for r in sorted(uses, key=lambda k: (-len(uses[k]), k))[:5]:
                names = sorted(set(uses[r]))
                o.append('- `%s` - for example in `%s`%s' % (r.replace('`', "'").replace('|', '\\|'), names[0], ' and %d more' % (len(names) - 1) if len(names) > 1 else ''))
            o.append('')
        return o

    def x_kubectl_reference(self, doc):
        return ['### Every kubectl command the toolkit runs', '',
                'This list is made from the scripts themselves. `<name>` stands for a value you give, `[...]` for an optional part.', ''] + self._tool_reference('kubectl', C.KUBECTL_WORDS)

    def x_helm_reference(self, doc):
        return ['### Every helm command the toolkit runs', '',
                'This list is made from the scripts themselves. `<name>` stands for a value you give, `[...]` for an optional part.', ''] + self._tool_reference('helm', C.HELM_WORDS)

    def x_common_errors(self, doc):
        o = ['### The error catalog', '',
             'The same catalog is used by `summarize-errors` and by the diagnose scripts. "Possible causes" are possibilities, not findings: confirm them with the scripts in the last line. "You see" shows the text the scripts search for; `.*` stands for "any text" and `.` for "any one character".', '']
        for line in open(os.path.join(ROOT, 'lib', 'common', 'error-catalog.tsv'), encoding='utf-8'):
            if line.startswith('#') or not line.strip():
                continue
            f = line.rstrip('\n').split('\t')
            if len(f) < 8:
                continue
            o += ['#### %s' % f[2], '', f[3], '', '- **You see:** `%s`' % f[1].replace('|', '` or `'),
                  '- **Possible causes:** ' + '; '.join(x for x in f[4].split(';') if x),
                  '- **How to confirm:** ' + '; '.join(x for x in f[5].split(';') if x),
                  '- **What to do:** ' + '; '.join(x for x in f[6].split(';') if x),
                  '- **Scripts:** ' + ', '.join('`%s`' % s for s in f[7].split() if s), '']
        return o

    def x_glossary(self, doc):
        o = ['### Words used in this toolkit', '', '| Word | Meaning | Picture it |', '|---|---|---|']
        rows = {}
        for key, c in self.common['concepts'].items():
            rows[c.get('label', key)] = ('', c['g'])
        for word, meaning in C.GLOSSARY:
            rows[word] = (meaning, rows.get(word, ('', ''))[1])
        for word in sorted(rows, key=str.lower):
            o.append('| **%s** | %s | %s |' % (word, rows[word][0].replace('|', '\\|'), rows[word][1].replace('|', '\\|')))
        o.append('')
        return o

    def x_compatibility(self, doc):
        o = ['### Pinned versions', '', 'From `config/versions.yaml`, verified on the date in that file. The source of every line is in `VERSION-MATRIX.md`.', '',
             '| Component | Field | Value |', '|---|---|---|']
        for comp, field, value in versions():
            o.append('| %s | %s | `%s` |' % (comp, field, value.replace('|', '\\|')))
        o.append('')
        return o

    def x_diagrams(self, doc):
        o = ['### All diagrams', '', 'Each diagram is also a file in `docs/diagrams/` (Mermaid source). GitHub, GitLab, Azure DevOps and most Markdown viewers draw them directly.', '']
        for key, (title, src) in C.DIAGRAMS.items():
            o += ['#### %s' % title, '', '```mermaid', src.strip('\n'), '```', '']
        return o

    def x_labs(self, doc):
        o = ['### The labs', '', 'Each lab is one folder in `examples/`. Do them in order; every lab says what it needs from earlier ones.', '']
        for ex in self.examples:
            o += ['#### Lab %s: %s' % (ex['id'][:2], ex['title']), '', '**Goal:** ' + ex['learn'], '', '**Picture it:** ' + ex['grocery'], '',
                  '**Folder:** [`examples/%s`](../examples/%s/README.md)' % (ex['id'], ex['id']), '', '**Do this:**', '']
            for fname, key, title in self.step_files:
                extra = ' --yes' if key == 'cleanup' and ex['confirm'] else ''
                o.append('%s. %s: `./%s.sh --profile kind --namespace demo%s`' % (fname[:2].lstrip('0'), title, fname, extra))
            o += ['', '**You should see:** ' + ex['expect'], '', '**Check yourself:** ' + C.LAB_QUESTIONS.get(ex['id'], 'Which script would you run first if the verify step failed, and why?'), '',
                  '**If it fails:** ' + ', '.join('`%s`' % s for s in ex['trouble']), '']
            if ex['id'] not in C.LAB_QUESTIONS:
                self.problems.append('%s: no question for lab %s' % (doc, ex['id']))
        return o


def anchor(i):
    return ('%d-%s' % (i + 1, PARTS[i].lower().replace(' ', '-')))


def main():
    check_only = '--check' in sys.argv
    b = Builder()
    files = {}
    docs = C.DOCS
    names = [d['file'] for d in docs]
    for i, d in enumerate(docs):
        nxt = docs[(i + 1) % len(docs)]
        d['next'] = (nxt['file'], nxt['title'])
        files[os.path.join('docs', d['file'])] = b.guide(d)
    idx = ['# Guides', '', '%s guides, written in plain language. Every guide has the same 18 parts: what, why, how, two pictures (a grocery store and a school), a diagram, prerequisites, installation, configuration, commands, what every command does, expected output, verification, common mistakes, troubleshooting, security, cleanup and official links.' % number_word(len(docs)), '',
           '| Guide | In one sentence |', '|---|---|']
    for d in docs:
        idx.append('| [%s](%s) | %s |' % (d['title'], d['file'], d['summary']))
    idx += ['', 'Also here: [prometheus/Prometheus-Queries-and-Troubleshooting.md](prometheus/Prometheus-Queries-and-Troubleshooting.md) (every query explained) and `diagrams/` (the Mermaid source of every diagram).', '',
            'The guides explain the scripts. To learn the commands **behind** the scripts, typed by hand, read [the tutorial](../learn/tutorial.html) ([as Markdown](../learn/TUTORIAL.md)): one worked example, then 22 chapters, with Docker and Podman. [The quiz](../learn/quiz.html) asks 115 troubleshooting questions, shows the commands as hints, and gives a certificate from 75% right.', '',
            'The guides are generated by `tools/build-docs.py` from `tools/docs_content.py` and the script registry. Change those, not the files here.', '']
    files[os.path.join('docs', 'README.md')] = '\n'.join(idx)
    for key, (title, src) in C.DIAGRAMS.items():
        files[os.path.join('docs', 'diagrams', key + '.mmd')] = src.strip('\n') + '\n'
    expected = getattr(C, 'EXPECTED_FILES', None)
    if expected and names != expected:
        b.problems.append('file list differs from the required list: %s' % sorted(set(expected) ^ set(names)))
    if b.problems:
        print('\n'.join(sorted(set(b.problems))))
        return 1
    stale = 0
    for rel, text in files.items():
        path = os.path.join(ROOT, rel)
        old = open(path, encoding='utf-8').read() if os.path.exists(path) else None
        if old == text:
            continue
        stale += 1
        if check_only:
            print('out of date: ' + rel)
            continue
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(text)
    if check_only:
        return 1 if stale else 0
    print('Wrote %d files in docs/ (%d changed).' % (len(files), stale))
    return 0


if __name__ == '__main__':
    sys.exit(main())
