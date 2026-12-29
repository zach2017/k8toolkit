#!/usr/bin/env python3
"""build-learn.py - the tutorial and the quiz, from one source.

Reads   learn/content/*.yaml             one worked example, 22 chapters, the questions
        learn/src/*.template.html        the two page templates
        learn/src/tailwind.css           Tailwind CSS, compiled from tailwind.input.css
Writes  learn/TUTORIAL.md                the tutorial as Markdown
        learn/tutorial.html              the tutorial as one static page
        learn/quiz.html                  the quiz as one static page

Every question of the quiz is a "fix-it card" of the tutorial, so the tutorial
always holds what the quiz asks. The pages carry their styles and scripts
inside them: no CDN, no network, usable in an air-gapped place.

Usage:
  python3 tools/build-learn.py                  write the three files
  python3 tools/build-learn.py --check          write nothing; fail when a file is out of date
                                                or a check of the content fails
  python3 tools/build-learn.py --verify-tools   also compare every kubectl, helm and docker line with
                                                the built-in help of those tools on this computer
                                                (sub-commands and flags; nothing is run against a
                                                cluster or an engine)
  python3 tools/build-learn.py --tailwind-dir DIR
                                                compile the styles again. DIR is a folder in which
                                                "npm install tailwindcss@4.3.5 @tailwindcss/cli@4.3.5"
                                                was run. This tool installs nothing by itself.
Needs: PyYAML.
"""
import argparse
import glob
import html
import json
import os
import re
import shlex
import shutil
import subprocess
import sys

import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, 'learn', 'content')
SRC = os.path.join(ROOT, 'learn', 'src')
OUT = {
    'md': os.path.join(ROOT, 'learn', 'TUTORIAL.md'),
    'tutorial': os.path.join(ROOT, 'learn', 'tutorial.html'),
    'quiz': os.path.join(ROOT, 'learn', 'quiz.html'),
}
CSS_FILE = os.path.join(SRC, 'tailwind.css')
TAILWIND_VERSION = '4.3.5'

MIN_QUESTIONS = 4          # per chapter
PER_AREA_SHORT = 2         # questions per chapter in the short exam
# Programs a command line may start with. Toolkit scripts are not among them on purpose:
# the tutorial and the hints show what is typed by hand.
TOOLS = {
    'kubectl', 'helm', 'kind', 'az', 'docker', 'podman', 'istioctl', 'kubelogin', 'cmctl',
    'curl', 'jq', 'openssl', 'sha256sum', 'base64', 'od', 'grep', 'sort', 'tail', 'head', 'cat',
    'rm', 'ls', 'echo', 'printf', 'umask', 'export', 'history', 'xargs', 'nslookup', 'wget',
    'stty', 'read', 'unset',
}
# Tools whose lines --verify-tools compares with the tool's own help (when the tool is installed).
VERIFIED_TOOLS = ('kubectl', 'helm', 'docker')
# Commands that have sub-commands but are also used without one (kubectl create -f FILE).
SUBCOMMAND_OPTIONAL = {('kubectl', 'create'), ('kubectl', 'apply'), ('kubectl', 'cluster-info')}
# Versions shown under "Checked with": (label, key in config/versions.yaml).
PINNED = [
    ('Kubernetes', 'kubernetes'), ('kubectl', 'kubectl'), ('Helm', 'helm'), ('kind', 'kind'),
    ('Azure CLI', 'azure_cli'), ('kubelogin', 'kubelogin'), ('Istio', 'istio'), ('KEDA', 'keda'),
    ('Keycloak', 'keycloak'), ('PostgreSQL', 'postgresql'), ('cert-manager', 'cert_manager'),
]


# --------------------------------------------------------------------------- reading
def read_yaml(path):
    with open(path, encoding='utf-8') as fh:
        return yaml.safe_load(fh)


def load():
    meta = read_yaml(os.path.join(CONTENT, '_meta.yaml'))
    example = read_yaml(os.path.join(CONTENT, '00-first-example.yaml'))
    areas = []
    for path in sorted(glob.glob(os.path.join(CONTENT, '[0-9][0-9]-*.yaml'))):
        if os.path.basename(path).startswith('00-'):
            continue
        area = read_yaml(path)
        area['_file'] = os.path.basename(path)
        areas.append(area)
    versions = read_yaml(os.path.join(ROOT, 'config', 'versions.yaml'))
    return meta, example, areas, versions


def script_names():
    names = set()
    with open(os.path.join(ROOT, 'lib', 'common', 'script-map.tsv'), encoding='utf-8') as fh:
        for line in fh:
            if line.strip():
                names.add(line.split('\t', 1)[0])
    return names


# --------------------------------------------------------------------------- text
def split_code(text):
    """[(is_code, piece), ...] - backticks mark code."""
    parts = text.split('`')
    return [(i % 2 == 1, p) for i, p in enumerate(parts)]


def inline_html(text):
    """The small markup of the content files as HTML: `code`, **bold**, *italic*."""
    out = []
    for is_code, piece in split_code(text):
        piece = html.escape(piece, quote=False)
        if is_code:
            out.append('<code>%s</code>' % piece)
            continue
        piece = re.sub(r'\*\*([^*]+)\*\*', r'<strong>\1</strong>', piece)
        piece = re.sub(r'(?<![\w*])\*([^*\s](?:[^*]*[^*\s])?)\*(?![\w*])', r'<em>\1</em>', piece)
        out.append(piece)
    return ''.join(out)


def md_text(text):
    """The same text for Markdown: only < and > outside code need care."""
    out = []
    for is_code, piece in split_code(text):
        if is_code:
            out.append('`%s`' % piece)
        else:
            out.append(piece.replace('<', '&lt;').replace('>', '&gt;'))
    return ''.join(out)


