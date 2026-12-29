"""Load the script registry (registry/*.yaml) and normalise every task."""
import glob
import os
import shlex
import re

import yaml

from . import dsl

FORMATS_LIST = 'table,text,json,yaml,csv,markdown,html,native'
FORMATS_TABLE = 'table,text,json,yaml,csv,markdown,html'
FORMATS_REPORT = 'text,json,yaml,csv,markdown,html'
ALL_ENVS = ['docker-desktop', 'kind', 'aks', 'generic', 'onprem', 'airgap']

# Arguments with a fixed meaning across the whole toolkit (section 5 of the spec).
STD_ARGS = {
    'namespace': ('value', '@CFG:DEFAULT_NAMESPACE', 'label', 'Namespace to use (default: profile value, else the context namespace)'),
    'all-namespaces': ('flag', '', '', 'Search every namespace'),
    'context': ('value', '@CFG:KUBE_CONTEXT', 'ctx', 'Kubernetes context (default: profile value, else the current context)'),
    'kubeconfig': ('value', '', 'file', 'Path to a kubeconfig file'),
    'timeout': ('value', '@CFG:DEFAULT_TIMEOUT', 'duration', 'Time limit, for example 120 or 5m'),
    'output-file': ('value', '', 'path', 'Save the result to this file'),
    'selector': ('value', '', 'selector', 'Label selector, for example app=grocery-api'),
    'watch': ('flag', '', '', 'Refresh until stopped with Ctrl+C or --timeout'),
    'interval': ('value', '5', 'posint', 'Seconds between refreshes'),
    'dry-run': ('flag', '', '', 'Preview the change without applying it'),
    'yes': ('flag', '', '', 'Confirm an authorized change without prompting'),
    'fail-on-warning': ('flag', '', '', 'Return exit code 20 when warnings are found'),
    'platform': ('value', '@CFG:PLATFORM', 'enum:docker-desktop,kind,aks,generic,onprem,airgap', 'Target platform'),
    'cluster': ('value', '@CFG:CLUSTER_NAME', 'name', 'Cluster name'),
    'values': ('multi', '', 'file', 'Helm values file (repeatable)'),
    'chart-version': ('value', '', 'version', 'Helm chart version (default: pinned in config/versions.yaml)'),
    'subscription': ('value', '@CFG:AZURE_SUBSCRIPTION_ID', 'str', 'Azure subscription name or ID'),
    'resource-group': ('value', '@CFG:AZURE_RESOURCE_GROUP', 'azname', 'Azure resource group'),
    'registry': ('value', '@CFG:AZURE_CONTAINER_REGISTRY', 'azname', 'Azure Container Registry name'),
}
GLOBAL_ARGS = [
    ('help', 'flag', '', '', 'Show this help and exit'),
    ('version', 'flag', '', '', 'Show the script version and exit'),
    ('examples', 'flag', '', '', 'Show usage examples and exit'),
    ('explain', 'flag', '', '', 'Explain what the script does and exit'),
    ('profile', 'value', '', 'name', 'Configuration profile (kind, aks, generic, ...)'),
    ('verbose', 'flag', '', '', 'Show additional details'),
    ('debug', 'flag', '', '', 'Show diagnostic information (commands that run)'),
    ('no-color', 'flag', '', '', 'Disable terminal colors'),
    ('non-interactive', 'flag', '', '', 'Never prompt; fail instead of asking'),
]
VALIDATORS = {'str', 'path', 'regex', 'int', 'posint', 'port', 'label', 'k8sname', 'name', 'azname', 'ctx',
              'selector', 'kv', 'duration', 'file', 'dir', 'host', 'url', 'image', 'version', 'quantity', 'time',
              'path-abs'}
ARG_RE = re.compile(r'^(?P<name>[a-z][a-z0-9-]*)(?P<req>\+)?(?P<kind>[!*])?(=(?P<default>[^|]*))?'
                    r'(\|(?P<valid>[^|]*))?(\|(?P<desc>.*))?$', re.S)


class RegistryError(Exception):
    pass


class Arg:
    def __init__(self, name, kind='value', default='', valid='str', required=False, desc=''):
        self.name, self.kind, self.default, self.valid = name, kind, default, valid
        self.required, self.desc = required, desc


