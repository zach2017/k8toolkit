"""Task-step language: tokenizer, parser and the Bash / PowerShell emitters.

A task body in the registry is written once, in a small platform-neutral
language, and translated into Bash and PowerShell. Every verb maps to a library
function with the same meaning in lib/bash and lib/powershell, which is how
the two implementations stay in step.

    VERB word word ...          call a library verb
    if COND / elif COND / else / end
    set NAME = WORD             default NAME = WORD
    let NAME = PROBE...         capture output, stop on failure (let? = tolerate)
    each OPT ... end            loop over a repeatable option (${_}, ${_k}, ${_v})
    sh: <bash line>             ps: <powershell line>      (platform specific)

Words: ${option}  ${CFG.KEY}  ${VER.component.field}  ${NS} ${CTX} ${ROOT}
       @block        named text block (go-template, manifest, JSON body)
       [--x=${x}]    included only when every option inside has a value
       ?flag:WORD    included when the option is set     ?!flag:WORD when not
       *multi:WORD   one WORD per item of a repeatable option (${_})
       @@            the positional arguments given after "--"
"""
import re

SAFE_BARE = re.compile(r'^[A-Za-z0-9_./:=@%+-]+$')
OPT_NAME = re.compile(r'^[a-z][a-z0-9-]*$')
VERB_ALIASES = {'run': 'run-cmd'}


class DslError(Exception):
    pass


class Word:
    """One argument. parts = list of ('lit', text) | ('var', name)."""
    def __init__(self, parts, kind='normal', opt=None, neg=False, block=None):
        self.parts, self.kind, self.opt, self.neg, self.block = parts, kind, opt, neg, block

    def vars(self):
        return [p[1] for p in self.parts if p[0] == 'var']

    def literal(self):
        return ''.join(p[1] for p in self.parts) if all(p[0] == 'lit' for p in self.parts) else None


def split_interp(text):
    parts, pos = [], 0
    for m in re.finditer(r'\$\{([A-Za-z_][A-Za-z0-9_.-]*)\}', text):
        if m.start() > pos:
            parts.append(('lit', text[pos:m.start()]))
        parts.append(('var', m.group(1)))
        pos = m.end()
    if pos < len(text):
        parts.append(('lit', text[pos:]))
    return parts or [('lit', '')]


def raw_words(line):
    """Split a line into (text, started_with_quote) pairs, shell style."""
    words, i, n = [], 0, len(line)
    while i < n:
        while i < n and line[i] in ' \t':
            i += 1
        if i >= n:
            break
        buf, quoted_start, first = [], False, True
        while i < n and line[i] not in ' \t':
            c = line[i]
            if c in '\'"':
                if first:
                    quoted_start = True
                j = line.find(c, i + 1)
                if j < 0:
                    raise DslError('unterminated quote in: ' + line)
                buf.append(line[i + 1:j])
                i = j + 1
            else:
                buf.append(c)
                i += 1
            first = False
        words.append((''.join(buf), quoted_start))
    return words


def make_word(text, quoted_start):
    if not quoted_start:
        if text == '@@':
            return Word([], kind='positional')
        m = re.match(r'^@([A-Za-z0-9_-]+)$', text)
        if m:
            return Word([], kind='block', block=m.group(1))
        m = re.match(r'^\?(!?)([a-z][a-z0-9-]*):(.*)$', text, re.S)
        if m:
            return Word(split_interp(m.group(3)), kind='flag', opt=m.group(2), neg=bool(m.group(1)))
        m = re.match(r'^\*([a-z][a-z0-9-]*):(.*)$', text, re.S)
        if m:
            return Word(split_interp(m.group(2)), kind='multi', opt=m.group(1))
        if text.startswith('[') and text.endswith(']') and '${' in text:
            return Word(split_interp(text[1:-1]), kind='cond')
    return Word(split_interp(text))


def words_of(line):
    return [make_word(t, q) for t, q in raw_words(line)]


class Stmt:
    def __init__(self, kind, **kw):
        self.kind = kind
        self.__dict__.update(kw)