def plain(text):
    return re.sub(r'[`*]', '', text)


def sentence(text):
    """An answer option as a sentence: add the full stop it was written without."""
    return text if text.rstrip('`*')[-1:] in '.?!' else text + '.'


def clean_cmd(cmd):
    return cmd.rstrip('\n') if cmd else ''


# --------------------------------------------------------------------------- commands
def command_lines(cmd):
    """The command lines of a block: no notes, no blank lines, no here-document bodies."""
    lines, end = [], None
    for raw in cmd.split('\n'):
        line = raw.strip()
        if end is not None:
            if line == end:
                end = None
            continue
        if not line or line.startswith('#'):
            continue
        m = re.search(r"<<-?\s*'?([A-Za-z_]+)'?", line)
        if m:
            end = m.group(1)
        lines.append(line)
    return lines


def segments(line):
    """Split a command line at |, && and ; outside quotes."""
    out, cur, quote, i = [], '', None, 0
    while i < len(line):
        ch = line[i]
        if quote:
            cur += ch
            if ch == quote:
                quote = None
        elif ch in '\'"':
            quote = ch
            cur += ch
        elif line.startswith('&&', i) or line.startswith('||', i):
            out.append(cur)
            cur = ''
            i += 1
        elif ch in '|;':
            out.append(cur)
            cur = ''
        else:
            cur += ch
        i += 1
    out.append(cur)
    return [s.strip() for s in out if s.strip()]


def tokens(segment):
    try:
        toks = shlex.split(segment, posix=True)
    except ValueError:
        toks = segment.split()
    while toks and re.match(r'^[A-Za-z_][A-Za-z0-9_]*=', toks[0]):
        toks = toks[1:]
    return toks


def all_steps(example, areas):
    """Every place that holds commands: (where, step-like dict)."""
    for n, step in enumerate(example['steps'], 1):
        yield 'example step %d' % n, step
    for area in areas:
        for n, group in enumerate(area.get('commands', []), 1):
            yield '%s commands %d' % (area['id'], n), group
        for q in area.get('questions', []):
            for kind in ('look', 'fix'):
                for n, step in enumerate(q.get(kind, []), 1):
                    yield '%s %s %d' % (q.get('id'), kind, n), step


# --------------------------------------------------------------------------- checks
def validate(meta, example, areas):
    errors = []
    names = script_names()

    for path in sorted(glob.glob(os.path.join(CONTENT, '*.yaml'))):
        with open(path, 'rb') as fh:
            data = fh.read()
        try:
            data.decode('ascii')
        except UnicodeDecodeError as e:
            errors.append('%s: not plain ASCII at byte %d' % (os.path.basename(path), e.start))

    ids = set()

    def claim(i, where):
        if not re.match(r'^[a-z0-9]+(-[a-z0-9]+)*$', str(i or '')):
            errors.append('%s: bad id %r' % (where, i))
        if i in ids:
            errors.append('%s: id %r is used twice' % (where, i))
        ids.add(i)

    claim(example.get('id'), '00-first-example.yaml')
    for area in areas:
        f = area['_file']
        claim(area.get('id'), f)
        for key in ('title', 'short', 'scripts', 'picture', 'background', 'commands', 'options', 'best', 'questions'):
            if not area.get(key):
                errors.append('%s: "%s" is missing or empty' % (f, key))
        for cat in area.get('scripts', []):
            if not os.path.isfile(os.path.join(ROOT, 'scripts', cat, 'README.md')):
                errors.append('%s: scripts/%s/README.md does not exist' % (f, cat))
        for opt in area.get('options', []):
            if not (opt.get('name') and opt.get('pros') and opt.get('cons')):
                errors.append('%s: an option needs name, pros and cons' % f)
        qs = area.get('questions', [])
        if len(qs) < MIN_QUESTIONS:
            errors.append('%s: %d questions, at least %d are needed' % (f, len(qs), MIN_QUESTIONS))
        for q in qs:
            qid = q.get('id')
            claim(qid, f)
            for key in ('problem', 'q', 'why', 'look', 'fix'):
                if not q.get(key):
                    errors.append('%s: "%s" is missing' % (qid, key))
            opts = q.get('options', [])
            if len(opts) != 4 or len(set(opts)) != 4:
                errors.append('%s: needs four different options (the first one is the right answer)' % qid)
            for kind in ('look', 'fix'):
                steps = q.get(kind, [])
                if not any(s.get('cmd') for s in steps):
                    errors.append('%s: "%s" shows no command' % (qid, kind))
                for s in steps:
                    if not s.get('text'):
                        errors.append('%s: a step of "%s" has no text' % (qid, kind))

    for where, step in all_steps(example, areas):
        cmd, podman = step.get('cmd'), step.get('podman')
        uses_docker = False
        for which, text in (('cmd', cmd), ('podman', podman)):
            if not text:
                continue
            for line in command_lines(text):
                for seg in segments(line):
                    toks = tokens(seg)
                    if not toks:
                        continue
                    tool = toks[0]
                    if tool not in TOOLS:
                        errors.append('%s: "%s" is not a known command-line tool (line: %s)' % (where, tool, line[:70]))
                    for t in toks:
                        if t in names or 'scripts/' in t:
                            errors.append('%s: names the toolkit script "%s"; show the command typed by hand' % (where, t))
                    if which == 'cmd' and (tool == 'docker' or (tool == 'kind' and 'docker-image' in toks)):
                        uses_docker = True
                    if which == 'podman' and tool == 'docker':
                        errors.append('%s: the Podman version still calls docker' % where)
        if uses_docker and not podman:
            errors.append('%s: uses docker but shows no Podman version' % where)
    return errors