def parse_arg(spec, arglib):
    m = ARG_RE.match(spec.strip())
    if not m:
        raise RegistryError('bad argument spec: %r' % spec)
    name = m.group('name')
    if name in STD_ARGS:
        kind, default, valid, desc = STD_ARGS[name]
    elif name in arglib:
        base = ARG_RE.match(arglib[name])
        kind = {'!': 'flag', '*': 'multi'}.get(base.group('kind'), 'value')
        b_valid, b_desc = base.group('valid'), base.group('desc')
        if b_valid is not None and b_desc is None and not (b_valid in VALIDATORS or b_valid.startswith('enum:')):
            b_valid, b_desc = None, b_valid      # "name|Description" form
        default, valid, desc = base.group('default') or '', b_valid or 'str', b_desc or ''
    else:
        kind, default, valid, desc = 'value', '', 'str', ''
    g_valid, g_desc = m.group('valid'), m.group('desc')
    if g_valid is not None and g_desc is None and not (g_valid in VALIDATORS or g_valid.startswith('enum:')):
        g_valid, g_desc = None, g_valid          # "name|Description" form
    if m.group('kind'):
        kind = {'!': 'flag', '*': 'multi'}[m.group('kind')]
    if m.group('default') is not None:
        default = m.group('default')
    if g_valid:
        valid = g_valid
    if g_desc:
        desc = g_desc.strip()
    if kind == 'flag':
        valid, default = '', ''
    if not desc:
        raise RegistryError('argument %r has no description (add it to arglib in _common.yaml)' % name)
    return Arg(name, kind, default, valid, bool(m.group('req')), desc)


def cell_template(expr):
    expr = str(expr)
    if expr.startswith('='):
        return expr[1:]
    if '[]' in expr:
        head, tail = expr.split('[]', 1)
        if tail.strip() == '.':
            tail = ''          # a list of plain values: ".finalizers[]" (a lone dot would not be a valid template)
        return '{{range $i, $e := %s}}{{if $i}},{{end}}{{$e%s}}{{end}}' % (head, tail)
    return '{{%s}}' % expr


def col_template(cols, where=None, sub=None, rowpre=''):
    """Build a go-template that prints one TAB-separated row per item.

    cols  : header -> cell expression (.path, .list[].field, or =raw template)
    where : optional go-template condition that selects rows
    sub   : optional path of a nested list; one row per nested item, with the
            parent object available as $p
    rowpre: optional template text evaluated for every item before "where"
            (used to compute a variable such as $bad)
    """
    row = '{{"\\t"}}'.join(cell_template(e) for e in cols.values()) + '{{"\\n"}}'
    if where:
        row = '{{if %s}}%s{{end}}' % (where, row)
    if sub:
        subs = sub if isinstance(sub, list) else [sub]        # several nested lists: same row for each
        inner = ''.join('{{range %s}}%s%s{{end}}' % (s_, rowpre, row) for s_ in subs)
        return '{{range $p := .items}}%s{{end}}' % inner
    return '{{range .items}}%s%s{{end}}' % (rowpre, row)


def field_template(fields):
    """Template for one object: one "Label<TAB>value" line per field."""
    return ''.join('%s{{"\\t"}}%s{{"\\n"}}' % (label, cell_template(e)) for label, e in fields.items())


def col_headers(cols):
    return ','.join(cols.keys())


class Task:
    pass


def _subst(obj, row):
    if isinstance(obj, str):
        for m in set(re.findall(r'<<([a-z_]+)\|([a-z_]+)>>', obj)):      # <<a|b>>: a, else b
            obj = obj.replace('<<%s|%s>>' % m, str(row.get(m[0], row.get(m[1], ''))))
        whole = re.match(r'^<<([a-z_]+)>>$', obj)
        if whole and isinstance(row.get(whole.group(1)), (list, dict)):
            return row[whole.group(1)]           # a list/dict value replaces the whole string
        for k, v in row.items():
            obj = obj.replace('<<%s>>' % k, str(v))
        if '<<' in obj and re.search(r'<<[a-z_|]+>>', obj):
            raise RegistryError('family placeholder left unexpanded: ' + re.search(r'<<[a-z_|]+>>', obj).group(0))
        return obj
    if isinstance(obj, list):
        return [_subst(x, row) for x in obj]
    if isinstance(obj, dict):
        return {_subst(k, row): _subst(v, row) for k, v in obj.items()}
    return obj


def _expand_family(fam):
    """A family is a template task set repeated for a list of parameter rows."""
    out = {}
    for row in fam['rows']:
        out.update(_subst(fam['tasks'], row))
    return out


