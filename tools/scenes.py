#!/usr/bin/env python3
"""Turns sealed/scenes/*.txt into data files for the reader, and checks them. The format is in engine/README.md.

    python3 tools/scenes.py check          every scene: codes and numbers only, nothing from the pages
    python3 tools/scenes.py codes 0A 0B    the page codes of some scenes
"""
import os, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'sealed/scenes'
NEXT = ROOT / 'sealed/next' if os.environ.get('NEXT') else None      # the stage that is being written. Only a build made with NEXT=1 has it
SPECIAL = re.compile(r'(ON|chart|camp|(ask|say|shop|fight):\w+)$')   # ways on that are not pages
LINE, PART, FILE = 400, 30720, 122880            # a line, as much of one scene as is read at once, and a file
SHOW = False                                   # names of flags may give things away, so only the Lab prints them


class Bad(Exception):
    pass


def parse(path):
    scenes, scene, page, plate, face = [], None, None, '', None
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
            elif k == 'title':                       # a heading of its own, for this page and those after it
                scene['now'], page = a, None
            elif k == 'plate':
                plate, face, page = '' if a == 'none' else a, None, None
            elif k == 'face':
                f, _, who = a.partition(' ')
                plate, face, page = '', (f, who), None
            elif k == 'page':
                w = a.split()
                kind = next((x[5:] for x in w if x.startswith('kind=')), '')
                cap = next((x for x in w[1:] if len(x) == 1), '')
                if not re.fullmatch(r'\d\d', w[0]) or w[0] in scene['pages']:
                    raise Bad(where + ': page number')
                page = {'code': scene['code'] + w[0], 'plate': plate, 'cap': cap, 'kind': kind, 'face': face, 'lines': [], 'choices': [], 'turn': None, 'where': where}
                scene['pages'][w[0]] = page
                if scene.get('now'):
                    page['lines'].append(('=', 'title\t' + scene['now']))
            elif k == 'turn':
                go, _, label = a.partition(' ')
                page['turn'] = go
                page['lines'].append(('>', go + '\t' + (label or 'Turn the page')))
            elif k == 'covered':                     # the conditions on its choices leave nobody out
                page['covered'] = True
            elif k == 'name':
                page['lines'].append(('n', ''))
            elif k == 'lesson':
                page['lines'].append(('l', a))
            elif k == 'item':
                t, _, x = a.partition('|')
                page['lines'].append(('i', t.strip() + '\t' + x.strip()))
            elif k == 'since':                       # which earlier choice the next words come from. See sealed/data/since.txt as well
                t, _, x = a.partition('|')
                page['lines'].append(('~', t.strip().replace(' ', '&') + '\t' + x.strip()))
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
            c = {'text': parts[0], 'go': parts[1], 'if': '', 'set': '', 'check': '', 'at': ''}
            for o in parts[2:]:
                k, _, v = o.partition(' ')
                if k == 'if':
                    c['if'] = v.replace(' ', '&')
                elif k == 'set':
                    c['set'] = sets(v, where)
                elif k == 'by':                     # a trade, a people, somebody by name, a thing, or a flag with a label of its own
                    key, _, label = v.partition(' ')
                    c['by'], c['text'] = key, '[%s|%s]%s' % (key, label, c['text'])
                    if not label and key not in KEYS():
                        raise Bad(where + ': by whom, and what does it say')
                elif k == 'check':
                    s, need, plus, fail = v.split()
                    if need.isdigit():
                        c['check'], c['fail'] = '%s,%s,%s,%s' % (s, need, plus, fail), fail
                    else:                       # attribute, knack, number, page: what is added is worked out on the day
                        c['check'], c['fail'] = '%s.%s,%s,a,%s,' % (s, need, plus, fail), fail
                elif k == 'help':
                    c['check'] += v
                elif k == 'at':
                    c['at'] = v.replace(' ', ',')
                else:
                    raise Bad(where + ': unknown option')
            page['choices'].append(c)
            page['lines'].append(('c', '\t'.join(c[k] for k in ('text', 'go', 'if', 'set', 'check', 'at'))))
        else:
            if l[0] == '?':                         # every condition starts a paragraph of its own
                flush()
            elif para and para[0][0] == '?':        # and ends with it: what stands under it would be left out with it (HO01, 27 December 2026)
                raise Bad(where + ': an empty line is wanted after a condition')
            para.append(l.strip())
    if page:
        flush()
    return scenes


def firsts(p):
    """every letter that a page with a cut initial can begin with: a paragraph with a condition may be there, or not"""
    o, asked = [], set()
    for k, t in p['lines'] if p['cap'] else []:
        if k in '?p':
            o.append((t.split('\t')[1] if k == '?' else t)[0])
        if k == '?':                             # one of a pair is always there, so nothing after them can be first
            c = t.split('\t')[0]
            if (c[1:] if c[:1] == '!' else '!' + c) in asked:
                break
            asked.add(c)
        if k in 'plinc':
            break
    return o


def sets(a, where):
    w = a.split()
    if len(w) % 2:
        raise Bad(where + ': set takes pairs')
    return ','.join('%s:%s' % (w[i], w[i + 1]) for i in range(0, len(w), 2))