def reading_stats(meta, example, areas):
    """Average sentence length and long-word share of the running text."""
    texts = list(meta.get('intro', [])) + list(example.get('intro', []))
    for step in example['steps']:
        texts += step.get('text', [])
    for area in areas:
        texts += [area['picture']] + list(area['background']) + list(area['best'])
        for q in area['questions']:
            texts += [q['q'], q['why']] + [s['text'] for s in q['look'] + q['fix']]
    words = sentences = long_words = 0
    for t in texts:
        t = re.sub(r'`[^`]*`', 'code', plain(t))
        for s in re.split(r'(?<=[.!?:])\s+', t):
            w = re.findall(r"[A-Za-z][A-Za-z'-]*", s)
            if w:
                sentences += 1
                words += len(w)
                long_words += sum(1 for x in w if len(x) >= 10)
    return words, sentences, long_words


def option_balance(areas):
    """In how many questions is the right answer clearly the longest option?"""
    longest = total = 0
    for area in areas:
        for q in area['questions']:
            lens = [len(plain(o)) for o in q['options']]
            total += 1
            if lens[0] > max(lens[1:]) * 1.25:
                longest += 1
    return longest, total


# --------------------------------------------------------------------------- kubectl and helm against their own help
class Cli:
    def __init__(self, tool):
        self.tool = tool
        self.cache = {}

    def help(self, path):
        key = ' '.join(path)
        if key not in self.cache:
            r = subprocess.run([self.tool] + list(path) + ['--help'], capture_output=True, text=True, timeout=60)
            self.cache[key] = r.stdout + r.stderr
        return self.cache[key]

    def subcommands(self, path):
        text = self.help(path)
        if self.tool == 'docker':
            # "Commands:", "Management Commands:" ...; a plug-in is marked with a star (buildx*)
            return set(re.findall(r'^\s{2}([a-z][a-z0-9-]*)\*?\s{2,}\S', text, re.M))
        if self.tool == 'helm' or path:
            m = re.search(r'Available Commands:\n(.*?)(?:\n\n|\Z)', text, re.S)
            text = m.group(1) if m else ''
        return set(re.findall(r'^\s{2}([a-z][a-z0-9-]*)\s{2,}\S', text, re.M))

    def flags(self, path):
        text = self.help(path)
        if self.tool == 'kubectl':
            r = subprocess.run(['kubectl', 'options'], capture_output=True, text=True, timeout=60)
            text += r.stdout
        long_flags = set(re.findall(r'(?<![\w-])(--[a-z0-9][a-z0-9-]*)', text))
        short_flags = set(re.findall(r'(?:^|\s)-([a-zA-Z]), --', text))
        return long_flags, short_flags


def verify_tools(example, areas):
    errors, checked, missing = [], 0, []
    clis = {}
    for tool in VERIFIED_TOOLS:
        if shutil.which(tool):
            clis[tool] = Cli(tool)
        else:
            missing.append(tool)
    for where, step in all_steps(example, areas):
        for text in (step.get('cmd'), step.get('podman')):
            if not text:
                continue
            for line in command_lines(text):
                for seg in segments(line):
                    toks = tokens(seg)
                    if not toks or toks[0] not in clis:
                        continue
                    cli = clis[toks[0]]
                    args = toks[1:]
                    if '--' in args:
                        args = args[:args.index('--')]
                    path, rest = [], list(args)
                    while True:
                        subs = cli.subcommands(path)
                        nxt = next((a for a in rest if not a.startswith('-') and a in subs), None)
                        if not path and rest and not rest[0].startswith('-') and rest[0] not in subs:
                            nxt = None      # "docker imag inspect": the first word must be a command
                        if nxt is None:
                            break
                        # the sub-command must come before the first plain argument that is not a flag value
                        path.append(nxt)
                        rest.remove(nxt)
                        if len(path) == 3:
                            break
                    if not path:
                        errors.append('%s: no known %s command in: %s' % (where, cli.tool, line[:80]))
                        continue
                    deeper = cli.subcommands(path) if len(path) < 3 else set()
                    if deeper and (cli.tool, ' '.join(path)) not in SUBCOMMAND_OPTIONAL:
                        errors.append('%s: "%s %s" needs one of: %s (line: %s)' % (where, cli.tool, ' '.join(path), ', '.join(sorted(deeper)), line[:70]))
                        continue
                    long_flags, short_flags = cli.flags(path)
                    for a in rest:
                        if a.startswith('--'):
                            name = a.split('=', 1)[0]
                            if name not in long_flags:
                                errors.append('%s: %s %s has no flag %s' % (where, cli.tool, ' '.join(path), name))
                        elif re.match(r'^-[a-zA-Z]+$', a):
                            for ch in a[1:]:
                                if ch not in short_flags:
                                    errors.append('%s: %s %s has no flag -%s (in %s)' % (where, cli.tool, ' '.join(path), ch, a))
                    checked += 1
    return errors, checked, missing


# --------------------------------------------------------------------------- shared pieces of the pages
def versions_rows(meta, versions):
    rows = []
    for label, key in PINNED:
        v = versions.get(key, {})
        if isinstance(v, dict) and v.get('version'):
            rows.append((label, str(v['version'])))
    for label, ver in meta.get('extra_versions', []):
        rows.append((label, str(ver)))
    rows.append(('Tailwind CSS (styles of the two pages)', TAILWIND_VERSION))
    return rows


def toolkit_version(versions):
    return str(versions.get('toolkit', {}).get('version', ''))


