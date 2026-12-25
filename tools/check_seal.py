#!/usr/bin/env python3
"""Look for sealed names and phrases outside the sealed folder.

    python3 tools/check_seal.py                 every tracked or new file outside sealed/
    python3 tools/check_seal.py --text "..."    a commit message or anything else
    python3 tools/check_seal.py --show          print the words found (never where Josh can see it)

Prints only file names and line numbers, so its output is safe to show. Exits 1 on a leak.
"""
import re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TERMS = [t.strip() for t in (ROOT / 'sealed/terms.txt').read_text().splitlines() if t.strip() and not t.startswith('#')]
PATTERN = re.compile('|'.join(r'(?<!\w)' + re.escape(t).replace(r'\ ', r'\s+') + r'(?!\w)' for t in TERMS), re.I)
SHOW = '--show' in sys.argv


def leaks(text):
    text = text.replace('\u2019', "'").replace('&rsquo;', "'")
    return [(text.count('\n', 0, m.start()) + 1, m.group(0)) for m in PATTERN.finditer(text)]


def main():
    if '--text' in sys.argv:
        found = [('text', *x) for x in leaks(sys.argv[sys.argv.index('--text') + 1])]
    else:
        names = subprocess.run(['git', 'ls-files', '-co', '--exclude-standard'], cwd=ROOT, capture_output=True, text=True).stdout.split('\n')
        found = []
        for n in names:
            if not n or n.startswith('sealed/'):
                continue
            found += [(n + ' (name)', *x) for x in leaks(re.sub(r'[-_/.]', ' ', n))]
            try:
                found += [(n, *x) for x in leaks((ROOT / n).read_text(encoding='utf8'))]
            except (UnicodeDecodeError, FileNotFoundError):
                pass
    for n, line, word in found:
        print(f'{n}:{line}' + (f'  {word}' if SHOW else ''))
    print('Leaks found: %d' % len(found))
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
