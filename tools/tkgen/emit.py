"""Write the three files of every task: NAME.sh, NAME.ps1 and NAME.bat."""
import os

from . import dsl, meta

OP_LABEL = {'read': 'read-only', 'local': 'local (no cluster change)', 'change': 'CHANGE (modifies resources)',
            'destroy': 'DESTRUCTIVE (asks for confirmation)'}


def sh_sq(s):
    return "'" + str(s).replace("'", "'\\''") + "'"


def ps_sq(s):
    return "'" + str(s).replace("'", "''") + "'"


def bash_script(t, help_text):
    L = ['#!/usr/bin/env bash',
         '# shellcheck disable=SC2034,SC2016',
         '# ' + '=' * 77,
         '# %s.sh - %s' % (t.name, t.purpose),
         '#',
         '# Category  : %s (%s)' % (t.category, t.cat_title),
         '# Operation : %s' % OP_LABEL[t.op],
         '# Help      : ./%s.sh --help' % t.name,
         '#',
         '# Generated from %s by tools/generate.py.' % t.cat_file,
         '# To change this script, edit the registry entry (or the shared library in',
         '# lib/bash) and run tools/generate.py again.',
         '# ' + '=' * 77,
         'TK_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"',
         '# shellcheck source=../../lib/bash/tk.sh',
         '. "${TK_SCRIPT_DIR}/../../lib/bash/tk.sh"',
         '',
         'TK_NAME=%s' % sh_sq(t.name),
         'TK_PURPOSE=%s' % sh_sq(t.purpose),
         'TK_DEPS=%s' % sh_sq(' '.join(t.deps)),
         "IFS= read -r -d '' TK_HELP <<'TK_HELP_EOF' || true",
         help_text,
         'TK_HELP_EOF',
         '',
         'tk_begin']
    for a in t.args:
        L.append('tk_arg %s %s %s %s %d %s' % (a.name, a.kind, sh_sq(a.default), sh_sq(a.valid), 1 if a.required else 0, sh_sq(a.desc)))
    if t.positional:
        L.append('TK_ALLOW_POSITIONAL=1')
    L.append('tk_parse "$@"')
    L.append('')
    for name, text in t.blocks.items():
        var = 'TPL_' + name.replace('-', '_')
        L.append("IFS= read -r -d '' %s <<'TK_BLOCK_EOF' || true" % var)
        L.append(text)
        L.append('TK_BLOCK_EOF')
        L.append('%s="${%s%%$\'\\n\'}"' % (var, var))
        L.append('')
    L.append('main() {')
    if t.raw_bash is not None:
        body = ['  ' + l if l.strip() else '' for l in t.raw_bash.rstrip('\n').split('\n')]
    else:
        body = dsl.emit_bash(t.stmts)
        decl = []
        text = '\n'.join(body)
        if 'a=(' in text:
            decl.append('a')
        if '_i' in text:
            decl += ['_i', '_k', '_v']
        if decl:
            body.insert(0, '  local ' + ' '.join(decl))
    L += body or ['  :']
    L.append('}')
    L.append('')
    L.append('tk_run main')
    return '\n'.join(L) + '\n'


def ps_script(t, help_text):
    L = ['# ' + '=' * 77,
         '# %s.ps1 - %s' % (t.name, t.purpose),
         '#',
         '# Category  : %s (%s)' % (t.category, t.cat_title),
         '# Operation : %s' % OP_LABEL[t.op],
         '# Help      : .\\%s.ps1 --help   (or %s.bat /?)' % (t.name, t.name),
         '#',
         '# Generated from %s by tools/generate.py.' % t.cat_file,
         '# To change this script, edit the registry entry (or the shared library in',
         '# lib\\powershell) and run tools/generate.py again.',
         '# ' + '=' * 77,
         "$ErrorActionPreference = 'Stop'",
         ". ([IO.Path]::Combine($PSScriptRoot, '..', '..', 'lib', 'powershell', 'Tk.ps1'))",
         '',
         "$TkHelp = @'",
         help_text,
         "'@",
         'Initialize-Tk @{ Name = %s; Purpose = %s; Deps = %s } $TkHelp' % (ps_sq(t.name), ps_sq(t.purpose), ps_sq(' '.join(t.deps)))]
    for a in t.args:
        L.append('Add-TkArg %s %s %s %s %d %s' % (ps_sq(a.name), ps_sq(a.kind), ps_sq(a.default), ps_sq(a.valid), 1 if a.required else 0, ps_sq(a.desc)))
    if t.positional:
        L.append('$global:TkS.AllowPositional = $true')
    L.append('Read-TkArgs $args')
    L.append('$Opt = $global:TkOpt')
    L.append('')
    for name, text in t.blocks.items():
        lines = text.split('\n')
        lines = [(' ' + l if l.startswith("'@") else l) for l in lines]
        L.append("$Tpl_%s = (@'" % name.replace('-', '_'))
        L += lines
        L.append("'@) -replace \"`r\", ''")
        L.append('')
    L.append('function Invoke-Main {')
    if t.raw_ps is not None:
        body = ['    ' + l if l.strip() else '' for l in t.raw_ps.rstrip('\n').split('\n')]
    else:
        body = dsl.emit_ps(t.stmts)
    L += body or ['    return']
    L.append('}')
    L.append('')
    L.append('Start-Tk { Invoke-Main }' + (' -Direct' if t.stream else ''))
    return '\n'.join(L) + '\n'