def parse(body):
    """Parse a body into a list of statements (flat, with if/else/end markers)."""
    stmts, depth = [], 0
    for raw in body.splitlines():
        line = raw.strip()
        if not line or line.startswith('#'):
            continue
        if line.startswith('sh:'):
            stmts.append(Stmt('sh', text=raw.strip()[3:].strip()))
            continue
        if line.startswith('ps:'):
            stmts.append(Stmt('ps', text=raw.strip()[3:].strip()))
            continue
        head = line.split(None, 1)[0]
        rest = line[len(head):].strip()
        if head in ('if', 'elif'):
            if head == 'if':
                depth += 1
            stmts.append(Stmt(head, cond=parse_cond(rest)))
        elif head == 'else':
            stmts.append(Stmt('else'))
        elif head == 'end':
            depth -= 1
            if depth < 0:
                raise DslError('"end" without "if" or "each"')
            stmts.append(Stmt('end'))
        elif head == 'each':
            depth += 1
            stmts.append(Stmt('each', opt=rest.strip()))
        elif head in ('set', 'default'):
            m = re.match(r'^([a-z][a-z0-9-]*)\s*=\s*(.*)$', rest, re.S)
            if not m:
                raise DslError('bad %s statement: %s' % (head, line))
            ws = words_of(m.group(2))
            if len(ws) != 1:
                raise DslError('%s needs exactly one value (quote it): %s' % (head, line))
            stmts.append(Stmt(head, name=m.group(1), word=ws[0]))
        elif head in ('let', 'let?'):
            m = re.match(r'^([a-z][a-z0-9-]*)\s*=\s*(.*)$', rest, re.S)
            if not m:
                raise DslError('bad let statement: ' + line)
            stmts.append(Stmt('let', name=m.group(1), words=words_of(m.group(2)), tolerant=(head == 'let?')))
        else:
            stmts.append(Stmt('call', verb=head, words=words_of(rest)))
    if depth != 0:
        raise DslError('missing "end"')
    return stmts


def parse_cond(text):
    for joiner in (' and ', ' or '):
        if joiner in text and not text.lstrip('!').startswith('ok '):
            return ('join', joiner.strip(), [parse_cond(t) for t in text.split(joiner)])
    neg = False
    t = text.strip()
    if t.startswith('!'):
        neg, t = True, t[1:].strip()
    if t.startswith('ok '):
        return ('ok', neg, words_of(t[3:]))
    m = re.match(r'^(\S+)\s*(==|!=)\s*(.*)$', t)
    if m:
        ws = words_of(m.group(3))
        if len(ws) != 1:
            raise DslError('comparison needs one value: ' + text)
        return ('cmp', m.group(1), m.group(2) == '==', ws[0])
    return ('set', neg, t)


# --------------------------------------------------------------------------- Bash
def sh_var(name):
    if name == '_':
        return '${_i}'
    if name in ('_k', '_v'):
        return '${%s}' % name
    if name == 'RC':
        return '${TK_RC}'
    if OPT_NAME.match(name):
        return '${OPT_%s}' % name.upper().replace('-', '_')
    return "$(tk_value '%s')" % name


def sh_lit_dq(text):
    return text.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$').replace('`', '\\`')


def sh_word(w):
    if w.kind == 'block':
        return '"${TPL_%s}"' % w.block.replace('-', '_')
    lit = w.literal()
    if lit is not None:
        if lit != '' and SAFE_BARE.match(lit):
            return lit
        return "'" + lit.replace("'", "'\\''") + "'"
    return '"' + ''.join(sh_lit_dq(p[1]) if p[0] == 'lit' else sh_var(p[1]) for p in w.parts) + '"'


def sh_set_test(name, positive=True):
    if OPT_NAME.match(name) or name in ('_', '_k', '_v', 'RC'):
        ref = sh_var(name)
    else:
        ref = sh_var(name)
    return '[ %s "%s" ]' % ('-n' if positive else '-z', ref)