# --------------------------------------------------------------------------- Markdown
def md_code(cmd, lang='bash', indent=''):
    body = '\n'.join(indent + line if line else '' for line in clean_cmd(cmd).split('\n'))
    return '%s```%s\n%s\n%s```' % (indent, lang, body, indent)


def md_commands(step, indent=''):
    out = []
    cmd, podman = step.get('cmd'), step.get('podman')
    if cmd and podman:
        out += [indent + 'With Docker:', '', md_code(cmd, indent=indent), '', indent + 'With Podman:', '', md_code(podman, indent=indent)]
    elif cmd:
        out += [md_code(cmd, indent=indent)]
    return out


def md_steps(steps):
    out = []
    for n, s in enumerate(steps, 1):
        out.append('%d. %s' % (n, md_text(s['text'])))
        block = md_commands(s, indent='   ')
        if block:
            out += [''] + block
        out.append('')
    return out


def md_table(head, rows):
    out = ['| ' + ' | '.join(head) + ' |', '|' + '---|' * len(head)]
    for r in rows:
        out.append('| ' + ' | '.join(str(c).replace('|', '\\|') for c in r) + ' |')
    return out


def build_markdown(meta, example, areas, versions):
    total = sum(len(a['questions']) for a in areas)
    A = []
    add = A.append
    add('<!-- Generated by tools/build-learn.py from learn/content. Do not edit this file. -->')
    add('# %s' % meta['title'])
    add('')
    add('**%s**' % meta['subtitle'])
    add('')
    for p in meta['intro']:
        add(md_text(p))
        add('')
    add('> The quiz is the page [quiz.html](quiz.html): %d questions, a hint with the commands for each one, your score kept in your browser, and a certificate from %d%% right. This tutorial as a page with a menu: [tutorial.html](tutorial.html).' % (total, meta['pass_percent']))
    add('')
    add('## How to read this')
    add('')
    for c in meta['conventions']:
        add('- ' + md_text(c))
    add('')
    add('## How to learn from it')
    add('')
    for c in meta['how_to_learn']:
        add('- ' + md_text(c))
    add('')
    add('## Contents')
    add('')
    add('- [Part 1 - %s](#part-1)' % example['title'])
    add('- [Part 2 - Area by area](#part-2)')
    for n, a in enumerate(areas, 1):
        add('  - [%d. %s](#%s)' % (n, a['title'], a['id']))
    add('- [Part 3 - Quick tables](#quick-tables)')
    add('- [Versions, and what was checked](#versions)')
    add('')

    # ---- part 1
    add('<a id="part-1"></a>')
    add('')
    add('## Part 1 - %s' % example['title'])
    add('')
    for p in example['intro']:
        add(md_text(p))
        add('')
    add('**You need:**')
    add('')
    for c in example['needs']:
        add('- ' + md_text(c))
    add('')
    for n, step in enumerate(example['steps'], 1):
        add('### Step %d - %s' % (n, step['title']))
        add('')
        for p in step.get('text', []):
            add(md_text(p))
            add('')
        f = step.get('file')
        if f:
            add('Create the file `%s`:' % f['name'])
            add('')
            add(md_code(f['content'], lang='yaml' if f['name'].endswith(('.yaml', '.yml')) else 'dockerfile'))
            add('')
        block = md_commands(step)
        if block:
            A.extend(block)
            add('')
        if step.get('expect'):
            add('**You should see:** ' + md_text(step['expect']))
            add('')
        if step.get('note'):
            add('> ' + md_text(step['note']))
            add('')
    add('### What you just learned')
    add('')
    for c in example['learned']:
        add('- ' + md_text(c))
    add('')

    # ---- part 2
    add('<a id="part-2"></a>')
    add('')
    add('## Part 2 - Area by area')
    add('')
    add('Every chapter has the same parts, in the same order. Read a chapter, type its commands, then try its questions in the quiz.')
    add('')
    for n, a in enumerate(areas, 1):
        add('<a id="%s"></a>' % a['id'])
        add('')
        add('### %d. %s' % (n, a['title']))
        add('')
        add('> **Picture it.** ' + md_text(a['picture']))
        add('')
        add('#### Background')
        add('')
        for p in a['background']:
            add(md_text(p))
            add('')
        if a.get('terms'):
            add('#### Words to know')
            add('')
            A.extend(md_table(['Word', 'Meaning'], [(md_text(t), md_text(m)) for t, m in a['terms']]))
            add('')
        add('#### The commands, by hand')
        add('')
        for g in a['commands']:
            add('**%s**' % md_text(g['title']))
            add('')
            if g.get('text'):
                add(md_text(g['text']))
                add('')
            A.extend(md_commands(g))
            add('')
        add('#### Your options: good and bad sides')
        add('')
        A.extend(md_table(['Option', 'Good', 'Not so good'],
                          [(md_text(o['name']), '<br>'.join(md_text(x) for x in o['pros']), '<br>'.join(md_text(x) for x in o['cons'])) for o in a['options']]))
        add('')
        add('#### Good habits')
        add('')
        for c in a['best']:
            add('- ' + md_text(c))
        add('')
        add('#### When it breaks: look, then fix')
        add('')
        for q in a['questions']:
            add('##### %s' % md_text(q['problem']))
            add('')
            add('**The situation.** ' + md_text(q['q']))
            add('')
            add('**The answer.** ' + md_text(sentence(q['options'][0])) + ' ' + md_text(q['why']))
            add('')
            add('**Look.**')
            add('')
            A.extend(md_steps(q['look']))
            add('**Fix.**')
            add('')
            A.extend(md_steps(q['fix']))
        add('#### The toolkit scripts for this area')
        add('')
        add('Each of these folders holds scripts that run the commands above for you, with checks, `--dry-run` and `--help`: ' +
            ', '.join('[`scripts/%s`](../scripts/%s/README.md)' % (c, c) for c in a['scripts']) + '.')
        add('')
        add('**Test yourself:** the quiz has %d questions on this area - [practise them](quiz.html#practice=%s).' % (len(a['questions']), a['id']))
        add('')

    # ---- part 3
    add('<a id="quick-tables"></a>')
    add('')
    add('## Part 3 - Quick tables')
    add('')
    add('### An error number, and where to look')
    add('')
    A.extend(md_table(['Answer', 'What it means', 'Chapter'], meta['status_codes']))
    add('')
    add('### A pod state, and where to look')
    add('')
    A.extend(md_table(['State', 'What it means', 'Chapter'], meta['pod_states']))
    add('')
    add('<a id="versions"></a>')
    add('')
    add('## Versions, and what was checked')
    add('')
    add('Only current versions are described: the ones the toolkit is pinned to (`config/versions.yaml`), as of %s. Older tools may name a flag differently.' % meta['checked'])
    add('')
    A.extend(md_table(['Tool', 'Version'], versions_rows(meta, versions)))
    add('')
    for c in meta['checked_how']:
        add('- ' + md_text(c))
    add('')
    return '\n'.join(A).rstrip('\n') + '\n'


