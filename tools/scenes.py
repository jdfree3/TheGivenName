#!/usr/bin/env python3
"""Turns sealed/scenes/*.txt into data files for the reader, and checks them. The format is in engine/README.md.

    python3 tools/scenes.py check          every scene: codes and numbers only, nothing from the pages
    python3 tools/scenes.py codes 0A 0B    the page codes of some scenes
"""
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'sealed/scenes'
LINE, FILE = 400, 30720


class Bad(Exception):
    pass


def parse(path):
    scenes, scene, page, plate = [], None, None, ''
    para = []

    def flush():
        if para:
            t = ' '.join(para)
            m = re.match(r'\?(\S+) (.*)', t)
            page['lines'].append(('?', m[1] + '\t' + m[2]) if m else ('p', t))
            para.clear()

    for n, raw in enumerate(path.read_text().split('\n'), 1):
        l = raw.rstrip()
        where = '%s line %d' % (path.name, n)
        if l.startswith('#'):
            continue
        if not l:
            if page:
                flush()
            continue
        if l[0] == '.':
            if page:
                flush()
            m = re.match(r'\.(\w+)(?: (.*))?$', l)
            if not m:
                raise Bad(where + ': not a directive')
            k, a = m[1], (m[2] or '').strip()
            if k == 'scene':
                code, rest = a.split(' ', 1)
                title, _, note = rest.partition('|')
                scene = {'code': code, 'title': title.strip(), 'note': note.strip(), 'pages': {}, 'where': where}
                scenes.append(scene)
                page = None
            elif k == 'plate':
                plate, page = '' if a == 'none' else a, None
            elif k == 'page':
                w = a.split()
                kind = next((x[5:] for x in w if x.startswith('kind=')), '')
                cap = next((x for x in w[1:] if len(x) == 1), '')
                if not re.fullmatch(r'\d\d', w[0]) or w[0] in scene['pages']:
                    raise Bad(where + ': page number')
                page = {'code': scene['code'] + w[0], 'plate': plate, 'cap': cap, 'kind': kind, 'lines': [], 'choices': [], 'turn': None, 'where': where}
                scene['pages'][w[0]] = page
            elif k == 'turn':
                go, _, label = a.partition(' ')
                page['turn'] = go
                page['lines'].append(('>', go + '\t' + (label or 'Turn the page')))
            elif k == 'name':
                page['lines'].append(('n', ''))
            elif k == 'lesson':
                page['lines'].append(('l', a))
            elif k == 'item':
                t, _, x = a.partition('|')
                page['lines'].append(('i', t.strip() + '\t' + x.strip()))
            elif k == 'tag':
                t, _, x = a.partition(' ')
                page['lines'].append(('=', t + '\t' + x))
            elif k == 'set':
                page['lines'].append(('!', sets(a, where)))
            else:
                raise Bad(where + ': unknown .' + k)
        elif l.startswith('* '):
            flush()
            parts = [x.strip() for x in l[2:].split('|')]
            c = {'text': parts[0], 'go': parts[1], 'if': '', 'set': '', 'check': ''}
            for o in parts[2:]:
                k, _, v = o.partition(' ')
                if k == 'if':
                    c['if'] = v.replace(' ', '&')
                elif k == 'set':
                    c['set'] = sets(v, where)
                elif k == 'check':
                    s, need, plus, fail = v.split()
                    c['check'], c['fail'] = '%s,%s,%s,%s' % (s, need, plus, fail), fail
                else:
                    raise Bad(where + ': unknown option')
            page['choices'].append(c)
            page['lines'].append(('c', '\t'.join(c[k] for k in ('text', 'go', 'if', 'set', 'check'))))
        else:
            para.append(l.strip())
    if page:
        flush()
    return scenes


def sets(a, where):
    w = a.split()
    if len(w) % 2:
        raise Bad(where + ': set takes pairs')
    return ','.join('%s:%s' % (w[i], w[i + 1]) for i in range(0, len(w), 2))


def load():
    out = {}
    for p in sorted(SRC.glob('*.txt')):
        for s in parse(p):
            if s['code'] in out:
                raise Bad('scene %s twice' % s['code'])
            out[s['code']] = s
    return out


def full(scene, go):
    return go if len(go) > 2 else scene['code'] + go