def sh_cond(c):
    if c[0] == 'join':
        op = ' && ' if c[1] == 'and' else ' || '
        return op.join(sh_cond(x) for x in c[2])
    if c[0] == 'ok':
        return ('! ' if c[1] else '') + 'tk_ok ' + ' '.join(sh_word(w) for w in c[2])
    if c[0] == 'cmp':
        return '[ "%s" %s %s ]' % (sh_var(c[1]), '=' if c[2] else '!=', sh_word(c[3]))
    return sh_set_test(c[2], positive=not c[1])


def sh_fn(verb):
    return 'tk_' + VERB_ALIASES.get(verb, verb).replace('-', '_')


def sh_call(fn, words, ind):
    out = []
    if all(w.kind in ('normal', 'block') for w in words):
        out.append(ind + ' '.join([fn] + [sh_word(w) for w in words]))
        return out
    first = []
    i = 0
    while i < len(words) and words[i].kind in ('normal', 'block'):
        first.append(sh_word(words[i]))
        i += 1
    out.append(ind + 'a=(' + ' '.join(first) + ')')
    for w in words[i:]:
        if w.kind in ('normal', 'block'):
            out.append(ind + 'a+=(%s)' % sh_word(w))
        elif w.kind == 'positional':
            out.append(ind + 'a+=("${TK_POSITIONAL[@]}")')
        elif w.kind == 'cond':
            tests = ' && '.join(sh_set_test(v) for v in w.vars() if OPT_NAME.match(v)) or 'true'
            out.append(ind + '%s && a+=(%s)' % (tests, sh_word(Word(w.parts))))
        elif w.kind == 'flag':
            out.append(ind + '%s && a+=(%s)' % (sh_set_test(w.opt, positive=not w.neg), sh_word(Word(w.parts))))
        elif w.kind == 'multi':
            out.append(ind + 'while IFS= read -r _i; do [ -n "$_i" ] && a+=(%s); done < <(tk_items "%s")'
                       % (sh_word(Word(w.parts)), sh_var(w.opt)))
    out.append(ind + fn + ' "${a[@]}"')
    return out


def emit_bash(stmts):
    out, ind, stack = [], '  ', []
    for s in stmts:
        if s.kind == 'sh':
            out.append(ind + s.text)
        elif s.kind == 'ps':
            continue
        elif s.kind == 'if':
            out.append(ind + 'if %s; then' % sh_cond(s.cond))
            stack.append('if'); ind += '  '
        elif s.kind == 'elif':
            ind = ind[:-2]
            out.append(ind + 'elif %s; then' % sh_cond(s.cond))
            ind += '  '
        elif s.kind == 'else':
            ind = ind[:-2]
            out.append(ind + 'else')
            ind += '  '
        elif s.kind == 'each':
            out.append(ind + 'while IFS= read -r _i; do')
            out.append(ind + '  [ -z "$_i" ] && continue')
            out.append(ind + '  _k="${_i%%=*}"; _v="${_i#*=}"')
            stack.append(('each', s.opt)); ind += '  '
        elif s.kind == 'end':
            top = stack.pop()
            ind = ind[:-2]
            if top == 'if':
                out.append(ind + 'fi')
            else:
                out.append(ind + 'done < <(tk_items "%s")' % sh_var(top[1]))
        elif s.kind == 'set':
            out.append(ind + '%s=%s' % (sh_var(s.name)[2:-1], sh_word(s.word)))
        elif s.kind == 'default':
            out.append(ind + '[ -z "%s" ] && %s=%s' % (sh_var(s.name), sh_var(s.name)[2:-1], sh_word(s.word)))
        elif s.kind == 'let':
            fn = 'tk_get_try' if s.tolerant else 'tk_get'
            call = ' '.join([fn] + [sh_word(w) for w in s.words])
            out.append(ind + '%s="$(%s)"%s' % (sh_var(s.name)[2:-1], call, '' if s.tolerant else ' || exit $?'))
        elif s.kind == 'call':
            out.extend(sh_call(sh_fn(s.verb), s.words, ind))
    return out


