"""The day on the Practice Shore, on the pretend reader: every page and screen in both sizes, every word that can be asked
about, whole days walked by bots that tap, saves in the middle, a wild finger and a slow panel.

    python3 tests/day_test.py [quick]
"""
import collections, random, re, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pc import *
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
import scenes
BUILD = str(ROOT / 'apps/lab/build')
ALL = ('hex', 'base64', 'zlib')
scenes.SHOW = True
SC = scenes.load(ROOT / 'apps/lab/scenes')
CODES = [p['code'] for s in SC.values() for p in s['pages'].values()]
KIND = {p['code']: p['kind'] for s in SC.values() for p in s['pages'].values()}
WORDS = {p['code']: sum(len(t.split()) for k, t in p['lines'] if k in 'pil') + sum(len(t.split('\t')[0].split()) for k, t in p['lines'] if k == 'c') for s in SC.values() for p in s['pages'].values()}
PLACE = {'VI': 'village', 'WR': 'wreck', 'BU': 'butts', 'DR': 'drop'}


def begin(h, depth=2):
    A = h.api
    A.T.begin(depth); A.K.forget(); A.K.clock(); A.day(); A.L.read(); A.H.refresh(True); h.run(1500); h.trouble()


def show(h, code, leaf=1):
    A = h.api
    A.T.S.at = PLACE.get(code[:2], A.T.S.at)
    A.K.S.at, A.K.S.leaf = code, leaf
    A.K.forget(); A.L.read(); A.day(); A.H.refresh(True); h.run(1500); h.trouble()


def every_page():
    dear = []
    flagsets = [{}, dict(met_nance=1, nance_sore=1, dropped=1, met_toller=1, talk_tam=1, talk_tallow=1, talk_copy=1, asked_failed=1),
                dict(sig_nance=1, sig_pell=1, sig_rudge=1, sig_toller=1, sig_bailiff=1, sigs=5, met_nance=1, pell_true=1, fought=1, friend=1, tea_strong=1, lead_tallow=1, gave_back=1, took_note=1, washed=1, knocked=1, saw_post=1, promise_tam=1, forged=1),
                dict(sig_rudge=1, sig_pell=1, sig_nance=1, sigs=3, walked=1, own_jug=1), dict(sig_rudge=1, had_tea=1, sigs=1, asked_failed=1), dict(sig_rudge=1, sig_toller=1, sig_nance=1, sigs=3, tea_weak=1),
                dict(sig_nance=1, sig_toller=1, sigs=2, killed_her=1, pell_kind=1, tea_none=1, lead_none=1, kept_dram=1, took_brass=1, true_tam=1)]
    for size in ('medium', 'small'):
        h = PC(BUILD, native=ALL)
        h.api.U.set_size(size); h.api.K.set.size = size
        more, hubs = set(), []
        for n, fl in enumerate(flagsets):
            begin(h, 1 + n % 3)
            T, K = h.api.T, h.api.K
            for k, v in fl.items(): K.S.flags[k] = v
            if n: T.give('jug'); T.give('rope'); T.S.wound.you = True
            T.S.hour = (8, 18, 12, 9, 10, 11, 19)[n]
            for c in CODES:
                cost = h.cost(lambda: show(h, c))
                i = 1
                while K.laid and K.page().kind == '' and i < len(list(K.laid.leaves.values())):
                    i += 1; show(h, c, i); h.shot(); more.add(c)
                if K.page().kind == 'hub' and len(list(K.laid.leaves.values())) > 1: hubs.append(c)
                h.shot(); dear.append((cost, c, size))
        print('pages %d, %s: run to a second leaf: %s. Places that do not fit: %s' % (len(CODES), size, ' '.join(sorted(more)) or 'none', ' '.join(sorted(set(hubs))) or 'none'))
        assert not hubs
    dear.sort(reverse=True)
    print('dearest pages:', ', '.join('%s %s %d' % (c, s, n) for n, c, s in dear[:4]))


