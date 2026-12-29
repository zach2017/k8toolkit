"""Derive help text, examples, permissions and "what it runs" for each task."""
import re
import textwrap

from . import dsl
from .model import GLOBAL_ARGS

EXIT_CODES = [
    (0, 'Success'), (1, 'General error'), (2, 'Invalid arguments'), (3, 'Missing prerequisite'),
    (4, 'Cluster unavailable'), (5, 'Permission denied'), (6, 'Resource missing'), (7, 'Timeout'),
    (8, 'Validation failure'), (9, 'Deployment failure'), (10, 'Authentication failure'),
    (11, 'Network failure'), (12, 'TLS or certificate failure'), (13, 'Helm failure'),
    (14, 'Configuration failure'), (15, 'Health check failure'), (16, 'Unsupported operation'),
    (17, 'Resource conflict'), (18, 'User cancellation'), (19, 'Partial success'),
    (20, 'Warning promoted to failure'), (130, 'Interrupted with Ctrl+C'),
]
OP_TEXT = {
    'read': 'Read-only operation. It does not change cluster resources.',
    'local': 'Local operation. It works on this computer and does not change cluster resources.',
    'change': 'CHANGE operation. It modifies resources in the target cluster or system.',
    'destroy': 'DESTRUCTIVE operation. It removes or replaces resources and asks for confirmation (--yes to pre-authorize).',
}
ADMIN_TEXT = {'no': 'not required', 'maybe': 'sometimes required (depends on your cluster RBAC)',
              'yes': 'required (cluster-admin or equivalent)'}


def wrap(text, indent='  ', width=76):
    out = []
    for para in str(text).strip().split('\n'):
        para = para.strip()
        if not para:
            out.append('')
            continue
        lead = indent
        m = re.match(r'^(- |\* |\d+\. )', para)
        sub = indent + ' ' * (len(m.group(1)) if m else 0)
        out.extend(textwrap.wrap(para, width=width, initial_indent=lead, subsequent_indent=sub,
                                 break_long_words=False, break_on_hyphens=False) or [''])
    return out


def as_list(v):
    if v is None:
        return []
    if isinstance(v, str):
        return [l.strip() for l in v.strip().split('\n') if l.strip()]
    return [str(x) for x in v]


def concept_of(t, common):
    c = common['concepts'].get(t.concept)
    if c is None:
        raise KeyError('unknown concept %r' % t.concept)
    return c


def explain(t, common):
    if t.spec.get('x'):
        return t.spec['x'].strip()
    c = concept_of(t, common)
    v = common['verbs'].get(t.verb, {})
    phrase = v.get('phrase', 'This script works with {things}.')
    return c['g'].strip() + ' ' + phrase.format(things=c.get('plural', c['label'] + 's'), thing=c['label'])


def when(t, common):
    w = as_list(t.spec.get('w'))
    if w:
        return w
    c = concept_of(t, common)
    v = common['verbs'].get(t.verb, {})
    return [s.format(things=c.get('plural', c['label'] + 's'), thing=c['label'])
            for s in as_list(v.get('when', ['You need to work with {things}.']))]


def sample(arg, common):
    s = common['samples'].get(arg.name)
    if s is not None:
        return str(s)
    v = arg.valid
    if v.startswith('enum:'):
        return v[5:].split(',')[0]
    return {'int': '3', 'posint': '3', 'port': '8080', 'file': './file.yaml', 'dir': './output',
            'host': 'app.demo.local', 'url': 'https://example.com', 'duration': '5m', 'label': 'demo',
            'k8sname': 'grocery-api', 'name': 'demo', 'kv': 'KEY=value', 'image': 'registry.example.com/grocery-api',
            'version': '1.0.0', 'quantity': '250m', 'path': './output.txt', 'selector': 'app=grocery-api',
            'time': '2026-01-01T12:00:00Z', 'azname': 'demo', 'ctx': 'kind-demo-cluster',
            'path-abs': '/tmp/file'}.get(v, 'VALUE')