# --------------------------------------------------------------------- PowerShell
def ps_var(name):
    if name == '_':
        return '$($i)'
    if name == '_k':
        return '$($ik)'
    if name == '_v':
        return '$($iv)'
    if name == 'RC':
        return '$($global:TkS.Rc)'
    if OPT_NAME.match(name):
        return "$($Opt['%s'])" % name
    return "$(Get-TkVal '%s')" % name


def ps_lit_dq(text):
    return text.replace('`', '``').replace('"', '`"').replace('$', '`$')


def ps_word(w):
    if w.kind == 'block':
        return '$Tpl_%s' % w.block.replace('-', '_')
    lit = w.literal()
    if lit is not None:
        return "'" + lit.replace("'", "''") + "'"
    return '"' + ''.join(ps_lit_dq(p[1]) if p[0] == 'lit' else ps_var(p[1]) for p in w.parts) + '"'


def ps_truth(name, positive=True):
    if name == '_':
        ref = '$i'
    elif OPT_NAME.match(name):
        ref = "$Opt['%s']" % name
    else:
        ref = "(Get-TkVal '%s')" % name
    return ref if positive else '-not ' + ref


def ps_cond(c):
    if c[0] == 'join':
        op = ' -and ' if c[1] == 'and' else ' -or '
        return op.join('(' + ps_cond(x) + ')' for x in c[2])
    if c[0] == 'ok':
        return ('-not ' if c[1] else '') + '(Test-TkOk @(%s))' % ', '.join(ps_word(w) for w in c[2])
    if c[0] == 'cmp':
        return '"%s" %s %s' % (ps_var(c[1]), '-ceq' if c[2] else '-cne', ps_word(c[3]))
    return ps_truth(c[2], positive=not c[1])


def ps_fn(verb):
    name = VERB_ALIASES.get(verb, verb)
    return 'Invoke-Tk' + ''.join(p[:1].upper() + p[1:] for p in name.split('-'))


def ps_call(fn, words, ind):
    out = []
    if all(w.kind in ('normal', 'block') for w in words):
        out.append(ind + '%s @(%s)' % (fn, ', '.join(ps_word(w) for w in words)))
        return out
    first, i = [], 0
    while i < len(words) and words[i].kind in ('normal', 'block'):
        first.append(ps_word(words[i]))
        i += 1
    out.append(ind + '$a = @(%s)' % ', '.join(first))
    for w in words[i:]:
        if w.kind in ('normal', 'block'):
            out.append(ind + '$a += %s' % ps_word(w))
        elif w.kind == 'positional':
            out.append(ind + '$a += @($global:TkS.Positional)')
        elif w.kind == 'cond':
            tests = ' -and '.join(ps_truth(v) for v in w.vars() if OPT_NAME.match(v)) or '$true'
            out.append(ind + 'if (%s) { $a += %s }' % (tests, ps_word(Word(w.parts))))
        elif w.kind == 'flag':
            out.append(ind + 'if (%s) { $a += %s }' % (ps_truth(w.opt, positive=not w.neg), ps_word(Word(w.parts))))
        elif w.kind == 'multi':
            out.append(ind + "foreach ($i in (Get-TkItems $Opt['%s'])) { $a += %s }" % (w.opt, ps_word(Word(w.parts))))
    out.append(ind + fn + ' $a')
    return out


