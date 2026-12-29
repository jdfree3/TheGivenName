"""A telling as words, for somebody who has never seen the game (a cold reader, docs/build-process.md). A bot plays from Begin
to the last page there is, and everything the paper shows is written down in order, with what it chose.

    python3 tests/aloud.py OUT people trade seed [parts] [home]        OUT/01.txt, 02.txt ... of about the same length

Write OUT outside the repository: it is the plot.
"""
import collections, random, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pc, shelf_test as shelf
ROOT = Path(__file__).resolve().parent.parent
ALT = dict(l.split(None, 1) for l in shelf.told('alt.txt').strip().split('\n') if l and l[0] != '#')
LOG = []
FACE = {}


class Loud(pc.PC):
    def __init__(self, *a, **k):
        self.bold = []
        super().__init__(*a, **k)
        self.hear()

    def hear(self):
        self.L.globals().HEARD = lambda y, x, s: self.bold.append((float(y), float(x), s))
        self.L.execute("local b = getmetatable(__TEST.api.U.band('x', 0, 9)).__index local w = b.write "
                       "function b:write(size, x, base, s, al, wd, white) HEARD(base - 19, al == 'r' and x - 60 or x, tostring(s)) return w(self, size, x, base, s, al, wd, white) end")

    def frame(self):
        self.bold = []
        super().frame()
        if hasattr(self.api, 'B'): self.write_down()

    def write_down(self):
        A = self.api; B, L = A.B, A.L
        if A.screen() == 'read' and B.S and (not L or L.screen in (None, 'read')) and B.page().kind not in ('people', 'trade', 'points', 'knack', 'depth', 'eyes', 'draw', 'six', 'word', 'name'):
            p = B.page(); o = ['[page %s]  %s%s' % (p.code, p.title or '', '  /  ' + A.T.clock() if L and A.T.S else '')]
            if p.face: o.append('(The mask of %s is beside the words.)' % p.who)
            elif p.plate: o.append('(Picture: %s)' % next((ALT[k] for k in (p.plate, p.plate.rstrip('0123456789'), p.plate[:-1]) if k in ALT), 'the place'))
            for i in p['items'].values(): o.append({'l': 'HOW IT IS DONE: ', 'since': '(small) ', 'felt': '(small) ', 'i': '[box] %s: ' % i[3]}.get(i[1], '') + i[2])
            o += ['   %d. %s%s' % (n, '(%s) ' % c.tag if c.tag else '', c.text) for n, c in p.choices.items()]
            if p.turn: o.append('   [%s]' % p.turn.label)
        elif A.screen() == 'fight': o = ['(A FIGHT. %s)' % (A.G.S.title if A.G.S else '')]
        else:
            t = [(float(q[2]), float(q[1]), str(q[3])) for q in self.panel if q[0] == 'text' and str(q[3]).strip()] + self.bold
            rows = collections.defaultdict(list)
            for y, x, s in sorted(t): rows[next((k for k in rows if abs(k - y) < 9), y)].append((x, s))
            o = ['(A screen: %s)' % (L.screen if L and A.screen() == 'read' else A.screen())] + ['   ' + '   '.join(s for _, s in sorted(r)) for _, r in sorted(rows.items())]
        s = '\n'.join(o).encode('latin-1', 'replace').decode('utf-8', 'replace')
        if s not in LOG[-4:]: LOG.append(s)

    def tap(self, x, y, wait=1500):
        A = self.api
        if hasattr(A, 'B'): self.write_down()                 # a page that came up between two frames is on the paper as well
        if A.screen() == 'read' and A.L.screen in (None, 'read'):
            p = A.B.page(); rows = [r for r in A.U.hits.values() if r[1] == 0 and r[3] == 480 and r[2] > 46]
            for i, r in enumerate(rows, 1):
                if r[2] <= y < r[2] + r[4] and i in p.choices and LOG[-1][:5] == '[page': LOG.append('>>> chose %d' % i)
        return super().tap(x, y, wait)


def start(people, trade, rnd):
    h = Loud(shelf.BUILD, native=shelf.ALL, start=100000 + rnd.randint(0, 10 ** 6))
    pc.press(h, 1); A = h.api; B = A.B
    h.answer(rnd.choice(['Ansel', 'Mab', 'Corin']))
    for _ in range(300):
        c = B.S.at
        if c == '1B01': break
        p = B.page(); kind = p.kind
        hits = [r for r in A.U.hits.values() if r[2] > 330]
        if kind == 'people' or kind == 'trade':
            want = ('p_' if kind == 'people' else 't_') + (people if kind == 'people' else trade)
            for r in [r for r in A.U.hits.values() if 46 < r[2] < 700 and r[4] < 60]:
                if B.S.flags[want] == 1: break
                h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2))
            assert B.S.flags[want] == 1, want
        if kind in ('points', 'knack'):
            for r in rnd.sample([r for r in A.U.hits.values() if 46 < r[2] < 700 and (kind == 'knack' or r[1] > 380)], 3): h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2))
        if kind == 'draw':
            h.stroke([(200, 300), (212, 330), (240, 350)]); h.stroke([(260, 300), (270, 330)])
        hits = [r for r in A.U.hits.values() if r[2] > 330]
        foot = [r for r in hits if r[2] >= 715]
        r = max(foot, key=lambda r: r[1] + r[3]) if foot and (p.turn or p.kind) else rnd.choice(hits)
        h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2))
    assert A.T.S, 'stopped at %s, %s' % (B.S.at, A.screen())
    return h


def main():
    out, people, trade, seed = Path(sys.argv[1]), sys.argv[2], sys.argv[3], int(sys.argv[4])
    parts = int(sys.argv[5]) if len(sys.argv) > 5 else 4
    shelf.HOMING = 'home' in sys.argv      # by way of the first town, once
    shelf.PC = Loud; out.mkdir(parents=True, exist_ok=True)
    h = start(people, trade, random.Random(seed))
    f = {k: v for k, v in h.api.B.S.flags.items()}
    print('begun as', sorted(k for k in f if k[:2] in ('p_', 't_', 'k_')))
    r = shelf.telling(seed, collections.Counter(), first_time=True, h=h)
    print({k: r[k] for k in ('words', 'pages', 'day', 'fights')})
    n = sum(map(len, LOG)); part, size, text = 1, 0, []
    for e in LOG:
        text.append(e); size += len(e)
        if size > n * part / parts and part < parts:
            (out / ('%02d.txt' % part)).write_text('\n\n'.join(text)); part += 1; text = []
    (out / ('%02d.txt' % part)).write_text('\n\n'.join(text)); print('entries', len(LOG), 'characters', n)


if __name__ == '__main__': main()
