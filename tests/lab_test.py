"""Given Lab on the pretend reader: every test played through, hosts with and without native decoders, a wild finger, a slow panel."""
import random, sys, time
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from pc import *
BUILD = __file__.rsplit('/', 2)[0] + '/apps/lab/build'


def wild(n, seed, **kw):
    rnd = random.Random(seed)
    h = PC(BUILD, **kw)
    been = set()
    for i in range(n):
        k = rnd.random()
        x, y = rnd.randint(0, 479), rnd.randint(0, 799)
        if rnd.random() < .7:
            l = list(h.api.U.hits.values())
            if l: r = rnd.choice(l); x, y = min(479, int(r[1] + rnd.random() * r[3])), min(799, int(r[2] + rnd.random() * r[4]))
        h.answer(rnd.choice(['', 'Kit', 'Éloïse', 'long name of nobody in particular at all']))
        if k < .8: h.tap(x, y, rnd.choice((50, 300, 600, 1500, 4000)))
        elif k < .95: h.stroke([(x, y)] + [(x + rnd.randint(-60, 60), y + rnd.randint(-60, 60)) for _ in range(rnd.randint(0, 20))], wait=rnd.choice((50, 900)))
        elif k < .97: h.key('back')
        else: h.swipe(rnd.choice((1, -1)))
        h.trouble(); been.add(h.api.screen())
        if i % 25 == 0: h.shot()
    print('wild finger: %d moves, screens %d of 9, %d commands at most, %d pictures at most' % (n, len(been), h.most_ops, h.most))


def slow(n):
    for busy in (200, 450, 900):
        for lose in (False, True):
            rnd = random.Random(busy); h = PC(BUILD, busy=busy, lose=lose); blind = stale = acted = 0
            for i in range(n):
                r = rnd.choice(list(h.api.U.hits.values()))
                x, y = int(r[1] + r[3] / 2), int(r[2] + r[4] / 2)
                h.answer('Kit'); h.ev('down', x, y); h.run(60)
                seen, was, ig = h.seen, h.where(), h.api.H.ignored
                h.ev('up', x, y, 'tap')
                if h.api.H.ignored == ig: acted += 1; blind += seen != was and h.api.screen() != 'pictures'
                h.run(rnd.choice((80, 250, 600, 1200)))
                if i % 10 == 9: h.run(5000); stale += h.seen != h.where() and h.api.screen() != 'pictures'
            print('panel busy %d ms, loses requests %s: acted on %d, too early %d, unseen %d, stale %d' % (busy, lose, acted, h.api.H.ignored, blind, stale))
            assert not blind + stale


if __name__ == '__main__':
    t = time.time()
    every = ('hex', 'base64', 'zlib')
    for s in range(3): wild(800, s, native=every if s else ())
    wild(200, 9, fail_images=True)
    slow(200)
    print('all passed in %d s' % (time.time() - t))