def every_screen():
    dear = []
    for size in ('medium', 'small'):
        for full in (False, True):
            h = PC(BUILD, native=ALL)
            A = h.api; A.U.set_size(size); A.K.set.size = size
            begin(h, 2); T, L = A.T, A.L
            tab = h.L.table
            if full:
                for g in ('cork', 'whistle', 'rope', 'jug', 'axe', 'gaff', 'knife', 'sword', 'stays', 'brass'): T.give(g)
                for l in (ROOT / 'apps/lab/journal.txt').read_text().split('\n'):
                    if l: T.note(l.split('\t')[0])
                T.S.hour, T.S.water, T.S.pennies = 18, 3, 3
                for n in ('you', 'tam', 'tallow', 'copy'): T.S.wound[n] = True; T.S.hp[n] = 3
                T.S.heard.duchess = True
                for k in T.D.lessons: T.learn(k)
            show(h, 'VI03')
            def see(name, **x):
                def go(): L.to(name, tab(**x)); A.day(); A.H.refresh(True); h.run(1500); h.trouble()
                dear.append((h.cost(go), name, size)); h.shot()
            for on in (None, 'gate', 'village', 'drop', 'butts', 'wreck'): see('chart', on=on)
            for n in ('you', 'tam', 'tallow', 'copy'):
                see('who', n=n)
                for s in ('arm', 'worn', 'cord'): see('swap', n=n, slot=s)
            for g in T.D.goods:
                see('thing', id=g); see('thing', id=g, buy=True); see('thing', id=g, sell=True)
                if T.D.goods[g].slot: see('hand', id=g)
            for l in T.D.lessons: see('lesson', id=l)
            see('lesson', said='nothing of the kind'); see('shop', id='nance'); see('shop', id='nance', selling=True)
            for d in (1, 2, 3): T.S.depth = d; see('depth'); see('names')
            for s in ('party', 'mend', 'journal', 'lessons', 'menu', 'recap'): see(s)
            for i in range(2, 8): see('journal', leaf=i)
            for c in CODES: A.K.S.at = c; A.K.forget(); see('recap')
            for n in ('tam', 'you'):                 # a thing that somebody else has on, named for who has it
                T.S.kit.you.cord = T.S.kit.tam.cord = None; T.S.kit[n].cord = 'cork'; see('swap', n='tallow', slot='cord')
                assert ('You have it' if n == 'you' else 'Tam has it') in h.words(), h.words()
            A.K.S.at = 'WR03'; A.K.forget()
            for c in range(1, 4): see('roll', c=A.K.page().choices[c], n=c); see('roll', c=A.K.page().choices[c], n=c, got=2); see('roll', c=A.K.page().choices[c], n=c, got=20)
    dear.sort(reverse=True)
    seen = {}
    for n, c, s in dear: seen.setdefault(c, n)
    print('screens, dearest of each:', ', '.join('%s %d' % x for x in seen.items()))