def KEYS(memo=[]):
    """whoever and whatever can stand in front of an answer without a label: trades, peoples, companions and goods"""
    if not memo:
        t = ''.join((ROOT / 'sealed/data' / f).read_text() for f in ('1.lua', '2.lua', '4.lua', '5.lua'))
        memo.append(set(re.findall(r"(?m)^  (\w+) = \{ (?:only|fig) ", t)) | set(re.findall(r"(?m)^G\.(\w+) = ", t)) | set(re.findall(r"person\('(\w+)'", t)))
    return memo[0]


def since():
    """flag, the scenes where it is still fresh, and what is said of it further on"""
    p = ROOT / 'sealed/data/since.txt'
    rows = [l.split('\t') for l in p.read_text().split('\n') if l and l[0] != '#'] if p.exists() else []
    return {r[0]: (r[1].split(), r[2]) for r in rows}


def hang(scenes):
    """a paragraph that is there because of an earlier choice gets a small line, when the paragraph does not show it by itself. B.page says each once"""
    table = since()
    for s in scenes.values():
        for p in s['pages'].values():
            out = []
            for k, t in p['lines']:
                if k == '?' and not (out and out[-1][0] == '~'):
                    cond = t.split('\t')[0]
                    for one in cond.split('&'):
                        f = re.match(r'(\w+)', one)
                        if f and f[1] in table and table[f[1]][1] != '-' and '<' not in one and s['code'] not in table[f[1]][0]:
                            out.append(('~', cond + '\t' + table[f[1]][1]))
                            break
                out.append((k, t))
            p['lines'] = out
    return scenes


def load(src=SRC):
    out = {}
    for p in sorted(Path(src).glob('*.txt')):
        for s in parse(p):
            if s['code'] in out:
                raise Bad('scene %s twice' % s['code'])
            out[s['code']] = s
    for p in sorted(NEXT.glob('*.txt')) if NEXT and Path(src) == SRC else []:
        for s in parse(p):                          # pages that are there already are written over: the end of the last stage goes on
            if s['code'] in out:
                out[s['code']]['pages'].update(s['pages'])
            else:
                out[s['code']] = s
    return hang(out) if Path(src) == SRC else out


def full(scene, go):
    return go if len(go) > 2 else scene['code'] + go


def worked_out():
    """what a page may ask that no page sets: D.knows in the game's own tables says it"""
    return {k for p in [ROOT / 'sealed/data/2.lua', ROOT / 'sealed/data/4.lua'] + ([NEXT / 'data/act.lua'] if NEXT else []) if p.exists() for k in re.findall(r"if k == '(\w+)' then return", p.read_text())}


def check(scenes, pics=None, start=('0A01',), known=()):
    """problems, as page codes and reasons only"""
    bad, pages = [], {p['code']: (s, p) for s in scenes.values() for p in s['pages'].values()}
    given, asked = set(), set()
    for s, p in pages.values():
        exits = [c['go'] for c in p['choices']] + [c['fail'] for c in p['choices'] if c.get('fail')] + ([p['turn']] if p['turn'] else [])
        for e in exits:
            if not SPECIAL.match(e) and full(s, e) not in pages:
                bad.append((p['code'], 'goes nowhere'))
        if not exits:
            bad.append((p['code'], 'has no way on'))
        if p['choices'] and p['turn']:
            bad.append((p['code'], 'has choices and a turn'))
        if p['choices'] and all(c['if'] or c.get('by') for c in p['choices']) and not p.get('covered') and p['kind'] not in ('hub', 'camp'):
            bad.append((p['code'], 'may have no choice open'))
        if p['cap'] and p['cap'] != (firsts(p) or [''])[-1]:
            bad.append((p['code'], 'begins with another letter than it says'))
        if pics is not None:
            for want in ([p['face'][0]] if p['face'] else []) + ([p['plate']] if p['plate'] else []) + ['init' + c for c in firsts(p)]:
                if want not in pics:
                    bad.append((p['code'], 'picture missing'))
        for k, t in p['lines']:
            plain = t.split('\t')[0] if k in 'c' else t
            if '[' in re.sub(r'^\[\w+\|[^]]*\]' if k == 'c' else '^$', '', re.sub(r'\[[^][|]*\|[^][|]*\]', '', plain)):
                bad.append((p['code'], 'a bracket that says nothing'))
            if re.search('[\u2013\u2014]|(?<=\\w)-(?=\\w)| - ', plain):
                bad.append((p['code'], 'dash'))
            if k == 'i' and len(plain.split('\t')[0]) > 30:
                bad.append((p['code'], 'long name for a thing'))
            if '!' in plain and k in 'plic=':
                bad.append((p['code'], 'exclamation mark'))
            if re.search('["\']', plain) and k in 'plic=?':
                bad.append((p['code'], 'straight quote'))
            for v in re.findall(r'\{(\w*)\}', t):
                if v not in ('name', 'mark', 'roll', 'plus', 'need', 'total', 'water', 'clock', 'said', 'Said', 'left', 'took', 'skins', 'gone', 'ott', 'thirst', 'but', 'by', 'By', 'bys', 'Bys', 'he', 'He', 'him', 'himself', 'his', 'His'):
                    bad.append((p['code'], 'unknown {}'))
            if k in '?~':
                asked |= set(re.findall(r'[a-z_]\w*', t.split('\t')[0]))
            if k == '!':
                given |= {x.split(':')[0] for x in t.split(',')}
        for c in p['choices']:
            given |= {x.split(':')[0] for x in c['set'].split(',') if x}
            asked |= set(re.findall(r'[a-z_]\w*', c['if'])) | ({c['by']} - KEYS() if c.get('by') else set())
        words = sum(len(t.split()) for k, t in p['lines'] if k == 'p')
        if any(t.count('_') % 2 for k, t in p['lines'] if k in 'pil'):
            bad.append((p['code'], 'a slanted word that is not closed'))
        if words > 230:                          # two leaves, at the most
            bad.append((p['code'], 'is %d words' % words))
    seen, todo = set(), list(start)
    while todo:
        c = todo.pop()
        if c in seen or c not in pages:
            continue
        seen.add(c)
        s, p = pages[c]
        todo += [full(s, e) for e in [x['go'] for x in p['choices']] + [x['fail'] for x in p['choices'] if x.get('fail')] + ([p['turn']] if p['turn'] else [])]
    bad += [(c, 'cannot be reached') for c in sorted(set(pages) - seen)]
    lost = {a for a in asked - given - set(known) - worked_out() if not re.match(r'(water|hour|day|depth|walks|dried|late|flooded|poorly|wounded|dry|empty|again|camp_back)$|(bag|own|heard|at|been|with|a|k|p|t|re|apart|can|cross|trusts)_', a)}
    bad += [('flag', 'asked for and never given: %d %s' % (len(lost), ' '.join(sorted(lost)) if SHOW else ''))] if lost else []
    return bad


