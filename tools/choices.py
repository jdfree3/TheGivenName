"""Does it matter what is chosen? Josh found the game railroaded on 28 December 2026, and he was right: 44 choices changed nothing at all.

    python3 tools/choices.py            what is wrong, by page code only, and how many answers there are for each trade and people
    python3 tools/choices.py why        the same, with the answers that change nothing. It is the plot
    python3 tools/choices.py show CODE  what each answer on a page changes

An answer counts when it does something that is still there afterward: a flag that is asked about on a page which the answer does not lead to
by itself, water, life, time, a thing, somebody who joins or minds, a fight, or a road of its own of three pages or more. On every page with a
choice each answer has to count, but for one, which may be the quiet way out. A page that is a list of things to ask, and comes back to
itself, is left alone. `FREE` is for the few that are only for the voice of it, with the reason.
"""
import collections, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
import scenes
FRIENDS = tuple(re.findall(r'(\w+) = ', re.search(r'D\.they = \{(.*?)\}', (ROOT / 'sealed/data/2.lua').read_text())[1]))
MECH = re.compile(r'(water|pennies|life|hour|till|sleep|level|bag|own|join|part|learn|wound|next|apart)(_|$)')
FREE = {}                                    # page: why
p = ROOT / 'sealed/data/free.txt'
if p.exists():
    FREE = dict(l.split(None, 1) for l in p.read_text().strip().split('\n') if l and l[0] != '#')


def flags(s):
    return [tuple(x.split(':')) for x in s.split(',') if x]


class Book:
    def __init__(self):
        self.pages = {q['code']: (s, q) for s in scenes.load().values() for q in s['pages'].values()}
        self.code = '\n'.join(f.read_text() for f in sorted((ROOT / 'sealed/data').glob('*')) if f.name != 'free.txt') + '\n'.join(f.read_text() for f in (ROOT / 'engine').glob('*.lua'))
        self.reads = collections.defaultdict(set)
        for c, (_s, q) in self.pages.items():
            for k, t in q['lines']:
                if k in '?~': [self.reads[f].add(c) for f in re.findall(r'[a-z_]\w*', t.split('\t')[0])]
            for a in q['choices']:
                [self.reads[f].add(c) for f in re.findall(r'[a-z_]\w*', a['if'])]
                if a.get('by'): self.reads[a['by']].add(c)
                for f in re.findall(r'[a-z_]\w*', a['check'].split(',')[-1]) if a['check'] else []: self.reads[f].add(c)
        since = scenes.since()
        self.table = set(since)

    def ways(self, c, a):
        s = self.pages[c][0]
        return [scenes.full(s, g) for g in (a['go'], a.get('fail')) if g]

    def on(self, c):
        if c not in self.pages: return []
        s, q = self.pages[c]
        if q['kind'] in ('hub', 'camp'): return []
        return [g for a in q['choices'] for g in self.ways(c, a)] + ([scenes.full(s, q['turn'])] if q['turn'] else [])

    def reach(self, start, stop):
        seen, todo = [], list(start)
        while todo:
            c = todo.pop(0)
            if c in seen or c == stop: continue
            seen.append(c); todo += self.on(c)
        return seen

    def then(self, start):
        """what happens as soon as it is said: on from page to page, for as long as nobody is asked anything"""
        seen, todo = [], list(start)
        while todo and len(seen) < 12:
            c = todo.pop(0)
            if c in seen: continue
            seen.append(c)
            if c in self.pages and self.pages[c][1]['turn'] and self.pages[c][1]['kind'] not in ('hub', 'camp'): todo.append(scenes.full(self.pages[c][0], self.pages[c][1]['turn']))
        return seen

    def answers(self, c):
        """for each answer: what it changes, and whether it only comes back here"""
        q = self.pages[c][1]
        R = [self.reach(self.ways(c, a), c) for a in q['choices']]
        both = set(R[0]).intersection(*map(set, R[1:])) if len(R) > 1 else set()
        out = []
        for a, r in zip(q['choices'], R):
            own = [x for x in r if x not in both and x in self.pages]
            others = {x for a2, r2 in zip(q['choices'], R) if a2 is not a for x in r2}
            alone = [x for x in own if x not in others]
            back = any(c in self.on(x) for x in self.reach(self.ways(c, a), None)[:7] if x in self.pages) or c in self.ways(c, a)
            did, soon = set(), self.then(self.ways(c, a))
            every = [set(self.then(self.ways(c, a2))) for a2 in q['choices'] if a2 is not a]
            soon = [x for x in soon if not all(x in e for e in every)] if every else soon
            near = [x for x in soon if x in self.pages]
            for f, v in flags(a['set']) + [z for x in dict.fromkeys(near + alone[:14]) for k, t in self.pages[x][1]['lines'] if k == '!' for z in flags(t)]:
                if f.startswith('re_'):
                    if f[3:] in FRIENDS or self.reads[f]: did.add(f + ('+' if v[0] == '+' else '-'))
                elif f.startswith('note_'): pass
                elif MECH.match(f): did.add(f + (v if f in ('water', 'life', 'pennies', 'life_you', 'hour') else ''))
                elif self.reads[f] - set(alone) - set(near) or re.search(r'\b%s\b' % re.escape(f), self.code): did.add(f + v)
            if any(x.startswith('fight') for x in soon): did.add('fight')
            if len(alone) > 2: did.add('road%d' % len(alone))
            if not did and any(a['go'] in ('ON', 'chart', 'camp') or ':' in g and not g.startswith('fight') or g in self.pages and self.pages[g][1]['kind'] in ('hub', 'camp') for g in self.ways(c, a)): did.add('leave')      # to go is an answer as well
            out.append((a, back, did))
        return out


def faults(b):
    bad = []
    for c, (s, q) in b.pages.items():
        if q['kind'] or len(q['choices']) < 2 or s['code'] == '0B' or c in FREE: continue
        A = b.answers(c)
        if sum(back for _a, back, _d in A) >= len(A) - 1: continue        # things to ask
        A = [x for x in A if not x[1]]
        A = [x for x in A if x[2] != {'leave'}]                   # to ask, or to go, is always there
        if len(A) < 2 or len({a['text'] for a, _b, _d in A}) < 2: continue
        idle = {a['text'] for a, _b, d in A if not d}
        same = len({frozenset(d) for _a, _b, d in A if d}) + min(1, len(idle)) < 2
        if len(idle) > 1 or same: bad.append((c, len(idle), len(A)))
    return bad


def gifts(b):
    """how many answers there are that only a trade, a people, a companion or a thing opens"""
    n = collections.Counter()
    for _s, q in b.pages.values():
        for a in q['choices']:
            if a.get('by'): n[a['by']] += 1
    return n


if __name__ == '__main__':
    b = Book()
    if sys.argv[1:2] == ['show']:
        for c in sys.argv[2:]:
            for a, back, d in b.answers(c): print(c, '%-46s' % a['text'][:46], a['go'], 'comes back' if back else '', sorted(d))
        sys.exit()
    bad = faults(b)
    if sys.argv[1:2] == ['why']:
        for c, _i, _n in bad:
            for a, back, d in b.answers(c):
                if not back: print(c, a['text'][:60], '->', a['go'], ' '.join(sorted(d)) or 'NOTHING')
        sys.exit(1)
    print('choices that change nothing: %d %s' % (len(bad), ' '.join(c for c, _i, _n in bad)))
    n = gifts(b)
    print('answers that only some can give: %d. %s' % (sum(n.values()), ', '.join('%s %d' % x for x in sorted(n.items()))))
    sys.exit(1 if bad else 0)