def asking():
    h = PC(BUILD, native=ALL); begin(h); T = h.api.T
    rows = [l.split('\t') for l in (ROOT / 'apps/lab/asks.txt').read_text().split('\n') if l]
    n = 0
    for who, page in (('crake', 'GA06'), ('pell', 'WR03'), ('nance', 'VI03'), ('rudge', 'BU03'), ('toller', 'DR13')):
        show(h, page)
        i = next(i for i, r in enumerate(h.api.K.page().choices.values(), 1) if r['go'].startswith('ask:'))
        for w, words, sets, text in rows:
            if w not in (who, 'all') or words == '?': continue
            cond = ''
            if words[0] == '[':                      # said only when something has happened, or has not
                cond, words = words[1:].split(']', 1); h.api.K.S.flags[cond.lstrip('!')] = 0 if cond[0] == '!' else 1
            for word in words.split(',')[:3]:
                show(h, page); i = next(i for i, r in enumerate(h.api.K.page().choices.values(), 1) if r['go'].startswith('ask:'))
                h.answer(word.title()); press(h, i + 1)
                got = h.api.L.about()
                want = [t.encode().decode('latin-1') for a, b, c, t in rows if any(' %s ' % x in ' %s ' % word for x in b.split(']')[-1].split(',')) and a in (who, 'all')]
                assert got.text in want and (not cond or got.text == text.encode().decode('latin-1')), (who, word, got.text)
                h.shot(); n += 1
            if cond: h.api.K.S.flags[cond.lstrip('!')] = 0
        show(h, page); h.answer('zebra'); press(h, i + 1); assert h.api.L.about().known is False; h.shot()
    for typed, words, ok in (('Dutchess', 'duchess', True), ('the duchess!', 'duchess', True), ('duches', 'duchess', True), ('duke', 'duchess', False), ('Mr. Toler', 'toller', True), ('tea', 'ten', False), ('about your mother', 'mother', True)):
        assert bool(T.hears(typed, words)) == ok, typed
    assert not T.hears('duches', 'duchess', True)
    print('asked %d words of five people, all answered' % n)


def decide(h, rnd):
    """a fight, settled without playing it: 6 in 10 won, some without a killing"""
    G = h.api.G; S = G.S
    r = rnd.random()
    for u in S.units.values():
        if u.side == 1:
            u.hp = max(1, u.hp - rnd.randint(0, 12))
            if r > .7 or rnd.random() < .15: u.under, u.hp = 3, 0
        elif u.side == 2 and r <= .7: h.api.F.leave(S, u, 'dead' if r < .35 else 'left')
    S.over = 'lost' if r > .7 else 'won'
    G.mode = 'over'
    h.api.H.refresh(True); h.run(1500); h.trouble()


first = lambda v: v[0] if isinstance(v, tuple) else v
tried = collections.Counter()


def stuck(T): return not any(first(T.can_walk(p)) for p in T.D.order.values())