# --------------------------------------------------------------------------- the tutorial page
H2 = 'mt-16 scroll-mt-4 font-ui text-3xl leading-tight font-extrabold tracking-tight sm:text-4xl'
H3 = 'mt-14 scroll-mt-4 font-ui text-2xl leading-snug font-extrabold sm:text-3xl'
H4 = 'mt-8 font-ui text-xl leading-snug font-bold'
P = 'prose-ink mt-3 max-w-prose'
UL = 'prose-ink mt-3 max-w-prose list-disc space-y-1 pl-6'
OL = 'prose-ink mt-3 list-decimal space-y-4 pl-6 marker:font-ui marker:font-bold'
TABLE = 'mt-3 w-full border-collapse bg-white text-base'
TH = 'border-b-2 border-ink py-2 pr-4 text-left align-bottom font-ui font-bold'
TD = 'prose-ink border-b border-rule py-2 pr-4 align-top'
LINK = 'underline decoration-2 underline-offset-4 hover:text-pen'


def h_code(cmd, label=None, only=None):
    """A command block: the label above it (when there is one), the text on a board, Copy beside it.
    only='docker' or 'podman' hides the block when the other tool is chosen."""
    hide = ''
    if only == 'docker':
        hide = ' in-data-[tool=podman]:hidden'
    elif only == 'podman':
        hide = ' in-data-[tool=docker]:hidden'
    lab = '<p class="font-ui text-sm font-semibold text-faint" data-label>%s</p>' % html.escape(label) if label else ''
    return ('<div class="mt-2%s">%s<div class="chalkboard flex items-start"><pre class="min-w-0 flex-1 p-3"><code>%s</code></pre>'
            '<button type="button" data-copy class="m-2 shrink-0 border border-chalkdim px-2 py-0.5 font-ui text-xs font-semibold text-chalk hover:bg-boardedge focus-visible:outline-2 focus-visible:outline-chalkyellow print:hidden">Copy</button></div></div>'
            % (hide, lab, html.escape(clean_cmd(cmd), quote=False)))


def h_commands(step):
    cmd, podman = step.get('cmd'), step.get('podman')
    if cmd and podman:
        return h_code(cmd, 'With Docker', 'docker') + h_code(podman, 'With Podman', 'podman')
    if cmd:
        return h_code(cmd)
    return ''


def h_steps(steps):
    return '<ol class="%s">%s</ol>' % (OL, ''.join('<li><div class="max-w-prose">%s</div>%s</li>' % (inline_html(s['text']), h_commands(s)) for s in steps))


def h_table(head, rows):
    out = ['<div class="overflow-x-auto"><table class="%s"><thead><tr>' % TABLE]
    out += ['<th scope="col" class="%s">%s</th>' % (TH, html.escape(c)) for c in head]
    out.append('</tr></thead><tbody>')
    for r in rows:
        out.append('<tr>' + ''.join('<td class="%s">%s</td>' % (TD, c) for c in r) + '</tr>')
    out.append('</tbody></table></div>')
    return ''.join(out)