def quote_arg(v):
    return '"%s"' % v if re.search(r'[\s*&|<>^()]', v) else v


def example_args(t, common):
    """Return a list of example argument strings."""
    out = []
    names = {a.name: a for a in t.args}
    base = []
    if 'namespace' in names and not names['namespace'].required and t.spec.get('ex_ns', True):
        base += ['--namespace', common['samples']['namespace']]
    for a in t.args:
        if a.required:
            base += ['--' + a.name] if a.kind == 'flag' else ['--' + a.name, quote_arg(sample(a, common))]
    if not t.spec.get('noauto_ex'):
        out.append(' '.join(base))
        extra = None
        if 'dry-run' in names:
            extra = base + ['--dry-run']
        elif 'output' in names and 'json' in names['output'].valid:
            extra = base + ['--output', 'json']
        elif 'all-namespaces' in names:
            extra = [x for x in base if x not in ('--namespace', common['samples']['namespace'])] + ['--all-namespaces']
        if extra:
            out.append(' '.join(extra))
    for e in as_list(t.spec.get('ex')):
        out.append(e)
    seen, uniq = set(), []
    for e in out:
        if e not in seen:
            seen.add(e); uniq.append(e)
    return uniq


def win_args(s):
    return re.sub(r'(^|\s)\./', lambda m: m.group(1) + '.\\', s)


def show_word(w):
    if w.kind == 'block':
        return '<template>'
    if w.kind == 'positional':
        return '-- <command>'
    text = ''.join(p[1] if p[0] == 'lit' else '<%s>' % p[1].split('.')[-1].lower() for p in w.parts)
    if w.kind in ('cond', 'flag', 'multi'):
        return '[' + text + ']'
    return text


def show_probe(ws):
    if not ws:
        return None
    kind = ws[0].literal()
    rest = ' '.join(show_word(w) for w in ws[1:])
    if kind in ('k', 'kn'):
        return 'kubectl ' + rest
    if kind == 'count':
        return show_probe(ws[1:])
    if kind in ('last', 'first', 'grep', 'grepv', 'newer'):
        return show_probe(ws[2:])
    if kind in ('catalog-count', 'witherr'):
        return show_probe(ws[1:])
    if kind == 'ktpl':
        return 'kubectl ' + ' '.join(show_word(w) for w in ws[2:]) + ' -o go-template=<fields>'
    if kind in ('tpl', 'ctpl'):
        return 'kubectl get ' + ' '.join(show_word(w) for w in ws[2:]) + ' -o go-template=<fields>'
    if kind == 'az':
        return 'az ' + rest
    if kind == 'h':
        return 'helm ' + rest
    if kind == 'px':
        return 'kubectl exec ' + show_word(ws[1]) + ' -- ' + ' '.join(show_word(w) for w in ws[2:])
    if kind == 'x':
        return rest
    return None