def day(k, seen, real=False):
    done = set()
    rnd = random.Random(k)
    h = PC(BUILD, native=ALL, start=100000 + 7919 * k)
    begin(h, 1 + k % 3)
    A = h.api; T, K, L = A.T, A.K, A.L
    words = taps = fights = 0
    log = []
    for step in range(700):
        if A.screen() == 'fight':
            fights += 1
            if real:
                from lab_test import play
                for _ in range(60):
                    play(h, rnd, 10)
                    if A.screen() == 'help': press(h, -1)
                    if A.screen() != 'fight': break
                else: decide(h, rnd)
            else: decide(h, rnd)
            assert A.screen() == 'day', A.screen()
            continue
        code, at = K.S.at, L.screen
        if at == 'read':
            if code not in seen or not log or log[-1] != code: words += WORDS[code]
            log.append(code); seen[code] += 1
            if KIND[code] == 'end': break
        S = T.S
        assert S.water >= 0 and all(1 <= S.hp[n] <= T.max(n) for n in ('you', 'tam', 'tallow', 'copy')) and S.hour <= 23, (S.water, S.hour)
        hits = [r for r in h.api.U.hits.values() if r[2] > 46]
        assert hits, 'nothing to tap at %s %s' % (code, at)
        h.answer(rnd.choice(['Duchess', 'duchess', 'toller', 'tea', 'cheese', 'mother', 'boat', '']))
        rows = [r for r in hits if r[1] == 0 and r[3] == 480]
        foot = [r for r in hits if r[2] >= 650 and r[3] < 480]
        r = None
        if at == 'read' and rows:
            kind = KIND[code]
            fresh = [i for i in range(len(rows)) if (code, i, K.page().choices[i + 1].go) not in done]
            goes = [K.page().choices[i + 1].go for i in range(len(rows))]
            if kind == 'camp' and T.can_sleep() and (not fresh or rnd.random() < .25): r = foot[0]
            elif kind == 'camp' and not T.can_sleep() and (not fresh or rnd.random() < .6): r = foot[-1]
            elif kind == 'hub' and stuck(T): r = foot[1]
            elif kind == 'hub' and (not fresh or rnd.random() < .2): r = foot[rnd.choice((0, 1, 2, 2, 2, 2))]
            else:
                pool = fresh if fresh and rnd.random() < .85 else range(len(rows))
                i = min(pool, key=lambda i: (tried[code, goes[i]], rnd.random())) if rnd.random() < .6 else rnd.choice(list(pool))
                tried[code, goes[i]] += 1; done.add((code, i, goes[i])); r = rows[i]
        elif at == 'chart':
            order = list(T.D.order.values())
            ok = [p for p in order if first(T.can_walk(p))]
            new = [p for p in ok if not T.S.seen[p]]
            if L.about().on and first(T.can_walk(L.about().on)): r = foot[-1]
            elif ok:
                p = T.D.places[rnd.choice(new or ok)]
                h.tap(int(p.x), int(p.y) + 46); taps += 1; continue
            else: h.key('back', 1500); h.trouble(); taps += 1; continue
        elif at in ('read', 'roll'): r = foot[-1] if foot and rnd.random() < .8 else rnd.choice(foot or hits)
        elif rnd.random() < .45: r = rnd.choice(hits)
        else: h.key('back', 1500); h.trouble(); taps += 1
        if r: h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2)); taps += 1
        if A.screen() == 'home': press(h, 1); 
        if step % 37 == 36:                       # put it down, open it again
            before = K.save_text(); h.G.on_leave()
            h = PC(BUILD, native=ALL, store=h.store, start=h.now)
            A = h.api; T, K, L = A.T, A.K, A.L
            if before != K.save_text():
                a, b = before.split('\n'), K.save_text().split('\n')
                raise AssertionError([x for x in zip(a, b) if x[0] != x[1]][:2])
            press(h, 1); h.trouble()
            if L.screen == 'recap': h.shot(); press(h, -1)
        if step % 9 == 0: h.shot()
    else:
        print('day %d did not end: %s %s' % (k, K.S.at, ' '.join(log[-12:])))
        return None
    f = K.S.flags
    return dict(words=words, taps=taps, fights=fights, sigs=f.sigs or 0, walks=T.S.walks, water=T.S.water, pages=len(log), way='caught' if f.caught else 'passed' if f.passed else 'let off')


