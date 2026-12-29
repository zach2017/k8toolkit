#!/usr/bin/env python3
"""build-html-docs.py - write docs/html/: the guides as HTML pages that work offline.

Every page is a plain file: no script, no web font, nothing loaded from the
internet. Diagrams are pictures (drawn from docs/diagrams/*.mmd with
mermaid-cli), the style sheet is one local file.

Needs pandoc and, to draw the diagrams, mmdc (mermaid-cli).

Usage: python3 tools/build-html-docs.py [--images DIR]
       --images DIR   take ready-made diagram pictures (KEY.png) from DIR
"""
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import docs_content as C  # noqa: E402

CSS = '''
:root { color-scheme: light dark; --ink: #1f2933; --soft: #52606d; --line: #cbd2d9; --bg: #ffffff; --panel: #f3f5f7; --accent: #1f4e79; --link: #0b5cab; }
@media (prefers-color-scheme: dark) { :root { --ink: #e6edf3; --soft: #9aa5b1; --line: #3e4c59; --bg: #0f1419; --panel: #1a2129; --accent: #8cc2f0; --link: #79b8ff; } }
* { box-sizing: border-box; }
body { margin: 0 auto; max-width: 62rem; padding: 1.5rem 1.25rem 4rem; font: 1rem/1.6 system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif; color: var(--ink); background: var(--bg); }
nav.top { font-size: 0.9rem; padding-bottom: 0.75rem; margin-bottom: 1.5rem; border-bottom: 1px solid var(--line); color: var(--soft); }
h1, h2, h3, h4 { color: var(--accent); line-height: 1.25; }
h1 { font-size: 2rem; margin-top: 0.5rem; }
h2 { font-size: 1.45rem; margin-top: 2.2rem; padding-top: 0.6rem; border-top: 1px solid var(--line); }
h3 { font-size: 1.15rem; margin-top: 1.6rem; }
a { color: var(--link); }
a:focus-visible { outline: 3px solid var(--link); outline-offset: 2px; }
code { font: 0.9em/1.4 ui-monospace, SFMono-Regular, Menlo, Consolas, "Liberation Mono", monospace; background: var(--panel); padding: 0.1em 0.3em; border-radius: 3px; overflow-wrap: anywhere; }
pre { background: var(--panel); padding: 0.9rem 1rem; border-radius: 6px; overflow-x: auto; border: 1px solid var(--line); }
pre code { background: none; padding: 0; overflow-wrap: normal; }
blockquote { margin: 1rem 0; padding: 0.6rem 1rem; border-left: 4px solid var(--accent); background: var(--panel); }
blockquote p { margin: 0.2rem 0; }
table { border-collapse: collapse; width: 100%; margin: 1rem 0; display: block; overflow-x: auto; }
th, td { border: 1px solid var(--line); padding: 0.45rem 0.6rem; text-align: left; vertical-align: top; }
th { background: var(--panel); }
img { max-width: 100%; height: auto; background: #ffffff; border: 1px solid var(--line); border-radius: 6px; padding: 0.5rem; }
figure { margin: 1.2rem 0; text-align: center; }
figcaption { font-size: 0.9rem; color: var(--soft); margin-top: 0.3rem; }
hr { border: 0; border-top: 1px solid var(--line); margin: 2rem 0; }
'''


def diagram_key(source):
    want = source.strip()
    for key, (title, src) in C.DIAGRAMS.items():
        if src.strip('\n').strip() == want:
            return key, title
    return None, None