def build_tutorial(meta, example, areas, versions, css):
    total = sum(len(a['questions']) for a in areas)
    B = []
    add = B.append

    for p in meta['intro']:
        add('<p class="%s">%s</p>' % (P, inline_html(p)))
    add('<p class="prose-ink mt-4 max-w-prose border-2 border-ink bg-white p-4">The <a href="quiz.html"><strong>quiz</strong></a> has %d questions. Each has a hint with the commands, your score is kept in your browser, and from %d%% right you get a certificate to print or download.</p>' % (total, meta['pass_percent']))
    add('<h2 class="%s" id="how-to-read">How to read this</h2>' % H2)
    add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in meta['conventions'])))
    add('<h2 class="%s" id="how-to-learn">How to learn from it</h2>' % H2)
    add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in meta['how_to_learn'])))

    # ---- part 1
    add('<h2 class="%s" id="%s">Part 1: %s</h2>' % (H2, example['id'], html.escape(example['title'])))
    for p in example['intro']:
        add('<p class="%s">%s</p>' % (P, inline_html(p)))
    add('<h3 class="%s">You need</h3>' % H4)
    add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in example['needs'])))
    for n, step in enumerate(example['steps'], 1):
        add('<section class="mt-10 scroll-mt-4" id="step-%d"><h3 class="font-ui text-2xl leading-snug font-extrabold"><span class="text-pen tabular-nums">Step %d.</span> %s</h3>' % (n, n, html.escape(step['title'])))
        for p in step.get('text', []):
            add('<p class="%s">%s</p>' % (P, inline_html(p)))
        f = step.get('file')
        if f:
            add('<p class="%s">Create the file <code>%s</code>:</p>' % (P, html.escape(f['name'])))
            add(h_code(f['content']))
        add(h_commands(step))
        if step.get('expect'):
            add('<p class="prose-ink mt-3 max-w-prose border-l-8 border-tick bg-tickpale p-3"><strong>You should see:</strong> %s</p>' % inline_html(step['expect']))
        if step.get('note'):
            add('<p class="prose-ink mt-3 max-w-prose border-l-8 border-noteedge bg-note p-3">%s</p>' % inline_html(step['note']))
        add('</section>')
    add('<h3 class="%s">What you just learned</h3>' % H4)
    add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in example['learned'])))

    # ---- part 2
    add('<h2 class="%s" id="areas">Part 2: area by area</h2>' % H2)
    add('<p class="%s">Every chapter has the same parts, in the same order. Read a chapter, type its commands, then try its questions.</p>' % P)
    for n, a in enumerate(areas, 1):
        add('<section id="%s" class="scroll-mt-4">' % a['id'])
        add('<h3 class="%s"><span class="text-pen tabular-nums">%d.</span> %s</h3>' % (H3, n, html.escape(a['title'])))
        add('<p class="prose-ink mt-4 max-w-prose border-l-8 border-noteedge bg-note p-4"><strong>Picture it.</strong> %s</p>' % inline_html(a['picture']))
        add('<h4 class="%s">Background</h4>' % H4)
        for p in a['background']:
            add('<p class="%s">%s</p>' % (P, inline_html(p)))
        if a.get('terms'):
            add('<h4 class="%s">Words to know</h4>' % H4)
            add('<dl class="prose-ink mt-3 max-w-prose">%s</dl>' % ''.join(
                '<div class="border-b border-rule py-2 sm:grid sm:grid-cols-[14rem_1fr] sm:gap-4"><dt class="font-ui font-bold">%s</dt><dd>%s</dd></div>' % (inline_html(t), inline_html(m)) for t, m in a['terms']))
        add('<h4 class="%s">The commands, by hand</h4>' % H4)
        for g in a['commands']:
            add('<div class="mt-5"><p class="font-ui text-lg font-bold">%s</p>' % inline_html(g['title']))
            if g.get('text'):
                add('<p class="prose-ink mt-1 max-w-prose text-base">%s</p>' % inline_html(g['text']))
            add(h_commands(g))
            add('</div>')
        add('<h4 class="%s">Your options: good and bad sides</h4>' % H4)
        add(h_table(['Option', 'Good', 'Not so good'], [
            ('<strong>%s</strong>' % inline_html(o['name']),
             '<ul class="list-disc space-y-1 pl-5">%s</ul>' % ''.join('<li>%s</li>' % inline_html(x) for x in o['pros']),
             '<ul class="list-disc space-y-1 pl-5">%s</ul>' % ''.join('<li>%s</li>' % inline_html(x) for x in o['cons'])) for o in a['options']]))
        add('<h4 class="%s">Good habits</h4>' % H4)
        add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in a['best'])))
        add('<h4 class="%s">When it breaks: look, then fix</h4>' % H4)
        for q in a['questions']:
            add('<article id="%s" class="mt-5 scroll-mt-4 border-2 border-ink bg-white p-4 target:border-pen">' % q['id'])
            add('<h5 class="prose-ink font-ui text-lg leading-snug font-bold">%s</h5>' % inline_html(q['problem']))
            add('<p class="%s"><strong>The situation.</strong> %s</p>' % (P, inline_html(q['q'])))
            add('<p class="%s"><strong>The answer.</strong> %s %s</p>' % (P, inline_html(sentence(q['options'][0])), inline_html(q['why'])))
            add('<p class="mt-4 font-ui font-bold">Look</p>')
            add(h_steps(q['look']))
            add('<p class="mt-4 font-ui font-bold">Fix</p>')
            add(h_steps(q['fix']))
            add('</article>')
        add('<p class="prose-ink mt-6 max-w-prose text-base"><strong>The toolkit scripts for this area</strong> run these commands for you, with checks, <code>--dry-run</code> and <code>--help</code>: %s.</p>' %
            ', '.join('<a href="../scripts/%s/README.md"><code>scripts/%s</code></a>' % (c, c) for c in a['scripts']))
        add('<p class="mt-4 print:hidden"><a class="inline-flex items-center justify-center border-2 border-ink bg-ink px-4 py-2 font-ui text-base leading-tight font-semibold text-white hover:bg-board focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-pen" href="quiz.html#practice=%s">Practise the %d questions of this chapter</a></p>' % (a['id'], len(a['questions'])))
        add('</section>')

    # ---- part 3
    add('<h2 class="%s" id="quick-tables">Part 3: quick tables</h2>' % H2)
    add('<h3 class="%s">An error number, and where to look</h3>' % H4)
    add(h_table(['Answer', 'What it means', 'Chapter'], [(html.escape(a), html.escape(b), html.escape(c)) for a, b, c in meta['status_codes']]))
    add('<h3 class="%s">A pod state, and where to look</h3>' % H4)
    add(h_table(['State', 'What it means', 'Chapter'], [(html.escape(a), html.escape(b), html.escape(c)) for a, b, c in meta['pod_states']]))
    add('<h2 class="%s" id="versions">Versions, and what was checked</h2>' % H2)
    add('<p class="%s">Only current versions are described: the ones the toolkit is pinned to (<code>config/versions.yaml</code>), as of %s. Older tools may name a flag differently.</p>' % (P, html.escape(meta['checked'])))
    add('<div class="max-w-md">' + h_table(['Tool', 'Version'], [(html.escape(a), html.escape(b)) for a, b in versions_rows(meta, versions)]) + '</div>')
    add('<ul class="%s">%s</ul>' % (UL, ''.join('<li>%s</li>' % inline_html(c) for c in meta['checked_how'])))

    nav = ['<ul class="mt-4 space-y-1.5">',
           '<li><a class="hover:text-pen hover:underline" href="#how-to-read">How to read this</a></li>',
           '<li><a class="font-semibold hover:text-pen hover:underline" href="#%s">Part 1: one example</a></li>' % example['id'],
           '<li class="pt-2 font-semibold">Part 2: area by area</li>']
    for n, a in enumerate(areas, 1):
        nav.append('<li class="grid grid-cols-[1.6rem_1fr]"><span class="text-faint tabular-nums">%d.</span><a class="hover:text-pen hover:underline" href="#%s">%s</a></li>' % (n, a['id'], html.escape(a['title'])))
    nav.append('<li class="pt-2"><a class="font-semibold hover:text-pen hover:underline" href="#quick-tables">Part 3: quick tables</a></li>')
    nav.append('<li><a class="hover:text-pen hover:underline" href="#versions">Versions, and what was checked</a></li>')
    nav.append('</ul>')

    page = read_text(os.path.join(SRC, 'tutorial.template.html'))
    return fill(page, {
        '/*@@CSS@@*/': css,
        '@@NAV@@': '\n'.join(nav),
        '@@BODY@@': '\n'.join(B),
        '@@SUBTITLE@@': html.escape(meta['subtitle']),
        '@@VERSION@@': html.escape(toolkit_version(versions)),
        '@@CHECKED@@': html.escape(meta['checked']),
    })