def bat_script(t):
    L = ['@echo off',
         'rem ' + '=' * 75,
         'rem %s.bat - Windows entry point for %s.ps1' % (t.name, t.name),
         'rem %s' % ''.join(c for c in t.purpose if c not in '&|<>^%"'),
         'rem',
         'rem Runs from any folder, also from paths with spaces. No WSL or Git Bash.',
         'rem All arguments and the exit code are passed through unchanged.',
         'rem Set TK_PSEXE to choose the PowerShell executable, and',
         'rem TK_PS_EXECUTION_POLICY to change the process-scope policy (see SECURITY.md).',
         'rem ' + '=' * 75,
         'setlocal',
         'set "TK_PS1=%~dpn0.ps1"',
         'if not defined TK_PSEXE (',
         '  set "TK_PSEXE=powershell.exe"',
         '  where pwsh.exe >nul 2>nul && set "TK_PSEXE=pwsh.exe"',
         ')',
         'if not defined TK_PS_EXECUTION_POLICY set "TK_PS_EXECUTION_POLICY=Bypass"',
         'if not exist "%TK_PS1%" (',
         '  echo ERROR: missing "%TK_PS1%" 1>&2',
         '  exit /b 3',
         ')',
         'if "%~1"=="/?" goto :tk_help',
         '"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%TK_PS1%" %*',
         'exit /b %ERRORLEVEL%',
         ':tk_help',
         '"%TK_PSEXE%" -NoLogo -NoProfile -ExecutionPolicy %TK_PS_EXECUTION_POLICY% -File "%TK_PS1%" --help',
         'exit /b %ERRORLEVEL%']
    return '\r\n'.join(L) + '\r\n'


def put(path, data, mode=None):
    """Write DATA (bytes) to PATH only when the content differs, and swap the
    file in one step. A script that is running at that moment is never cut
    in half, and unchanged files keep their time stamp."""
    try:
        with open(path, 'rb') as fh:
            if fh.read() == data:
                if mode is not None and (os.stat(path).st_mode & 0o777) != mode:
                    os.chmod(path, mode)
                return False
    except OSError:
        pass
    tmp = path + '.tmp-generate'
    with open(tmp, 'wb') as fh:
        fh.write(data)
    if mode is not None:
        os.chmod(tmp, mode)
    os.replace(tmp, path)
    return True


class out_file:
    """with out_file(path) as f: f.write(text) - UTF-8, LF line ends, written through put()."""

    def __init__(self, path):
        self.path = path
        self.parts = []

    def write(self, text):
        self.parts.append(text)

    def __enter__(self):
        return self

    def __exit__(self, kind, value, trace):
        if kind is None:
            put(self.path, ''.join(self.parts).encode('utf-8'))
        return False


def write_task(root, t, common):
    d = os.path.join(root, 'scripts', t.category)
    os.makedirs(d, exist_ok=True)
    help_text = meta.help_text(t, common)
    t.help = help_text
    put(os.path.join(d, t.name + '.sh'), bash_script(t, help_text).encode('utf-8'), 0o755)
    put(os.path.join(d, t.name + '.ps1'), ps_script(t, help_text).replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
    put(os.path.join(d, t.name + '.bat'), bat_script(t).encode('ascii', errors='replace'))