def starts():
    """the pages that the game's own tables send people to: places, roads, camp, the ends of fights"""
    out = ['0A01', '1B02', '1B03']
    for p in [ROOT / ('sealed/data/%d.lua' % i) for i in (1, 2, 4, 5)] + ([NEXT / 'data/act.lua'] if NEXT else []):
        if p.exists():
            out += re.findall(r"'([0-9A-Z][0-9A-Z]\d\d)'", p.read_text())
    return out


def count(scenes):
    w = lambda k, t: len(re.sub(r'^[^\t]*\t', '', t).split()) if k in 'i=?' else len(t.split('\t')[0].split())
    return sum(w(k, t) for s in scenes.values() for p in s['pages'].values() for k, t in p['lines'] if k in 'p?lic=')


def pack(build, scenes):
    data, idx, files, cur = Path(build) / 'data', [], [], ''
    for code in sorted(scenes):
        s = scenes[code]
        head = '@%s\t%s\t%s' % (code, s['title'], s['note'])
        parts, out = [], [head]
        size = lambda ls: sum(len(l.encode()) + 1 for l in ls)
        for num, p in s['pages'].items():
            if size(out) > PART * 0.6:              # a long scene goes on in another file, and the index says which pages
                parts.append(out)
                out = [head]
            out.append('#%s\t%s\t%s\t%s' % (num, p['plate'], p['cap'], p['kind']) + ('\t%s\t%s' % p['face'] if p['face'] else ''))
            for k, t in p['lines']:
                line = k + t
                while len(line.encode()) > LINE:
                    cut = line.encode()[:LINE].decode(errors='ignore').rfind(' ')
                    out.append(line[:cut])
                    line = '+' + line[cut + 1:]
                out.append(line)
        parts.append(out)
        if len(parts) > 1 and size(parts[-1]) + size(parts[-2]) < PART:
            last = parts.pop()
            parts[-1] += last[1:]
        for i, out in enumerate(parts):
            t = '\n'.join(out) + '\n'
            if cur and len((cur + t).encode()) > FILE:
                files.append(cur)
                cur = ''
            if len(t.encode()) > PART:
                raise Bad('scene %s is too big for one file' % code)
            at = len(cur.encode())                  # the byte it begins at: the reader goes straight there
            idx.append('%s=%d,%d' % (code, len(files), at) if i == 0 else '%s+=%d,%d:%s' % (code, len(files), at, ' '.join([''] + [l[1:3] for l in out if l[0] == '#'] + [''])))
            cur += t
    files.append(cur)
    for i, t in enumerate(files):
        (data / ('s%02d.txt' % i)).write_text(t)
    import packer
    (data / 'ixs.txt').write_text(packer.index(idx))


if __name__ == '__main__':
    try:
        sc = load()
    except Bad as e:
        sys.exit(str(e))
    if sys.argv[1:2] == ['codes']:
        for c in sys.argv[2:]:
            print(c, ' '.join(sc[c]['pages']))
    else:
        b = check(sc, start=starts())
        for c, why in b:
            print(c, why)
        print('%d scenes, %d pages, %d words, %d problems' % (len(sc), sum(len(s['pages']) for s in sc.values()), count(sc), len(b)))
        sys.exit(1 if b else 0)