def emit_ps(stmts):
    out, ind, stack = [], '    ', []
    for s in stmts:
        if s.kind == 'ps':
            out.append(ind + s.text)
        elif s.kind == 'sh':
            continue
        elif s.kind == 'if':
            out.append(ind + 'if (%s) {' % ps_cond(s.cond))
            stack.append('if'); ind += '    '
        elif s.kind == 'elif':
            ind = ind[:-4]
            out.append(ind + '} elseif (%s) {' % ps_cond(s.cond))
            ind += '    '
        elif s.kind == 'else':
            ind = ind[:-4]
            out.append(ind + '} else {')
            ind += '    '
        elif s.kind == 'each':
            out.append(ind + "foreach ($i in (Get-TkItems $Opt['%s'])) {" % s.opt)
            out.append(ind + "    $ik = $i; $iv = $i; $eq = $i.IndexOf('='); if ($eq -ge 0) { $ik = $i.Substring(0, $eq); $iv = $i.Substring($eq + 1) }")
            stack.append('each'); ind += '    '
        elif s.kind == 'end':
            stack.pop()
            ind = ind[:-4]
            out.append(ind + '}')
        elif s.kind == 'set':
            out.append(ind + "$Opt['%s'] = %s" % (s.name, ps_word(s.word)))
        elif s.kind == 'default':
            out.append(ind + "if (-not $Opt['%s']) { $Opt['%s'] = %s }" % (s.name, s.name, ps_word(s.word)))
        elif s.kind == 'let':
            fn = 'Get-TkValueTry' if s.tolerant else 'Get-TkValue'
            out.append(ind + "$Opt['%s'] = %s @(%s)" % (s.name, fn, ', '.join(ps_word(w) for w in s.words)))
        elif s.kind == 'call':
            out.extend(ps_call(ps_fn(s.verb), s.words, ind))
    return out


# ----------------------------------------------------------------------- Analysis
KUBE_VERBS = {'k', 'kn', 'kstream', 'knstream', 'klong', 'knlong', 'k-try', 'kn-try', 'list', 'clist',
              'mutate', 'cmutate', 'destroy', 'cdestroy', 'mutate-preview', 'cmutate-preview',
              'destroy-preview', 'cdestroy-preview', 'apply', 'capply', 'delete-rendered',
              'cdelete-rendered', 'wait', 'cwait', 'rollout-wait', 'report', 'helm', 'helm-try',
              'helm-install', 'helm-component', 'helm-uninstall', 'istioctl', 'steps-begin', 'banner',
              'ensure', 'censure', 'logs', 'logs-export', 'kdiff',
              'lane-start', 'lane-weights', 'lane-rollout', 'lane-remove', 'lane-promote'}
NS_VERBS = {'kn', 'knstream', 'knlong', 'kn-try', 'list', 'mutate', 'destroy', 'mutate-preview',
            'destroy-preview', 'apply', 'delete-rendered', 'wait', 'rollout-wait', 'ensure', 'logs', 'logs-export', 'kdiff',
            'lane-start', 'lane-weights', 'lane-rollout', 'lane-remove', 'lane-promote'}
CHANGE_VERBS = {'mutate', 'cmutate', 'mutate-preview', 'cmutate-preview', 'apply', 'capply', 'helm-install',
                'helm-component', 'exec', 'ensure', 'censure', 'kc-run', 'kc-secret', 'kc-file', 'pg-run',
                'pg-password', 'cert-ca', 'cert-leaf', 'p12-keystore', 'p12-truststore', 'secret-copy', 'pg-dump', 'pg-restore',
                'restore-run', 'rabbit-connection-secret',
                'images-set', 'lane-start', 'lane-weights', 'lane-rollout', 'lane-remove', 'lane-promote'}
PLATFORM_KUBE_VERBS = {'need-secret', 'kc-run', 'kc-secret', 'kc-file', 'pg-run', 'pg-password', 'secret-copy', 'pg-dump', 'pg-restore',
                       'backup-run', 'backup-helm', 'restore-run', 'rabbit-connection-secret'}
DESTROY_VERBS = {'destroy', 'cdestroy', 'destroy-preview', 'cdestroy-preview', 'delete-rendered',
                 'cdelete-rendered', 'helm-uninstall', 'confirm', 'confirm-name'}
STREAM_VERBS = {'kstream', 'knstream', 'stream'}
TABLE_VERBS = {'list', 'clist', 'table'}
REPORT_VERBS = {'report', 'lreport'}
TIMEOUT_VERBS = {'wait', 'cwait', 'rollout-wait', 'helm-install', 'helm-component', 'helm-uninstall', 'logs',
                 'lane-start', 'lane-remove', 'lane-promote'}
