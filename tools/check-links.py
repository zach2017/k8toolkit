#!/usr/bin/env python3
"""check-links.py - every relative link in a Markdown or HTML file of the project must lead to an existing file.

Checked: [text](path) in *.md, and href/src in docs/html/*.html. Links to web
addresses are not followed (the check needs no internet), anchors are not
checked. Folders that scripts write into (output, backups, reports, secrets)
and build results are left out.

Usage: python3 tools/check-links.py
Exit code 0 = no broken link, 1 = broken links (listed).
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP_DIRS = {'.git', 'node_modules', 'target', 'output', 'backups', 'reports', 'secrets', '__pycache__'}


def links(path, text):
    if path.endswith('.md'):
        text = re.sub(r'```.*?```', '', text, flags=re.S)      # code blocks are not links
        text = re.sub(r'`[^`\n]*`', '', text)
        return re.findall(r'\]\(([^)\s]+)(?:\s+"[^"]*")?\)', text)
    return re.findall(r'(?:href|src)="([^"]+)"', text)


def main():
    broken, checked, files = [], 0, 0
    for folder, dirs, names in os.walk(ROOT):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in names:
            if not name.endswith(('.md', '.html')):
                continue
            path = os.path.join(folder, name)
            rel = os.path.relpath(path, ROOT)
            if name.endswith('.html') and not rel.startswith(os.path.join('docs', 'html')):
                continue
            files += 1
            for link in links(path, open(path, encoding='utf-8').read()):
                if re.match(r'^(https?:|mailto:|data:|#)', link) or link.startswith('<'):
                    continue
                checked += 1
                target = os.path.normpath(os.path.join(folder, link.split('#')[0]))
                if not os.path.exists(target):
                    broken.append('%s -> %s' % (rel, link))
    for b in broken:
        print('BROKEN  ' + b)
    print('%d files, %d relative links checked, %d broken' % (files, checked, len(broken)))
    return 1 if broken else 0


if __name__ == '__main__':
    sys.exit(main())