def runs(t):
    if t.spec.get('runs'):
        return as_list(t.spec['runs'])
    out = []
    for s in t.stmts:
        line = None
        if s.kind == 'let':
            line = show_probe(s.words)
        elif s.kind in ('if', 'elif') and s.cond[0] == 'ok':
            line = show_probe(s.cond[2])
        elif s.kind == 'call':
            v, ws = s.verb, s.words
            shown = [show_word(w) for w in ws]
            if v in ('k', 'kn', 'kstream', 'knstream', 'klong', 'knlong', 'k-try', 'kn-try'):
                line = 'kubectl ' + ' '.join(shown)
            elif v in ('list', 'clist'):
                line = 'kubectl get ' + ' '.join(shown[2:]) + ' -o go-template=<columns>'
            elif v in ('mutate', 'cmutate', 'destroy', 'cdestroy', 'mutate-preview', 'cmutate-preview',
                       'destroy-preview', 'cdestroy-preview'):
                line = 'kubectl ' + ' '.join(shown[1:]) + ('' if v.endswith('preview') else '   (adds --dry-run=server with --dry-run)')
            elif v in ('apply', 'capply'):
                kinds = re.findall(r'^kind:\s*(\S+)', t.blocks.get(ws[0].block, ''), re.M) if ws and ws[0].kind == 'block' else []
                line = 'kubectl apply -f <generated manifest: %s>' % (', '.join(kinds) or 'resources')
            elif v in ('logs', 'logs-export'):
                tgt = {'pod': '<pod>', 'selector': '--selector=<labels>', 'all': '<each pod>'}.get(shown[1 if v == 'logs-export' else 0], '<pod>')
                line = 'kubectl logs %s [--since --tail --previous --timestamps -c <container>]' % tgt
            elif v in ('ensure', 'censure'):
                line = 'kubectl create ' + ' '.join(shown[1:]) + ' --dry-run=client -o yaml | kubectl apply -f -'
            elif v in ('delete-rendered', 'cdelete-rendered'):
                line = 'kubectl delete -f <generated manifest> --ignore-not-found'
            elif v in ('wait', 'cwait'):
                line = 'kubectl wait ' + ' '.join(shown) + ' --timeout=<timeout>s'
            elif v == 'rollout-wait':
                line = 'kubectl rollout status ' + ' '.join(shown) + ' --timeout=<timeout>s'
            elif v in ('helm', 'helm-try'):
                line = 'helm ' + ' '.join(shown)
            elif v == 'helm-install':
                line = 'helm upgrade --install %s --namespace %s [--version %s] --wait' % (' '.join(shown[:2]), shown[2], shown[3])
            elif v == 'helm-component':
                line = 'helm upgrade --install <pinned %s chart from config/versions.yaml> --wait %s' % (shown[0], ' '.join(shown[1:]))
            elif v == 'helm-uninstall':
                line = 'helm uninstall %s --namespace %s --wait' % (shown[0], shown[1])
            elif v == 'az':
                line = 'az ' + ' '.join(shown)
            elif v == 'istioctl':
                line = 'istioctl ' + ' '.join(shown)
            elif v in ('run', 'try', 'stream', 'exec'):
                line = ' '.join(shown)
            elif v in ('call', 'trycall'):
                line = 'toolkit script: ' + ' '.join(shown)
            elif v == 'step':
                line = 'step %s: %s' % (shown[0], ' '.join(shown[2:]))
            elif v == 'suite-test':
                line = 'test: ' + ' '.join(shown[1:])
            elif v in dsl.PROBE_VERBS:
                line = show_probe(ws[dsl.PROBE_VERBS[v]:])
        if line:
            line = re.sub(r'\s+', ' ', line).strip()
            if line not in out:
                out.append(line)
    return out


KUBECTL_PERMS = {
    'logs': 'get pods/log', 'exec': 'create pods/exec', 'port-forward': 'create pods/portforward',
    'cp': 'create pods/exec', 'top': 'get pods and nodes in metrics.k8s.io', 'events': 'list events',
    'drain': 'patch nodes; list pods; create pods/eviction', 'cordon': 'patch nodes', 'uncordon': 'patch nodes',
    'taint': 'patch nodes', 'cluster-info': 'get services (kube-system)', 'autoscale': 'create horizontalpodautoscalers',
    'expose': 'create services',
}


def _resource(words):
    for w in words:
        lit = w.literal() if w.kind == 'normal' else None
        if lit and not lit.startswith('-'):
            return lit.split('/')[0].split('.')[0]
        if w.kind == 'normal' and w.parts and w.parts[0][0] == 'lit' and '/' in w.parts[0][1]:
            return w.parts[0][1].split('/')[0]
    return 'resources'