# --------------------------------------------------------------------------- the quiz page
def quiz_steps(steps):
    out = []
    for s in steps:
        d = {'t': inline_html(s['text'])}
        if s.get('cmd'):
            d['c'] = clean_cmd(s['cmd'])
        if s.get('podman'):
            d['p'] = clean_cmd(s['podman'])
        out.append(d)
    return out


def build_quiz(meta, areas, versions, css):
    data = {
        'pass': meta['pass_percent'],
        'perAreaShort': PER_AREA_SHORT,
        'areas': [{'id': a['id'], 'title': a['title'], 'short': a['short'], 'n': len(a['questions'])} for a in areas],
        'questions': [],
    }
    for a in areas:
        for q in a['questions']:
            data['questions'].append({
                'id': q['id'], 'area': a['id'],
                'p': inline_html(q['problem']),
                'q': inline_html(q['q']),
                'o': [inline_html(o) for o in q['options']],
                'a': 0,
                'why': inline_html(q['why']),
                'look': quiz_steps(q['look']),
                'fix': quiz_steps(q['fix']),
            })
    blob = json.dumps(data, ensure_ascii=True, separators=(',', ':')).replace('</', '<\\/')
    page = read_text(os.path.join(SRC, 'quiz.template.html'))
    return fill(page, {
        '/*@@CSS@@*/': css,
        '@@DATA@@': blob,
        '@@COUNT@@': str(len(data['questions'])),
        '@@VERSION@@': html.escape(toolkit_version(versions)),
    })