def convert(md_path, html_path, title, up):
    text = open(md_path, encoding='utf-8').read()

    def picture(m):
        key, name = diagram_key(m.group(1))
        if not key:
            return m.group(0)
        return '<figure><img src="%simg/%s.png" alt="Diagram: %s"><figcaption>%s</figcaption></figure>' % (up, key, name, name)
    text = re.sub(r'```mermaid\n(.*?)```', picture, text, flags=re.S)
    # Links between the guides point at the HTML pages; links out of docs/ point at the files.
    text = re.sub(r'\]\((?!https?://|#|\.\./)([^)#\s]+)\.md(#[^)]*)?\)', lambda m: '](%s.html%s)' % (m.group(1), m.group(2) or ''), text)
    if up:
        # A page one folder down (prometheus/): "../X.md" is another guide.
        text = re.sub(r'\]\(\.\./([^)/#\s]+)\.md(#[^)]*)?\)', lambda m: '](../%s.html%s)' % (m.group(1), m.group(2) or ''), text)
    else:
        # The pages live one folder deeper than the Markdown files: "../scripts" becomes "../../scripts".
        text = re.sub(r'\]\(\.\./', '](../../', text)
    nav = '<nav class="top"><a href="%sindex.html">All guides</a> - Kubernetes Platform Toolkit - offline pages</nav>' % up
    tmp = html_path + '.md'
    with open(tmp, 'w', encoding='utf-8') as fh:
        fh.write(text)
    navfile = html_path + '.nav'
    with open(navfile, 'w', encoding='utf-8') as fh:
        fh.write(nav)
    try:
        subprocess.run(['pandoc', '--from', 'gfm', '--to', 'html5', '--standalone', '--metadata', 'pagetitle=' + title, '--metadata', 'lang=en',
                        '--css', up + 'style.css', '--include-before-body', navfile, '--output', html_path, tmp], check=True)
    finally:
        os.remove(tmp)
        os.remove(navfile)
    # pandoc's default template adds a little inline style and nothing remote; make sure of the second part.
    html = open(html_path, encoding='utf-8').read()
    remote = re.findall(r'(?:src|href)="(https?://[^"]+\.(?:js|css|woff2?|ttf|png|jpg|svg))"', html)
    if remote:
        raise SystemExit('%s would load from the internet: %s' % (html_path, remote[:3]))


def main():
    out = os.path.join(ROOT, 'docs', 'html')
    img = os.path.join(out, 'img')
    os.makedirs(img, exist_ok=True)
    os.makedirs(os.path.join(out, 'prometheus'), exist_ok=True)
    source = sys.argv[sys.argv.index('--images') + 1] if '--images' in sys.argv else ''
    mmdc = shutil.which('mmdc')
    for key in C.DIAGRAMS:
        png = os.path.join(img, key + '.png')
        ready = os.path.join(source, key + '.png') if source else ''
        if ready and os.path.exists(ready):
            shutil.copyfile(ready, png)
        elif mmdc:
            subprocess.run([mmdc, '-i', os.path.join(ROOT, 'docs', 'diagrams', key + '.mmd'), '-o', png, '-b', 'white', '-s', '2'], check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif not os.path.exists(png):
            print('mmdc (mermaid-cli) is not installed and no picture exists for ' + key)
            return 3
    with open(os.path.join(out, 'style.css'), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(CSS.lstrip('\n'))
    pages = 0
    for d in C.DOCS:
        convert(os.path.join(ROOT, 'docs', d['file']), os.path.join(out, d['file'][:-3] + '.html'), d['title'] + ' - Kubernetes Platform Toolkit', '')
        pages += 1
    convert(os.path.join(ROOT, 'docs', 'README.md'), os.path.join(out, 'README.html'), 'Guides - Kubernetes Platform Toolkit', '')
    shutil.copyfile(os.path.join(out, 'README.html'), os.path.join(out, 'index.html'))
    convert(os.path.join(ROOT, 'docs', 'prometheus', 'Prometheus-Queries-and-Troubleshooting.md'),
            os.path.join(out, 'prometheus', 'Prometheus-Queries-and-Troubleshooting.html'), 'Prometheus Queries and Troubleshooting - Kubernetes Platform Toolkit', '../')
    print('Wrote %d pages, index.html, the Prometheus page, %d pictures and style.css into docs/html/' % (pages, len(C.DIAGRAMS)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