def days(n, real=0):
    seen, out = collections.Counter(), []
    for k in range(n): out.append(day(k, seen, real=k < real))
    bad = [o for o in out if o is None]
    out = [o for o in out if o]
    mid = lambda key: sorted(o[key] for o in out)[len(out) // 2]
    print('days %d, unfinished %d, ended: %s' % (n, len(bad), dict(collections.Counter(o['way'] for o in out))))
    print('the middle day: %d words, %d pages, %d taps, %d fights, %d walks, %d names, %d drams left' % tuple(mid(k) for k in ('words', 'pages', 'taps', 'fights', 'walks', 'sigs', 'water')))
    print('names on the ticket:', dict(sorted(collections.Counter(int(o['sigs']) for o in out).items())))
    missed = sorted(set(CODES) - set(seen))
    print('pages never reached: %s' % (' '.join(missed) or 'none'))
    assert not bad
    return missed


def puts_down():
    """a fight on the way is put down, by the button and by closing the app, and is the same fight afterward"""
    for close in (False, True):
        h = PC(BUILD, native=ALL); begin(h); show(h, 'BU03'); press(h, 2); A = h.api
        assert A.screen() == 'fight'
        h.tap(400, 649); h.tap(400, 649); press(h, -1)
        was = A.G.save()
        if close:
            h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api
            press(h, 1); assert A.L.screen == 'recap'; press(h, -1)
        else:
            h.key('back'); press(h, 2); assert A.screen() == 'home', A.screen(); press(h, 1)
            if A.L.screen == 'recap': press(h, -1)
        assert A.screen() == 'fight' and re.sub('time=[0-9]+', '', A.G.save()) == re.sub('time=[0-9]+', '', was)
        h.key('back'); press(h, 1); press(h, 1); assert A.screen() == 'day' and A.K.S.at == 'BU22', (A.screen(), A.K.S.at)
    # the app is closed on the last page of a fight, before the button: it still counts
    h = PC(BUILD, native=ALL); begin(h); show(h, 'BU03'); press(h, 2); A = h.api
    for u in A.G.S.units.values():
        if u.side == 2: A.F.leave(A.G.S, u, 'dead')
    A.G.S.over = 'won'; A.G.mode = 'last'; A.G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
    h.tap(240, 300); h.G.on_leave()
    h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api
    press(h, 1); press(h, -1); h.run(1500); assert A.screen() == 'day' and A.K.S.at == 'BU20', (A.screen(), A.K.S.at)
    # the sluice opens while you are at the wreck
    h = PC(BUILD, native=ALL); begin(h); show(h, 'WR09'); h.api.T.S.hour = 17; press(h, -1); assert h.api.K.S.at == 'RO08'
    press(h, -1); assert h.api.T.S.at == 'gate' and h.api.K.S.at == 'GA05'
    print('fights put down and picked up, and the water comes in')


def wild(n, seed):
    rnd = random.Random(seed); h = PC(BUILD, native=ALL); begin(h, 1 + seed % 3)
    been = set()
    for i in range(n):
        l = list(h.api.U.hits.values())
        x, y = rnd.randint(0, 479), rnd.randint(0, 799)
        if l and rnd.random() < .85: r = rnd.choice(l); x, y = min(479, max(0, int(r[1] + rnd.random() * r[3]))), min(799, int(r[2] + rnd.random() * r[4]))
        h.answer(rnd.choice(['', 'Duchess', '===', 'tab\tand|{pipe}', 'x' * 80, 'é']))
        k = rnd.random()
        if k < .92: h.tap(x, y, rnd.choice((50, 300, 600, 1500)))
        elif k < .97: h.key('back')
        else: h.swipe(rnd.choice((1, -1)))
        h.trouble(); been.add(h.api.screen() + ':' + (h.api.L.screen if h.api.screen() == 'day' else ''))
        if i % 20 == 0: h.shot()
        if h.api.screen() == 'home' and rnd.random() < .7: press(h, 1); h.trouble()
    print('wild finger: %d moves, %d screens, %d commands at most, %d pictures at most, save %s bytes' % (n, len(been), h.most_ops, h.most, h.api.K.save_size))
    assert h.most <= 6


def slow(n):
    for busy, lose in ((200, True), (450, False), (900, True)):
        rnd = random.Random(busy); h = PC(BUILD, busy=busy, lose=lose, native=ALL); begin(h); h.run(4000); blind = stale = acted = 0
        for i in range(n):
            l = list(h.api.U.hits.values()); r = rnd.choice(l)
            x, y = max(0, min(479, int(r[1] + r[3] / 2))), int(r[2] + r[4] / 2)
            h.answer('tea'); h.ev('down', x, y); h.run(60)
            seen, was, ig = h.seen, h.where(), h.api.H.ignored
            h.ev('up', x, y, 'tap')
            if h.api.H.ignored == ig: acted += 1; blind += seen != was
            h.run(rnd.choice((80, 250, 600, 1200)))
            if i % 10 == 9: h.run(5000); stale += h.seen != h.where()
        print('panel busy %d ms, loses requests %s: acted on %d, too early %d, unseen %d, stale %d' % (busy, lose, acted, h.api.H.ignored, blind, stale))
        assert not blind + stale


if __name__ == '__main__':
    q = sys.argv[1:] == ['quick']
    t = time.time()
    every_page(); every_screen(); asking(); puts_down()
    missed = days(24 if q else 120, 1 if q else 4)
    for s in range(1 if q else 3): wild(300 if q else 1000, s)
    slow(80 if q else 200)
    print('all passed in %d s' % (time.time() - t))