# --------------------------------------------------------------------------- files
def read_text(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read()


def fill(page, values):
    for key, value in values.items():
        if key not in page:
            raise SystemExit('build-learn: the template has no place for %s' % key)
        page = page.replace(key, value)
    left = re.findall(r'@@[A-Z]+@@', page)
    if left:
        raise SystemExit('build-learn: the template has places nobody filled: %s' % ', '.join(sorted(set(left))))
    return page


def used_classes(page):
    """Every class a page uses: class="..." in the HTML, and the class lists inside the strings of its script."""
    found = set()
    scripts = []

    def take(m):
        if 'application/json' not in m.group(1):
            scripts.append(m.group(2))
        return ''

    markup = re.sub(r'<script([^>]*)>(.*?)</script>', take, page, flags=re.S)
    markup = re.sub(r'<style>.*?</style>', '', markup, flags=re.S)
    for m in re.finditer(r'class="([^"]*)"', markup):
        found.update(m.group(1).split())
    word = re.compile(r'^-?[a-z0-9!\[\]/:.%_=-]+$')
    hint = re.compile(r'(^|\s)(font-|text-|bg-|border|inline-flex|underline|opacity-|hover:|print:|sm:)')
    for js in scripts:
        for m in re.finditer(r"'((?:[^'\\\n]|\\.)*)'", js):
            literal = m.group(1)
            for c in re.finditer(r'class="([^"]*)', literal):
                found.update(c.group(1).split())
            rest = re.sub(r'class="[^"]*"?', ' ', literal)
            parts = rest.split()
            if parts and all(word.match(p) for p in parts) and hint.search(rest):
                found.update(parts)
    return {c for c in found if c and not c.startswith('@@')}


def css_classes(css):
    names = set()
    for m in re.finditer(r'\.((?:\\.|[A-Za-z0-9_-])+)', css):
        names.add(re.sub(r'\\(.)', r'\1', m.group(1)))
    return names


def compile_css(tailwind_dir, pages):
    """Run the Tailwind CLI that is installed in tailwind_dir. Nothing is installed here."""
    exe = os.path.join(tailwind_dir, 'node_modules', '.bin', 'tailwindcss.cmd' if os.name == 'nt' else 'tailwindcss')
    if not os.path.isfile(exe):
        raise SystemExit('build-learn: %s not found.\nIn that folder run:  npm install tailwindcss@%s @tailwindcss/cli@%s' % (exe, TAILWIND_VERSION, TAILWIND_VERSION))
    work = os.path.join(tailwind_dir, '.tk-learn-build')
    shutil.rmtree(work, ignore_errors=True)
    os.makedirs(os.path.join(work, 'build'))
    try:
        shutil.copy(os.path.join(SRC, 'tailwind.input.css'), os.path.join(work, 'tailwind.input.css'))
        for name, page in pages.items():
            with open(os.path.join(work, 'build', name + '.html'), 'w', encoding='utf-8', newline='\n') as fh:
                fh.write(page)
        r = subprocess.run([exe, '-i', os.path.join(work, 'tailwind.input.css'), '-o', os.path.join(work, 'tailwind.css'), '--minify'],
                           capture_output=True, text=True, cwd=tailwind_dir)
        if r.returncode != 0:
            raise SystemExit('build-learn: the Tailwind CLI failed:\n' + r.stdout + r.stderr)
        css = read_text(os.path.join(work, 'tailwind.css')).strip()
    finally:
        shutil.rmtree(work, ignore_errors=True)
    with open(CSS_FILE, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(css + '\n')
    return css


def main():
    ap = argparse.ArgumentParser(description='Build learn/TUTORIAL.md, learn/tutorial.html and learn/quiz.html from learn/content.')
    ap.add_argument('--check', action='store_true', help='write nothing; fail when a file is out of date or a check fails')
    ap.add_argument('--verify-tools', action='store_true', help='compare kubectl, helm and docker lines with the built-in help of the installed tools')
    ap.add_argument('--tailwind-dir', metavar='DIR', help='compile the styles again with the Tailwind CLI installed in DIR')
    args = ap.parse_args()

    meta, example, areas, versions = load()
    errors = validate(meta, example, areas)
    if errors:
        print('build-learn: the content has %d problem(s):' % len(errors), file=sys.stderr)
        for e in errors:
            print('  - ' + e, file=sys.stderr)
        return 1

    if args.tailwind_dir:
        if args.check:
            raise SystemExit('build-learn: --check and --tailwind-dir do not go together')
        bare = {'tutorial': build_tutorial(meta, example, areas, versions, ''), 'quiz': build_quiz(meta, areas, versions, '')}
        css = compile_css(os.path.abspath(args.tailwind_dir), bare)
        print('Compiled learn/src/tailwind.css (%d bytes) with Tailwind CSS %s.' % (len(css), TAILWIND_VERSION))
    elif os.path.isfile(CSS_FILE):
        css = read_text(CSS_FILE).strip()
    else:
        raise SystemExit('build-learn: learn/src/tailwind.css is missing. Compile it with --tailwind-dir DIR (see --help).')

    result = {
        'md': build_markdown(meta, example, areas, versions),
        'tutorial': build_tutorial(meta, example, areas, versions, css),
        'quiz': build_quiz(meta, areas, versions, css),
    }

    have = css_classes(css)
    missing = set()
    for name in ('tutorial', 'quiz'):
        missing |= {c for c in used_classes(result[name]) if c not in have}
    if missing:
        print('build-learn: the compiled styles lack %d class(es) the pages use: %s' % (len(missing), ', '.join(sorted(missing))), file=sys.stderr)
        print('  Compile the styles again: python3 tools/build-learn.py --tailwind-dir DIR', file=sys.stderr)
        return 1
    for name in ('tutorial', 'quiz'):
        outside = sorted(set(re.findall(r'(?:src|href)="(https?://[^"]+)"', result[name])) | set(re.findall(r'@import\s+url\(|url\((https?:[^)]+)\)', result[name])) - {''})
        if outside:
            print('build-learn: %s would load something from the network: %s' % (name, ', '.join(outside)), file=sys.stderr)
            return 1

    if args.verify_tools:
        verrors, checked, absent = verify_tools(example, areas)
        for tool in absent:
            print('NOT CHECKED: %s is not installed; its commands were not compared with its help.' % tool)
        if verrors:
            print('build-learn: %d command(s) do not match the installed tools:' % len(verrors), file=sys.stderr)
            for e in verrors:
                print('  - ' + e, file=sys.stderr)
            return 1
        if checked:
            print('OK: %d command lines of %s match the help of the installed tools (sub-commands and flags).'
                  % (checked, ', '.join(t for t in VERIFIED_TOOLS if t not in absent)))

    total = sum(len(a['questions']) for a in areas)
    words, sentences, long_words = reading_stats(meta, example, areas)
    longest, nq = option_balance(areas)
    stale = []
    for name, path in OUT.items():
        old = read_text(path) if os.path.isfile(path) else None
        if old != result[name]:
            stale.append(os.path.relpath(path, ROOT))
            if not args.check:
                with open(path, 'w', encoding='utf-8', newline='\n') as fh:
                    fh.write(result[name])
    if args.check and stale:
        print('build-learn: out of date: %s\n  Run: python3 tools/build-learn.py' % ', '.join(stale), file=sys.stderr)
        return 1
    print('%s: %d chapters, %d questions, %d steps in the worked example; average sentence %.1f words, %d%% long words; right answer clearly the longest in %d of %d questions.'
          % ('OK' if args.check else 'Wrote learn/TUTORIAL.md, learn/tutorial.html, learn/quiz.html', len(areas), total, len(example['steps']),
             words / max(sentences, 1), round(100 * long_words / max(words, 1)), longest, nq))
    return 0


if __name__ == '__main__':
    sys.exit(main())