def check(scenes, pics=None, start='0A01', fits=None):
    """problems, as page codes and reasons only"""
    bad, pages = [], {p['code']: (s, p) for s in scenes.values() for p in s['pages'].values()}
    given, asked = set(), set()
    for s, p in pages.values():
        exits = [c['go'] for c in p['choices']] + [c['fail'] for c in p['choices'] if c.get('fail')] + ([p['turn']] if p['turn'] else [])
        for e in exits:
            if full(s, e) not in pages:
                bad.append((p['code'], 'goes nowhere'))
        if not exits:
            bad.append((p['code'], 'has no way on'))
        if p['choices'] and p['turn']:
            bad.append((p['code'], 'has choices and a turn'))
        if p['choices'] and all(c['if'] for c in p['choices']):
            bad.append((p['code'], 'may have no choice open'))
        if pics is not None:
            for want in ([p['plate']] if p['plate'] not in ('', 'blank') else []) + (['init' + p['cap']] if p['cap'] else []):
                if want not in pics:
                    bad.append((p['code'], 'picture missing'))
        for k, t in p['lines']:
            plain = t.split('\t')[0] if k in 'c' else t
            if re.search('[\u2013\u2014]|(?<=\\w)-(?=\\w)| - ', plain):
                bad.append((p['code'], 'dash'))
            if '!' in plain and k in 'plic=':
                bad.append((p['code'], 'exclamation mark'))
            if re.search('["\']', plain) and k in 'plic=?':
                bad.append((p['code'], 'straight quote'))
            for v in re.findall(r'\{(\w*)\}', t):
                if v not in ('name', 'mark', 'roll', 'plus', 'need', 'total'):
                    bad.append((p['code'], 'unknown {}'))
            if k == '?':
                asked |= set(re.findall(r'[a-z_]\w*', t.split('\t')[0]))
        for c in p['choices']:
            given |= {x.split(':')[0] for x in c['set'].split(',') if x}
            asked |= set(re.findall(r'[a-z_]\w*', c['if']))
        words = sum(len(t.split()) for k, t in p['lines'] if k == 'p')
        if words > 110:
            bad.append((p['code'], 'is %d words' % words))
    seen, todo = set(), [start]
    while todo:
        c = todo.pop()
        if c in seen or c not in pages:
            continue
        seen.add(c)
        s, p = pages[c]
        todo += [full(s, e) for e in [x['go'] for x in p['choices']] + [x['fail'] for x in p['choices'] if x.get('fail')] + ([p['turn']] if p['turn'] else [])]
    bad += [(c, 'cannot be reached') for c in sorted(set(pages) - seen)]
    bad += [('flag', 'asked for and never given: %d' % len(asked - given))] if asked - given else []
    return bad


def count(scenes):
    w = lambda k, t: len(re.sub(r'^[^\t]*\t', '', t).split()) if k in 'i=?' else len(t.split('\t')[0].split())
    return sum(w(k, t) for s in scenes.values() for p in s['pages'].values() for k, t in p['lines'] if k in 'p?lic=')


def pack(build, scenes):
    data, idx, files, cur = Path(build) / 'data', [], [], ''
    for code in sorted(scenes):
        s = scenes[code]
        out = ['@%s\t%s\t%s' % (code, s['title'], s['note'])]
        for num, p in s['pages'].items():
            out.append('#%s\t%s\t%s\t%s' % (num, p['plate'], p['cap'], p['kind']))
            for k, t in p['lines']:
                line = k + t
                while len(line.encode()) > LINE:
                    cut = line.encode()[:LINE].decode(errors='ignore').rfind(' ')
                    out.append(line[:cut])
                    line = '+' + line[cut + 1:]
                out.append(line)
        t = '\n'.join(out) + '\n'
        if cur and len((cur + t).encode()) > FILE:
            files.append(cur)
            cur = ''
        if len(t.encode()) > FILE:
            raise Bad('scene %s is too big for one file' % code)
        idx.append('%s=%d' % (code, len(files)))
        cur += t
    files.append(cur)
    for i, t in enumerate(files):
        (data / ('s%02d.txt' % i)).write_text(t)
    (Path(build) / 'src/sceneidx.lua').write_text("-- made by tools/scenes.py: scene = file\nreturn ';%s;'\n" % ';'.join(idx))


if __name__ == '__main__':
    try:
        sc = load()
    except Bad as e:
        sys.exit(str(e))
    if sys.argv[1:2] == ['codes']:
        for c in sys.argv[2:]:
            print(c, ' '.join(sc[c]['pages']))
    else:
        b = check(sc)
        for c, why in b:
            print(c, why)
        print('%d scenes, %d pages, %d words, %d problems' % (len(sc), sum(len(s['pages']) for s in sc.values()), count(sc), len(b)))
        sys.exit(1 if b else 0)