def _perm_for(words):
    if not words:
        return None
    sub = words[0].literal()
    rest = words[1:]
    if sub in KUBECTL_PERMS:
        return KUBECTL_PERMS[sub]
    if sub == 'get':
        if rest and rest[0].literal() and rest[0].literal().startswith('--raw'):
            return 'get on the non-resource URL ' + rest[0].literal().split('=', 1)[-1]
        return 'get, list ' + _resource(rest)
    if sub == 'describe':
        return 'get ' + _resource(rest) + '; list events'
    if sub == 'delete':
        return 'delete ' + _resource(rest)
    if sub == 'create':
        return 'create ' + _resource(rest)
    if sub == 'scale':
        return 'patch ' + _resource(rest) + '/scale'
    if sub in ('label', 'annotate', 'patch', 'set', 'edit'):
        return 'patch ' + _resource(rest[1:] if sub == 'set' else rest)
    if sub == 'rollout':
        return ('get ' if rest and rest[0].literal() in ('status', 'history') else 'patch ') + _resource(rest[1:])
    if sub == 'auth':
        return 'create selfsubjectaccessreviews / selfsubjectrulesreviews'
    if sub == 'wait':
        return 'get, watch ' + _resource(rest)
    if sub == 'apply':
        return 'get, create, patch on the applied resources'
    if sub in ('config', 'version', 'api-resources', 'api-versions', 'completion', 'kustomize'):
        return None
    if sub == 'debug':
        return 'create pods, pods/ephemeralcontainers'
    if sub == 'certificate':
        return 'update certificatesigningrequests/approval'
    return None


def perms(t):
    if 'perms' in t.spec:
        return as_list(t.spec['perms'])
    out = []

    def add(p):
        if p and p not in out:
            out.append(p)

    for s in t.stmts:
        if s.kind == 'let' or (s.kind in ('if', 'elif') and s.cond[0] == 'ok'):
            ws = s.words if s.kind == 'let' else s.cond[2]
            kind = ws[0].literal() if ws else None
            if kind in ('k', 'kn'):
                add(_perm_for(ws[1:]))
            elif kind in ('tpl', 'ctpl'):
                add('get, list ' + _resource(ws[2:]))
        elif s.kind == 'call':
            v, ws = s.verb, s.words
            if v in ('k', 'kn', 'kstream', 'knstream', 'klong', 'knlong', 'k-try', 'kn-try'):
                add(_perm_for(ws))
            elif v in ('list', 'clist'):
                add('get, list ' + _resource(ws[2:]))
            elif v in ('mutate', 'cmutate', 'destroy', 'cdestroy', 'mutate-preview', 'cmutate-preview',
                       'destroy-preview', 'cdestroy-preview'):
                add(_perm_for(ws[1:]))
            elif v in ('apply', 'capply', 'delete-rendered', 'cdelete-rendered'):
                kinds = re.findall(r'^kind:\s*(\S+)', t.blocks.get(ws[0].block, ''), re.M) if ws and ws[0].kind == 'block' else []
                verb = 'delete' if 'delete' in v else 'get, create, patch'
                add('%s %s' % (verb, ', '.join(k.lower() for k in kinds) or 'the resources in the manifest'))
            elif v in ('logs', 'logs-export'):
                add('get, list pods'); add('get pods/log')
            elif v in ('ensure', 'censure'):
                add('get, create, patch ' + _resource(ws[1:]))
            elif v in ('wait', 'cwait'):
                add('get, watch ' + _resource(ws))
            elif v == 'rollout-wait':
                add('get, watch ' + _resource(ws))
            elif v in ('helm-install', 'helm-component'):
                add('everything the chart creates (namespace admin; cluster-admin when it installs CRDs or cluster roles)')
                add('get, create, update secrets (Helm release records)')
            elif v == 'helm-uninstall':
                add('delete on everything the release created; delete secrets (Helm release records)')
            elif v in ('helm', 'helm-try'):
                add('get, list secrets (Helm release records)')
            elif v == 'report':
                add('get on the non-resource URL /version')
            elif v in dsl.PROBE_VERBS:
                pw = ws[dsl.PROBE_VERBS[v]:]
                kind = pw[0].literal() if pw else None
                if kind in ('k', 'kn'):
                    add(_perm_for(pw[1:]))
                elif kind in ('tpl', 'ctpl'):
                    add('get, list ' + _resource(pw[2:]))
    if not out:
        if 'kube' in t.traits:
            out.append('The permissions needed by the commands under WHAT IT RUNS.')
        else:
            out.append('None in the cluster.')
    return out


