"""The first evening of A Name Given on the pretend reader, up to the first morning (shelf_test.py goes on from there): every page, both letter sizes, saves, broken hosts, a wild finger, a slow panel.

    python3 tests/given_test.py [quick]      prints page codes and numbers only
"""
import random, sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pc import *
BUILD = __file__.rsplit('/', 2)[0] + '/apps/given/build'
sys.path.insert(0, __file__.rsplit('/', 2)[0] + '/tools')
import scenes
SC = scenes.load()
CODES = [p['code'] for s in SC.values() for p in s['pages'].values() if s['code'] in ('0A', '0B', '1A')]


def jump(h, code, leaf=1):
    B = h.api.B
    if not B.S: h.api.begin()
    h.api.to('read'); h.api.M.leave()
    B.S.at, B.S.leaf = code, leaf
    B.forget(); h.api.H.refresh(True); h.run(1500); h.trouble()


def every_page():
    dear = []
    for quotes in (True, False):
        for size in ('small', 'medium'):
            for lessons in (True, False):
                h = PC(BUILD, quotes=quotes)
                B = h.api.B
                h.api.begin()
                B.set.size, B.set.lessons = size, lessons
                h.api.U.set_size(size)
                B.S.name, B.S.mark = 'Bartholomew Mw', 'WWWWWWWWWWWWWWWWWW'
                leaves = {}
                for c in CODES:
                    cost = h.cost(lambda: jump(h, c))
                    n = 1
                    while B.laid and n < len(list(B.laid.leaves.values())) and B.page().kind == '':
                        n += 1
                        jump(h, c, n)
                    leaves[c] = n
                    h.shot()
                    dear.append((cost, c, size))
                    # a save made here comes back the same
                    t = B.save_text(); s = B.load_text(t); keep = B.S; B.S = s
                    assert B.save_text() == t, c
                    B.S = keep
                more = [c for c in leaves if leaves[c] > 1]
                print('pages %d, %s, quotes %s, lessons %s: %d run to a second leaf %s' % (len(CODES), size, h.api.U.straight and 'plain' or 'curly', lessons, len(more), ' '.join(more)))
    dear.sort(reverse=True)
    print('dearest pages (Lua steps):', ', '.join('%s %s %d' % (c, s, n) for n, c, s in dear[:4]))


def tellings(n):
    """play from Begin to the end by taking any way on; every page must be reached"""
    seen, ends = set(), 0
    for k in range(n):
        rnd = random.Random(k)
        h = PC(BUILD, native=('hex', 'base64') if k % 2 else (), start=100000 + k * 7919)
        press(h, 1)
        B = h.api.B
        for _ in range(120):
            seen.add(B.S.at)
            if B.S.at not in CODES: ends += 1; break             # it is morning
            if B.page().kind == 'draw' and h.api.screen() == 'read':
                x, y = rnd.randint(180, 300), rnd.randint(200, 380)
                h.stroke([(x, y), (x + 9, y + 20), (x + 20, y + 44)])
            hits = list(h.api.U.hits.values())
            low = [i for i, r in enumerate(hits, 1) if r[2] > 330]
            h.answer(rnd.choice(['', 'Wyn', 'Ann Marie', 'Zoë', 'x' * 60, 'tab\tand {name}|', '  spaces  ']))
            press(h, rnd.choice(low))
        assert h.most <= 5 and h.most_ops < 100, (h.most, h.most_ops)
        # stop and come back
        at = B.S.at
        h.G.on_leave()
        h2 = PC(BUILD, store=h.store)
        assert h2.api.B.S.at == at
        press(h2, 1); h2.shot()
        assert h2.api.screen() == 'read' and h2.api.B.S.ink == B.S.ink and h2.api.B.S.name == B.S.name
    print('tellings %d, reached the end %d, pages seen %d of %d, missed: %s' % (n, ends, len(seen & set(CODES)), len(CODES), ' '.join(sorted(set(CODES) - seen)) or 'none'))


def broken():
    """hosts that refuse things must still show every page"""
    for name, kw in (('no pictures', dict(fail_images=True)), ('nothing whole', dict(refuse=['read'])), ('no seek', dict(refuse=['read', 'seek'])), ('no reader', dict(refuse=['read', 'open'])), ('no text', dict(refuse=['read', 'text']))):
        h = PC(BUILD, **kw)
        h.api.begin()
        try:
            for c in CODES: jump(h, c); h.shot()
            print('%s: all pages shown%s' % (name, ', trouble noted as "%s"' % h.api.P.why if h.api.P.why else ''))
        except AssertionError as e:
            print('%s: %s' % (name, str(e)[:120]))
    # a cut save, and a save from a page that is gone
    h = PC(BUILD); h.api.begin(); jump(h, '0A09'); h.api.B.save(); h.api.B.save()
    st = dict(h.store)
    for k in ('save1.txt', 'save2.txt'):
        s = dict(st); s[k] = s[k][:80]
        assert PC(BUILD, store=s).api.B.S.at == '0A09'
    s = {k: v.replace('at=0A09', 'at=0Q77') for k, v in st.items()}
    assert PC(BUILD, store=s).api.B.S.at == '0A01'
    print('cut and foreign saves: opened')