def load(root):
    reg_dir = os.path.join(root, 'registry')
    common = yaml.safe_load(open(os.path.join(reg_dir, '_common.yaml'), encoding='utf-8'))
    arglib = common.get('arglib', {})
    cats, tasks, seen = [], [], {}
    for path in sorted(glob.glob(os.path.join(reg_dir, '[0-9][0-9]-*.yaml'))):
        cat = yaml.safe_load(open(path, encoding='utf-8'))
        cat['file'] = os.path.relpath(path, root)
        merged = dict(common.get('tpl') or {})
        merged.update(cat.get('tpl') or {})
        cat['tpl'] = merged
        cat.setdefault('cols', {})
        cat.setdefault('docs', [])
        entries = dict(cat.get('tasks') or {})
        for fam in cat.get('families') or []:
            entries.update(_expand_family(fam))
        cat['task_objs'] = []
        for name, spec in entries.items():
            if name in seen:
                raise RegistryError('duplicate script name %s (%s and %s)' % (name, seen[name], cat['category']))
            seen[name] = cat['category']
            try:
                t = normalise(name, spec or {}, cat, common, arglib)
            except (RegistryError, dsl.DslError, KeyError) as e:
                raise RegistryError('%s: %s: %s' % (cat['file'], name, e))
            cat['task_objs'].append(t)
            tasks.append(t)
        cats.append(cat)
    names = set(t.name for t in tasks)
    for t in tasks:
        t.related = [r for r in t.related if r in names and r != t.name]
        if not t.related:
            sibs = [o.name for o in tasks if o.category == t.category and o.name != t.name and o.noun == t.noun]
            sibs += [o.name for o in tasks if o.category == t.category and o.name != t.name and o.name not in sibs]
            t.related = sibs[:5]
        for call in t.calls:
            if call not in names:
                raise RegistryError('%s calls unknown script %s' % (t.name, call))
    # A script that starts another script may only pass options the other one
    # accepts: a step that ends with "Unknown option" would stop a whole
    # demonstration in the middle.
    accepted = dict((t.name, set(a.name for a in t.args) | set(a[0] for a in GLOBAL_ARGS)) for t in tasks)
    first = {'call': 0, 'trycall': 0, 'step': 2, 'suite-test': 1}
    for t in tasks:
        for st in t.stmts:
            if st.kind != 'call' or st.verb not in first or len(st.words) <= first[st.verb]:
                continue
            callee = st.words[first[st.verb]].literal()
            if callee not in accepted:
                continue
            for w in st.words[first[st.verb] + 1:]:
                if not w.parts or w.parts[0][0] != 'lit' or not w.parts[0][1].startswith('--'):
                    continue
                option = w.parts[0][1][2:].split('=', 1)[0]
                if option == '':
                    break        # "--": what follows belongs to another program
                if option not in accepted[callee]:
                    raise RegistryError('%s starts %s with the option --%s, which %s does not accept' % (t.name, callee, option, callee))
    return common, cats, tasks