def common_errors(t):
    out = as_list(t.spec.get('errors'))
    out.append('Invalid arguments (exit 2): an option is missing, unknown or has a bad value.')
    if t.deps:
        out.append('Missing prerequisite (exit 3): %s not found on PATH.' % ', '.join(t.deps))
    if 'kube' in t.traits:
        out.append('Cluster unavailable (exit 4): the API server did not answer or the kubeconfig is wrong.')
        out.append('Permission denied (exit 5): your account lacks a permission listed above.')
        if any(a.required and a.name not in ('file',) for a in t.args):
            out.append('Resource missing (exit 6): no resource with that name in the namespace.')
    if 'az' in t.deps:
        out.append('Authentication failure (exit 10): the Azure CLI is not signed in.')
    if 'helm' in t.deps:
        out.append('Helm failure (exit 13): the chart or release operation failed.')
    if t.op == 'destroy':
        out.append('User cancellation (exit 18): the confirmation was answered with "no".')
    return out


def troubleshooting(t):
    out = as_list(t.spec.get('trouble'))
    out.append('Add --debug to print every command before it runs.')
    if 'kube' in t.traits:
        out.append('Run check-cluster-access to test the connection, and check-user-permission for RBAC.')
        out.append('Pass --context and --namespace explicitly to be sure you are looking at the right place.')
    if 'az' in t.deps:
        out.append('Run check-azure-login; then azure-login if the session expired.')
    if 'helm' in t.deps:
        out.append('Run check-helm-errors and get-helm-release-history for failed releases.')
    if t.op != 'read' and any(a.name == 'dry-run' for a in t.args):
        out.append('Use --dry-run first to preview the change.')
    return out


def expected(t):
    if t.spec.get('expect'):
        return as_list(t.spec['expect'])
    verbs = t.info['verbs']
    if 'list' in t.spec or 'clist' in t.spec:
        heads = getattr(t, 'list_headers', [])
        return ['A table with one row per item. Columns: %s.' % ', '.join(heads),
                'With --output json, yaml, csv, markdown or html the same rows are printed in that format.']
    if verbs & dsl.REPORT_VERBS:
        return ['A report with one line per check: [PASS], [FAIL], [WARN], [SKIP], [UNKNOWN] or [INFO].',
                'Failed checks show the observed evidence, what it means and which scripts to run next.',
                'The last lines give the overall result and state that no resources were changed.']
    if t.op in ('change', 'destroy'):
        # Name the dry run only where the script offers one.
        if any(a.name == 'dry-run' for a in t.args):
            return ['A banner on standard error that names the action, context, cluster and namespace.',
                    'Then the tool output and a "Done:" line, or the dry-run result when --dry-run is used.']
        return ['A banner on standard error that names the action, context, cluster and namespace.',
                'Then the tool output and a "Done:" line. This script has no dry run.']
    return ['The requested information on standard output. Progress and hints go to standard error.']