def named():
    """a player wrote her name, read on the next leaf what she is called if she writes none, and thought that it had not been taken (29 December 2026)"""
    for size, plain in (('medium', False), ('small', False), ('medium', True), ('small', True)):
        for name in ('Winnie', 'Bartholomew Mw', 'Wwwwwwwwwwwwww'):
            h = PC(BUILD); A = h.api; A.begin(); A.B.set.plain = plain; A.U.set_size(size); A.B.set.size = size; jump(h, '0A08'); B = A.B
            assert len(list(B.laid.leaves.values())) == 1 and 'write your own' in h.words(), (size, plain)
            h.answer(name); y = next(q[3] for q in B.laid.leaves[1].values() if hasattr(q, 'values') and q[1] == 'field'); h.tap(120, y + 30); h.run(1500); h.shot()
            assert B.S.name == name and len(list(B.laid.leaves.values())) == 1, (size, plain, name)
            w = h.words(); assert B.name() == name and 'change it' in w and 'Wyn' not in w, w
    print('a name: written, shown, and nothing on the page that says another')
    h = PC(BUILD); A = h.api; A.begin(); jump(h, '0B02')
    for k in ('a', 'none', 'dry', 'k1', 'k2', 'k3', 'k4', 'k5', 'k6'):         # over the mask there is room for two lines
        assert len(list(A.U.wrap(A.B.page().tag[k], A.U.w, 'small').values())) <= 2, A.B.page().tag[k]


def wild(n, seed):
    rnd = random.Random(seed)
    h = PC(BUILD)
    for i in range(n):
        k = rnd.random()
        x, y = rnd.randint(0, 479), rnd.randint(0, 799)
        if rnd.random() < .6:
            l = list(h.api.U.hits.values())
            if l: r = rnd.choice(l); x, y = int(r[1] + rnd.random() * r[3]), int(r[2] + rnd.random() * r[4])
        h.answer(rnd.choice(['', 'Kit', 'é', 'long name of nobody in particular']))
        if k < .75: h.tap(min(x, 479), min(y, 799), rnd.choice((50, 300, 600, 1500)))
        elif k < .85: h.stroke([(x, y)] + [(x + rnd.randint(-60, 60), y + rnd.randint(-60, 60)) for _ in range(rnd.randint(0, 20))], wait=rnd.choice((50, 900)))
        elif k < .95: h.key(rnd.choice(('back', 'back', 'left', 'right', 'ok')), rnd.choice((50, 1500)))
        else: h.swipe(rnd.choice((1, -1)))
        h.trouble()
    print('wild finger: %d moves, %d frames, %d commands at most, %d pictures at most, save %s bytes' % (n, h.frames, h.most_ops, h.most, h.api.B.save_size))


def slow(n):
    """a panel that is busy and loses requests: nobody may press what they have not seen"""
    bad = 0
    for busy in (200, 450, 900):
        for lose in (False, True):
            rnd = random.Random(busy)
            h = PC(BUILD, busy=busy, lose=lose)
            blind = stale = acted = 0
            for i in range(n):
                l = list(h.api.U.hits.values())
                r = rnd.choice(l)
                x, y = int(r[1] + r[3] / 2), int(r[2] + r[4] / 2)
                h.answer('Kit')
                h.ev('down', x, y); h.run(60)
                seen, was, ig = h.seen, h.where(), h.api.H.ignored
                h.ev('up', x, y, 'tap')
                if h.api.H.ignored == ig:
                    acted += 1
                    blind += seen != was
                h.run(rnd.choice((80, 250, 600, 1200)))
                if i % 10 == 9:
                    h.run(2500); stale += h.seen != h.where()
            print('panel busy %d ms, loses requests %s: acted on %d, too early %d, unseen %d, stale %d' % (busy, lose, acted, h.api.H.ignored, blind, stale))
            bad += blind + stale
    assert not bad


if __name__ == '__main__':
    q = sys.argv[1:] == ['quick']
    t = time.time()
    every_page(); tellings(8 if q else 40); broken(); named()
    for s in range(1 if q else 4): wild(300 if q else 1500, s)
    slow(100 if q else 300)
    if 'WIDER' not in os.environ:                # and once more with letters as wide as the widest lines on the reader
        import subprocess
        if subprocess.run([sys.executable, __file__, 'quick'], env=dict(os.environ, WIDER='1.04'), stdout=subprocess.DEVNULL).returncode: sys.exit('failed with wider letters')
    print('all passed in %d s' % (time.time() - t))