def normalise(name, spec, cat, common, arglib):
    t = Task()
    t.name, t.category, t.cat_title, t.cat_file = name, cat['category'], cat['title'], cat['file']
    t.purpose = spec['p'].strip()
    t.verb = name.split('-')[0]
    t.noun = name[len(t.verb) + 1:]
    t.concept = spec.get('concept', cat.get('concept', 'cluster'))
    t.spec = spec
    t.blocks = {}
    t.raw_bash, t.raw_ps = spec.get('bash'), spec.get('ps')
    body = spec.get('b', '')
    cols = None
    for key in ('list', 'clist'):
        if key in spec:
            cols = spec.get('cols', cat.get('default_cols'))
            if isinstance(cols, str):
                cols = cat['cols'][cols]
            tpl = col_template(cols, spec.get('where'), spec.get('sub'), spec.get('rowpre', ''))
            t.blocks['rows'] = tpl
            t.list_headers = [h.split(':')[0] for h in cols.keys()]
            extra = spec.get('sel', '')
            sel = '[--selector=${selector}]' if spec.get('selector', True) else ''
            pre = spec.get('pre', '')
            body = '%s\n%s "%s" @rows %s %s %s\n%s' % (pre, key, col_headers(cols), spec[key], sel, extra, body)
    for key in ('one', 'cone'):
        if key in spec:
            t.blocks['rows'] = field_template(spec['fields'])
            body = '%s\ntable "FIELD,VALUE" %s @rows %s\n%s' % (spec.get('pre', ''), 'tpl' if key == 'one' else 'ctpl', spec[key], body)
    if (t.raw_bash is None) != (t.raw_ps is None):
        raise RegistryError('give both "bash" and "ps" bodies, or neither')
    t.stmts = dsl.parse(body) if not t.raw_bash else []
    t.info = dsl.analyze(t.stmts)
    verbs, probes = t.info['verbs'], t.info['probes']
    for b in t.info['blocks']:
        if b not in t.blocks:
            src = (spec.get('tpl') or {}).get(b, cat['tpl'].get(b))
            if src is None:
                raise RegistryError('unknown block @%s' % b)
            t.blocks[b] = src.rstrip('\n')
    for b, src in (spec.get('tpl') or {}).items():      # blocks used by raw bodies
        t.blocks.setdefault(b, src.rstrip('\n'))
    for b in spec.get('use', []):
        t.blocks.setdefault(b, cat['tpl'][b].rstrip('\n'))

    traits = set(spec.get('traits', cat.get('traits', [])) or [])
    if verbs & (dsl.KUBE_VERBS | dsl.PLATFORM_KUBE_VERBS) or probes & {'k', 'kn', 'tpl', 'ctpl', 'ktpl', 'px', 'h'}:
        traits.add('kube')
    if verbs & dsl.NS_VERBS or probes & {'kn', 'tpl', 'px'}:
        traits.add('ns')
    if 'list' in verbs:
        traits.add('allns')
    body_text = str(spec.get('b', ''))
    if spec.get('nskey') or '${NS}' in body_text:   # the task works in a namespace
        traits.add('ns'); traits.add('kube')
    if 'nons' in traits:
        traits.discard('ns'); traits.discard('allns')
    if '${NS}' in body_text and 'ns' not in traits:
        raise RegistryError('body uses ${NS} but the task is marked nons')
    t.traits = traits

    # --- operation kind -----------------------------------------------------------
    vinfo = common['verbs'].get(t.verb, {})
    op = spec.get('op')
    if not op:
        if verbs & dsl.DESTROY_VERBS:
            op = 'destroy'
        elif verbs & dsl.CHANGE_VERBS:
            op = 'change'
        else:
            op = vinfo.get('op', 'read')
    t.op = op
    t.downtime = spec.get('downtime', vinfo.get('downtime', 'none') if op != 'read' else 'none')
    t.admin = {True: 'yes', False: 'no'}.get(spec.get('admin', cat.get('admin', 'no')), spec.get('admin', cat.get('admin', 'no')))
    t.risk = spec.get('risk', {'read': 'low', 'change': 'medium', 'destroy': 'high', 'local': 'low'}[op])
    t.stream = bool(verbs & dsl.STREAM_VERBS) or bool(spec.get('stream'))

    # --- output formats ------------------------------------------------------------
    fmt = spec.get('fmt')
    if fmt is None:
        if verbs & dsl.REPORT_VERBS:
            fmt = FORMATS_REPORT
        elif 'list' in verbs or 'clist' in verbs:
            fmt = FORMATS_LIST
        elif 'table' in verbs:
            fmt = FORMATS_TABLE
        else:
            fmt = cat.get('fmt', '')
    t.fmt = fmt

    # --- arguments -------------------------------------------------------------------
    args, order = {}, []

    def add(a):
        if a.name not in args:
            order.append(a.name)
        args[a.name] = a

    flat = []
    for s in spec.get('a', []):             # nested lists (YAML anchors) are flattened
        flat.extend(s if isinstance(s, list) else [s])
    for s in flat:
        if s is True:                       # YAML reads a bare "yes" as a boolean
            s = 'yes'
        add(parse_arg(s, arglib))
    auto = []
    if 'ns' in traits:
        auto.append('namespace')
    if 'allns' in traits:
        auto.append('all-namespaces')
    if ('list' in spec or 'clist' in spec) and spec.get('selector', True):
        auto.append('selector')
    if 'list' in spec or 'clist' in spec:
        auto += ['watch', 'interval']
    if verbs & dsl.REPORT_VERBS or 'check' in traits:
        auto.append('fail-on-warning')
    if op in ('change', 'destroy') and spec.get('dryrun', True) and (verbs & (dsl.CHANGE_VERBS | dsl.DESTROY_VERBS) or 'change' in traits):
        auto.append('dry-run')
    if verbs & dsl.DESTROY_VERBS or 'confirm' in traits or (op == 'destroy' and (t.raw_bash or 'call' in verbs)):
        auto.append('yes')
    if verbs & {'helm-install', 'helm-component'}:
        auto += ['values', 'chart-version']
    if verbs & dsl.LOG_VERBS:
        auto += dsl.LOG_ARGS
        if 'logs' in verbs:
            auto.append('follow')
    if verbs & dsl.TIMEOUT_VERBS or 'list' in spec or 'clist' in spec or 'timeout' in traits:
        auto.append('timeout')
    if 'steps-begin' in verbs:
        for s in ('start-at|name|Begin at this step id', 'stop-after|name|Stop after this step id',
                  'skip|str|Comma-separated step ids to skip', 'resume!|Skip steps that already completed'):
            add(parse_arg(s, arglib))
        auto += ['dry-run', 'yes']
    if 'call' in verbs or 'trycall' in verbs or 'step' in verbs:
        traits.add('kube')
    if 'kube' in traits:
        auto += ['context', 'kubeconfig']
    if 'az' in verbs or 'az' in traits or 'az' in probes:
        auto.append('subscription')
    for n in auto:
        if n not in args:
            add(parse_arg(n, arglib))
    if fmt:
        first = fmt.split(',')[0]
        add(Arg('output', 'value', '@CFG:OUTPUT_FORMAT', 'enum:' + fmt, False,
                'Output format: %s (default: profile value, else %s)' % (fmt.replace(',', ', '), first)))
        if not t.stream:
            add(parse_arg('output-file', arglib))
    nskey = spec.get('nskey', cat.get('nskey'))
    if nskey and 'namespace' in args and args['namespace'].default == '@CFG:DEFAULT_NAMESPACE':
        a = args['namespace']
        args['namespace'] = Arg('namespace', a.kind, '@CFG:' + nskey, a.valid, a.required,
                                'Namespace of the component (default: profile value %s)' % nskey)
    t.args = [args[n] for n in order]
    declared = set(args) | set(a[0] for a in GLOBAL_ARGS)
    assigned = set(s.name for s in t.stmts if s.kind in ('set', 'default', 'let'))
    unknown = [o for o in t.info['opts'] if o not in declared and o not in assigned]
    if unknown:
        raise RegistryError('body uses undeclared option(s): ' + ', '.join(sorted(unknown)))
    # Every option written in a hand-made example must be one the script accepts:
    # an example that ends with "Unknown option" teaches the wrong thing.
    for example in spec.get('ex') or []:
        try:
            words = shlex.split(str(example))
        except ValueError as exc:
            raise RegistryError('example %r cannot be split into words: %s' % (example, exc))
        for word in words:
            if word == '--':
                break            # what follows belongs to another program
            if word.startswith('--'):
                option = word[2:].split('=', 1)[0]
                if option not in declared:
                    raise RegistryError('example %r uses the option --%s, which this script does not accept' % (example, option))
    t.positional = any(w.kind == 'positional' for s in t.stmts if s.kind == 'call' for w in s.words) \
        or bool(spec.get('positional'))

    # --- dependencies ----------------------------------------------------------------
    deps = list(spec.get('deps', cat.get('deps', [])))
    for tool in sorted(t.info['tools']):
        if tool not in deps:
            deps.append(tool)
    if 'kube' in traits and 'kubectl' not in deps and not spec.get('nokubectl'):
        deps.insert(0, 'kubectl')
    t.deps = [d for d in deps if d not in spec.get('optdeps', [])]
    t.optdeps = spec.get('optdeps', [])

    t.calls = [s.words[0].literal() for s in t.stmts if s.kind == 'call' and s.verb in ('call', 'trycall') and s.words]
    t.calls += [s.words[2].literal() for s in t.stmts if s.kind == 'call' and s.verb == 'step' and len(s.words) > 2]
    t.calls += [s.words[1].literal() for s in t.stmts if s.kind == 'call' and s.verb == 'suite-test' and len(s.words) > 1]
    t.calls += spec.get('calls', [])
    t.related = list(spec.get('rel', []))
    t.envs = spec.get('envs', cat.get('envs', ALL_ENVS))
    t.platforms = spec.get('platforms', ['linux', 'macos', 'windows'])
    t.doc = spec.get('doc', cat.get('doc', 'docs/10-Script-Reference.md'))
    t.links = list(spec.get('links', [])) + [l for l in cat['docs'] if l not in spec.get('links', [])]
    t.status = spec.get('status', 'IMPLEMENTED')
    return t