LOG_VERBS = {'logs', 'logs-export'}
LOG_ARGS = ['since', 'since-time', 'tail', 'previous', 'timestamps', 'container', 'all-containers',
            'search', 'exclude', 'severity', 'max-pods', 'no-mask']
PROBE_VERBS = {'check': 6, 'wcheck': 6, 'show': 1, 'evidence': 1, 'catalog': 0, 'table': 1, 'export-table': 2, 'save-to': 1, 'print': 0, 'print-masked': 0, 'print-redacted': 0, 'write-to': 1}
TOOLS = {'docker', 'kind', 'openssl', 'keytool', 'curl', 'jq', 'yq', 'git', 'java', 'mvn', 'az',
         'kubelogin', 'istioctl', 'helm', 'kubectl', 'python3', 'tar', 'zip', 'unzip'}


def analyze(stmts):
    """Collect what a body uses: verbs, probe kinds, blocks, option names, tools."""
    info = {'verbs': set(), 'probes': set(), 'blocks': [], 'opts': set(), 'tools': set(),
            'kubectl': [], 'raw': False}

    def see_words(ws):
        for w in ws:
            if w.kind == 'block' and w.block not in info['blocks']:
                info['blocks'].append(w.block)
            if w.opt:
                info['opts'].add(w.opt)
            for v in w.vars():
                if OPT_NAME.match(v):
                    info['opts'].add(v)

    def see_probe(ws):
        if not ws:
            return
        kind = ws[0].literal()
        info['probes'].add(kind)
        if kind == 'x' and len(ws) > 1 and ws[1].literal() in TOOLS:
            info['tools'].add(ws[1].literal())
        if kind == 'count':
            see_probe(ws[1:])
        if kind in ('last', 'first', 'grep', 'grepv', 'newer'):
            see_probe(ws[2:])
        if kind in ('catalog-count', 'witherr'):
            see_probe(ws[1:])
        if kind == 'join':
            lits = [w.literal() for w in ws]
            if '--' in lits:
                cut = lits.index('--')
                see_probe(ws[1:cut]); see_probe(ws[cut + 1:])
        if kind in ('k', 'kn', 'tpl', 'ctpl', 'ktpl', 'px'):
            info['tools'].add('kubectl')
        if kind == 'h':
            info['tools'].add('helm'); info['tools'].add('kubectl')
        if kind == 'az':
            info['tools'].add('az')

    def see_cond(c):
        if c[0] == 'join':
            for x in c[2]:
                see_cond(x)
        elif c[0] == 'ok':
            see_words(c[2]); see_probe(c[2])
        elif c[0] == 'cmp':
            if OPT_NAME.match(c[1]):
                info['opts'].add(c[1])
            see_words([c[3]])
        elif OPT_NAME.match(c[2]):
            info['opts'].add(c[2])

    for s in stmts:
        if s.kind in ('sh', 'ps'):
            info['raw'] = True
        elif s.kind in ('if', 'elif'):
            see_cond(s.cond)
        elif s.kind == 'each':
            info['opts'].add(s.opt)
        elif s.kind in ('set', 'default'):
            see_words([s.word])
        elif s.kind == 'let':
            see_words(s.words); see_probe(s.words)
        elif s.kind == 'call':
            info['verbs'].add(s.verb)
            see_words(s.words)
            if s.verb in PROBE_VERBS:
                see_probe(s.words[PROBE_VERBS[s.verb]:])
            if s.verb in ('run', 'try', 'stream', 'exec') and s.words and s.words[0].literal() in TOOLS:
                info['tools'].add(s.words[0].literal())
            if s.verb in KUBE_VERBS:
                info['tools'].add('helm' if s.verb.startswith('helm') else
                                  'istioctl' if s.verb == 'istioctl' else 'kubectl')
            if s.verb.startswith('helm'):
                info['tools'].add('kubectl')
            if s.verb == 'az':
                info['tools'].add('az')
            info['kubectl'].append(s)
    return info