def help_text(t, common):
    L = []
    bar = '=' * 60
    L += [bar, 'KUBERNETES PLATFORM TOOLKIT', bar, '']
    L += ['SCRIPT', '  %s  (version 1.0.0, category %s)' % (t.name, t.category), '']
    L += ['PURPOSE'] + wrap(t.purpose) + ['']
    L += ['SIMPLE EXPLANATION'] + wrap(explain(t, common)) + ['']
    L += ['WHEN TO USE'] + [l for w in when(t, common) for l in wrap('- ' + w)] + ['']
    req = [a for a in t.args if a.required]
    opt = [a for a in t.args if not a.required]
    usage = ' '.join('--%s %s' % (a.name, 'VALUE') if a.kind != 'flag' else '--' + a.name for a in req)
    usage = (usage + ' ' if usage else '') + '[OPTIONS]' + (' [-- COMMAND...]' if t.positional else '')
    L += ['USAGE', '  Linux/macOS   ./%s.sh %s' % (t.name, usage), '  Windows       %s.bat %s' % (t.name, usage),
          '  PowerShell    .\\%s.ps1 %s' % (t.name, usage), '']

    def arg_lines(a):
        left = '--' + a.name + ('' if a.kind == 'flag' else ' VALUE')
        desc = a.desc
        if a.kind == 'multi':
            desc += ' (repeatable)' if 'repeatable' not in desc else ''
        if a.default.startswith('@CFG:'):
            desc += ' [default: profile %s]' % a.default[5:] if 'default' not in desc else ''
        elif a.default:
            desc += ' [default: %s]' % a.default
        lines = textwrap.wrap(desc, width=76 - 24, break_long_words=False, break_on_hyphens=False) or ['']
        out = ['  %-21s %s' % (left, lines[0])] if len(left) <= 21 else ['  ' + left, ' ' * 24 + lines[0]]
        out += [' ' * 24 + l for l in lines[1:]]
        return out

    L += ['REQUIRED ARGUMENTS'] + ([l for a in req for l in arg_lines(a)] or ['  (none)']) + ['']
    L += ['OPTIONAL ARGUMENTS'] + [l for a in opt for l in arg_lines(a)]
    for n, k, d, v, desc in GLOBAL_ARGS:
        left = '--' + n + ('' if k == 'flag' else ' VALUE') + (', -h, /?' if n == 'help' else '')
        L.append('  %-21s %s' % (left, desc))
    L.append('')
    ex = example_args(t, common)
    L += ['EXAMPLES', '  Linux/macOS'] + ['    ./%s.sh %s' % (t.name, e) for e in ex]
    L += ['  Windows'] + ['    %s.bat %s' % (t.name, win_args(e)) for e in ex] + ['']
    L += ['EXPECTED OUTPUT'] + [l for e in expected(t) for l in wrap(e)] + ['']
    r = runs(t)
    L += ['WHAT IT RUNS'] + ([l for x in r[:14] for l in wrap(x, width=100)] or ['  Toolkit library functions only (see the script body).'])
    if len(r) > 14:
        L.append('  ... and %d more command(s); use --debug to see them all.' % (len(r) - 14))
    L.append('')
    L += ['SAFETY'] + wrap(OP_TEXT[t.op])
    L += wrap('Changes cluster resources: %s.' % ('yes' if t.op in ('change', 'destroy') else 'no'))
    L += wrap('Possible downtime: %s.' % t.downtime.rstrip('.'))      # the text may end with a period of its own
    L += wrap('Administrator permissions: %s.' % ADMIN_TEXT[t.admin])
    for n in as_list(t.spec.get('notes')):
        L += wrap(n)
    L.append('')
    L += ['REQUIRED DEPENDENCIES'] + wrap(', '.join(t.deps) if t.deps else 'None beyond the shell itself (Bash 3.2+ or PowerShell 5.1+).')
    if 'jq' in t.deps:
        L += wrap('jq is needed by the Bash version only; PowerShell reads JSON natively.')
    if t.optdeps:
        L += wrap('Optional: ' + ', '.join(t.optdeps) + '.')
    L.append('')
    L += ['REQUIRED PERMISSIONS'] + [l for p in perms(t) for l in wrap(p)] + ['']
    L += ['COMMON ERRORS'] + [l for e in common_errors(t) for l in wrap('- ' + e)] + ['']
    L += ['TROUBLESHOOTING'] + [l for e in troubleshooting(t) for l in wrap('- ' + e)] + ['']
    L += ['RELATED SCRIPTS'] + wrap(', '.join(t.related) if t.related else '(none)') + ['']
    L += ['EXIT CODES'] + ['  %-4d%s' % (c, d) for c, d in EXIT_CODES] + ['']
    L += ['DOCUMENTATION'] + ['  ' + t.doc] + ['  ' + l for l in t.links[:4]]
    L.append(bar)
    for i, line in enumerate(L):
        if line.startswith("'@"):
            L[i] = ' ' + line
    return '\n'.join(l.rstrip() for l in L)
