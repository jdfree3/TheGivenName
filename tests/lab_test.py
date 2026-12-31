"""Given Lab on the pretend reader: every word spoken for, whole fights played by tapping, saves, broken hosts, a slow panel.

    python3 tests/lab_test.py [quick]
"""
import random, re, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pc import *
ROOT = Path(__file__).resolve().parent.parent
BUILD = str(ROOT / 'apps/lab/build')
ALL = ('hex', 'base64', 'zlib')


def words():
    """every caption the rules can ask for is there, and none is there for nothing"""
    have = {l.split('\t')[0] for l in ((ROOT / 'apps/lab/words.txt').read_text() + (ROOT / 'apps/lab/words2.txt').read_text()).split('\n') if '\t' in l and l[0] != '#'}
    h = PC(BUILD, native=ALL)
    want = set()
    for name, k in h.api.F.KIND.items():
        if k.side != 2: continue
        for key in k:
            m = re.match(r'do_(\w+)$', str(key))
            if m: want.add('%s.%s' % (name, m[1]))
        want |= {name + '.dazed', name + '.dead'}
        for l in (k.says.values() if k.says else []):
            want |= {'say.' + x for x in (l.yes, l.no) if isinstance(x, str)} | ({'say.sheet%d' % i for i in range(1, 6)} if l.yes and not isinstance(l.yes, str) else set())
    five = (ROOT / 'apps/lab/app/src/five.lua').read_text()
    want |= {'say.r_' + k for k in re.findall(r"B\.report\('(\w+)'", five)} | {'porter.misses', 'porter.helps', 'porter.idles', 'guest.all', 'guest.given', 'treasurer.shuts', 'say.inkind', 'lost.off'}
    base = {re.sub(r'\.(hit|miss)$', '', x) for x in have}
    missing = sorted(w for w in want if w not in base)
    hitmiss = sorted(b for b in base if (b + '.hit' in have) != (b + '.miss' in have))
    print('captions %d, missing: %s, half: %s' % (len(have), ' '.join(missing) or 'none', ' '.join(hitmiss) or 'none'))
    assert not missing and not hitmiss


def terms():
    """everything in a fight is explained, the numbers are the ones in the rules, and every page fits"""
    h = PC(BUILD, native=ALL); A = h.api; F, G = A.F, A.G
    T = {l.split('\t')[0]: l.split('\t')[1:] for l in ((ROOT / 'engine/terms.txt').read_text() + (ROOT / 'apps/lab/terms.txt').read_text()).split('\n') if '\t' in l and l[0] != '#'}
    A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1); S = G.S
    used = set()
    for n, s in F.SKILL.items():
        name, by, t = T['s.' + n]
        assert name == s.name, n
        if s.harm: assert t.startswith('{%s} harm' % n), n
        if s.choice: assert 'you choose' in t, n
        if s.reach and 1 < s.reach < 9: assert 'up to %d squares away' % s.reach in t, n
        if s.reach == 1: assert 'beside you' in t, n
        used |= set(by.split(','))
    for n, i in F.ITEM.items():
        assert n in T['s.' + n][0].lower() or T['s.' + n][0] == i.name, n
        if i.reach > 1: assert 'up to %d squares away' % i.reach in T['s.' + n][2], n
    for n, x in F.KIND.items():
        if x.side != 2: continue
        moves = set(A.Rd.MOVES[n].split(','))
        does = {str(k)[3:] for k in x if str(k).startswith('do_')} - {'comes'} | ({'comes'} & moves) | ({'waits'} if n == 'curate' else set())
        assert moves - {'gang'} == does - ({'nears', 'after', 'carries', 'runs'} if n == 'remover' else set()), (n, moves, does)      # those are only walking
        for m in moves: assert 'm.' + m in T, m
        by = set(T['f.' + n][1].split(',')); used |= by
        for flag, term in (('heavy', 'heavy'), ('drowned', 'drowned'), ('flies', 'flies')): assert bool(x[flag]) == (term in by), (n, flag)
        assert T['f.' + n][0].lower() == x.name.lower(), n
    # what stands for a number is one, for everybody: in the terms, on the goods, and in what each trade says of itself
    said = [q[2].encode().decode('latin-1') for q in T.values()] + [x for g in A.T.D.goods.values() for x in [g.about or '', g.short or ''] + list((g.facts or h.L.table()).values()) + list(g.text.values())]
    said += [k.about or '' for k in F.KIND.values()] + [F.SKILL[n].gives or '' for n in F.SKILL] + [c.sub for n in F.SKILL if F.SKILL[n].choice for c in F.SKILL[n].choice.values()]
    for s in said: assert not re.search(r'\{(?!n\})', F.tell(None, s)), F.tell(None, s)
    # a good stretch of the rules themselves, against what is said of them
    def t(k): return T['t.' + k][2]
    assert 'Everybody has two' in t('action') and '3 rounds' in t('under') and 'fills to 6' in t('swell')
    pages = leaves = 0
    for size in ('medium', 'small'):
        A.U.set_size(size)
        for depth in (1, 2, 3):
            S.depth = depth
            ats = []
            for u in S.units.values():
                if u.side == 1: ats += [dict(skill=n, u=u) for n in list(F.KIND[u.kind].does.values()) + [F.KIND[u.kind].breaker]]
                if u.side == 2: ats.append(dict(foe=u))
            who = S.units[1]
            ats += [dict(skill=n, u=who) for n in ('hew', 'trip', 'cut', 'whack') if F.SKILL[n]] + [dict(term=k) for k in T if k[0] in 'st'] + [dict(all=True)]
            for k in ('linkman', 'wrecker', 'lanternmouth', 'sheeted', 'clock', 'understudy', 'porter', 'lend', 'treasurer', 'guest', 'sleeper', 'remover', 'overflow', 'collector'):
                f = h.L.table_from(dict(S.units[5].items())); f.kind = k; f.of = f.want = 1; ats.append(dict(foe=f))
            for at in ats:
                G.mode = 'read'; A.Rd.open(h.L.table_from(at)); pages += 1
                for leaf in range(9):
                    A.H.refresh(True); h.run(1500); h.trouble(); leaves += 1
                    if leaf == 0: first = len(h.panel)
                    if leaf < 2 and depth == 2: h.shot()
                    foot = [q for q in A.U.hits.values() if q[2] >= 700]
                    if G.place().split('.')[-1] != str(leaf + 1): break
                    if len(foot) < (2 if at.get('all') else 3): break
                    press(h, -1)
    # held, read and put away again: the board is the same picture, and nothing has been spent
    A.U.set_size('medium'); S.depth = 2; G.mode = 'act'; G.changed(); A.H.refresh(True); h.run(1500)
    was = bare(h, S); made = A.P.made
    for q, says in ((A.U.holds[2], True), (A.U.holds[3], False), (A.U.holds[5], True)):
        h.hold(int(q[1] + q[3] / 2), int(q[2] + q[4] / 2), says=says); assert G.mode == 'read', q[2]
        c = h.cost(lambda: press(h, 1 + sum(x[2] < 700 for x in A.U.hits.values()))); assert G.mode == 'act', G.place()
    assert bare(h, S) == was, (was, F.pack(S))
    h.tap(16 + 22 + 45, 454 + 20); assert G.mode == 'read', 'the question mark'
    assert h.key('back') is not False and G.mode == 'act'
    print('terms: %d explained, %d pages on %d leaves, back to the board in %d steps' % (sum(k[0] == 't' for k in T), pages, leaves, c))


def yard():
    h = PC(BUILD, native=ALL)
    for size in ('medium', 'small'):
        h.api.U.set_size(size)
        for k in ('1', '2', '3', '4', '5', '6', '7', '8a', '8b', '8c'):
            h.api.yard(k); h.api.H.refresh(True); h.run(1500); h.trouble(); h.shot()
        theirs(h, lambda: h.api.yard('6'), press, lambda: h.api.step())
    print('the yard: ten pages, two sizes, and the turn of the others both ways')


DICE = {'yours': 0, 'theirs': 0}


READ, LOST = [0], set()
def bare(h, S): return re.sub(r'(time|taps|sel)=[\d.]+;?', '', h.api.F.pack(S))     # a fight, but for the clock


def play(h, rnd, steps, costs=None):
    """somebody who mostly presses sensible things"""
    A, G = h.api, h.api.G
    for _ in range(steps):
        if A.screen() != 'fight': return
        m = G.mode
        l = [q for q in A.U.hits.values() if q[2] > 46]
        if m in ('act', 'more') and len(A.U.holds) and rnd.random() < .06:    # reads about something. The fight waits
            q = rnd.choice(list(A.U.holds.values())); was = bare(h, G.S)
            h.hold(int(q[1] + rnd.random() * q[3]), int(q[2] + rnd.random() * q[4]), says=rnd.random() < .7)
            if G.mode == 'read': READ[0] += 1; now = bare(h, G.S); assert now == was, 'reading changed something: ' + next((was[max(0, i - 60):i + 60] + ' -> ' + now[max(0, i - 60):i + 60] for i in range(min(len(was), len(now))) if was[i] != now[i]), 'length')
            continue
        if m == 'act':
            r = rnd.random()
            if r < .5: x, y = 90 + 155 * rnd.choice((0, 0, 0, 1, 2)), 589
            elif r < .72:
                q = rnd.choice([q for q in l if q[3] in (38, 40) and q[2] < 454]); x, y = q[1] + q[3] // 2, q[2] + q[4] // 2
            elif r < .82: x, y = 250, 649
            elif r < .86: x, y = 80, 649
            elif r < .95: x, y = 400, 649
            else: x, y = rnd.choice((60, 220, 380)), 710
        else:
            q = rnd.choice(l); x, y = q[1] + q[3] / 2, q[2] + q[4] / 2
        was = G.place()
        rnd_before = G.S and tuple(G.S.rnd.values())
        c = h.cost(lambda: h.tap(int(x), int(y)))
        if G.lost: LOST.add((bool(G.S and G.S.look), G.lost)); G.lost = None
        if G.S and A.screen() == 'fight' and tuple(G.S.rnd.values()) != rnd_before:      # a die was thrown: is it on the page?
            if G.mode == 'foes':
                ds = [e.d for e in G.events.values() if e.d]; DICE['theirs'] += len(ds); assert all(1 <= d <= 20 for d in ds)
            elif G.S.roll:                                  # some things choose somebody at random, and throw nothing
                assert G.die and G.die.say == G.say and G.die.d == G.S.roll.d and 1 <= G.die.d <= 20, (G.mode, G.say); DICE['yours'] += 1
        if costs is not None: costs.append((c, m, 'moved' if G.place().split('.')[2:-1] != was.split('.')[2:-1] else 'still'))


def fights(n):
    costs, ends, seen = {None: [], 'n': [], 'd': []}, {}, set()
    for k in range(n):
        rnd = random.Random(k)
        h = PC(BUILD, native=ALL, start=100000 + 7919 * k)
        which = ('low', 'light')[k % 2]
        if k % 5 == 4: h.api.U.set_size('small')
        h.api.intro(which); h.api.H.refresh(True); h.run(1500); h.shot()
        press(h, (2, 3, 4)[k % 3] - 1)
        press(h, -1)
        bone = (None, 'n', 'd')[k % 3]                 # two in three in the bone look, on both boards
        if bone: h.api.G.S.look = bone; h.api.G.changed(); h.api.H.refresh(True); h.run(1500)
        for part in range(40):
            play(h, rnd, 12, costs[bone])
            h.shot(); seen.add(h.api.G.mode)
            if h.api.screen() == 'help': press(h, -1)
            if h.api.screen() != 'fight': break
            if part % 3 == 2:                    # put the reader down, and pick it up
                before = h.api.G.save()
                h.G.on_leave()
                h = PC(BUILD, native=ALL, store=h.store, start=h.now)
                if h.api.kept() is None: break
                assert h.api.kept() == before, 'the fight came back different'
                press(h, 2); h.trouble()                    # under The drill hall
                assert h.api.screen() == 'fight' and h.api.G.S.look == bone
        ends[h.api.screen()] = ends.get(h.api.screen(), 0) + 1
        h.shot()
        assert h.most <= 6 and h.most_ops < 300
    for name, both in (('plain', costs[None]), ('bone', costs['n'] + costs['d'])):
        for tag in ('still', 'moved'):
            l = sorted(c for c, m, t in both if t == tag)
            print('%s, taps where the board %s: %d, middle %d steps, nine in ten under %d, worst %d' % (name, 'stayed' if tag == 'still' else 'changed', len(l), l[len(l) // 2], l[len(l) * 9 // 10], l[-1]))
    assert not LOST, LOST                          # nothing that is said is cut off at the end of its panel
    print('fights %d, ended on: %s, modes seen: %s, save %d bytes' % (n, ends, ' '.join(sorted(seen)), len(h.store.get('fight.txt', ''))))


def moved(n):
    """what the board says about who will be moved is what happens, and a walk is shown before it is taken (0.3.7)"""
    checked = {}; ways = 0
    for k in range(n):
        rnd = random.Random(900 + k); h = PC(BUILD, native=ALL, start=100000 + 7919 * k); A = h.api; F, G = A.F, A.G
        A.intro(('low', 'light')[k % 2]); A.H.refresh(True); h.run(1500); press(h, -1)
        for part in range(12):
            play(h, rnd, 4)
            if A.screen() != 'fight': break
            S = G.S; text = F.pack(S)
            for u in list(S.units.values()):
                if u.side != 1 or not F.up(u): continue
                for q in list(F.reach(S, u).values()):
                    way = list(F.way(S, u, q).values()); ways += 1
                    assert way and (way[-1].c, way[-1].r) == (q.c, q.r), 'a way that does not arrive'
                    c, r = u.c, u.r
                    for s in way: assert abs(s.c - c) + abs(s.r - r) == 1; c, r = s.c, s.r
                    assert len(way) <= q.steps
                for name in [x for x in F.SKILL if F.SKILL[x].moves] + ['push']:
                    for t in list(S.units.values()):
                        if t.id == u.id or t.gone or t.under: continue
                        if name == 'push':
                            ok = F.can_push(S, u, t); ok = ok[0] if isinstance(ok, tuple) else ok
                            if t.kind == 'barrel' or not ok: continue
                        elif t.side == 0 and not F.KIND[t.kind].push or t.side != 2 and F.SKILL[name].on == 'foe': continue
                        froms = [None]
                        if name != 'push' and F.SKILL[name].on == 'foe':
                            q = F.approach(S, u, t, F.SKILL[name].reach)
                            if F.dist(u, t) > F.SKILL[name].reach: froms = [q] if q else []
                        for q in froms:
                            said = F.would(S, u, name, t, q)
                            S2 = F.unpack(text); S2.log = S2.log or h.L.table(); u2, t2 = S2.units[u.id], S2.units[t.id]; t2.hp = 999
                            if q: u2.c, u2.r = q.c, q.r
                            was = (t2.c, t2.r)
                            if name == 'push': F.push(S2, u2, t2)
                            elif F.SKILL[name].choice: F.SKILL[name].choice[1].act(S2, u2, t2)      # the first thing to choose is the one that moves them
                            else: F.SKILL[name].after(S2, u2, t2, 1)
                            went = (t2.c, t2.r) != was
                            assert went == bool(said), (name, t.kind, said)
                            if went: assert (said[1].c, said[1].r) == (t2.c, t2.r), (name, t.kind)
                            checked[name] = checked.get(name, 0) + 1
            assert F.pack(S) == text, 'looking at it changed the fight'
    assert {'ram', 'bell', 'throw', 'haul', 'push', 'line'} <= set(checked), checked
    # one tap shows the walk, the next one goes. Anything else leaves it
    h = PC(BUILD, native=ALL, start=103000); A = h.api; G = A.G
    for look in (None, 'n'):
        A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1); S = G.S; S.look = look; G.tgt = 6; G.changed(); A.H.refresh(True); h.run(1500)
        def board(): return h.shot().crop((0, 46, 480, 454)).tobytes()
        was, plain = bare(h, S), board()
        h.tap(90, 610); assert G.plan and G.plan.name == 'bell' and bare(h, S) == was and board() != plain and 'Tap again' in h.words(), h.words()
        q = G.plan.q; shown = board()
        h.hold(90, 610); assert G.mode == 'read' and 'It does not reach from where you stand' in h.words(), h.words()
        press(h, 5); assert G.mode == 'act' and G.plan and board() == shown, 'reading about it does not leave it'

        free = [r for r in A.F.reach(S, S.units[1]).values() if (r.c, r.r) != (q.c, q.r)][0]; x, y = A.G.centre(free.c, free.r); h.tap(int(x), int(y) + 46)
        assert not G.plan and bare(h, S) == was and board() == plain, 'another square leaves it, and nobody has moved'
        h.tap(90, 610); h.tap(400, 610); assert not G.plan or G.plan.name != 'bell'
        G.sel = 1; S.units[1].acts = 2; S.units[1].c, S.units[1].r = 0, 3; G.say = None; G.changed(); A.H.refresh(True); h.run(1500)
        G.tgt = 6; A.H.refresh(True); h.run(1500)
        h.tap(90, 610); q = G.plan.q; h.tap(90, 610); u = S.units[1]
        assert (u.c, u.r) == (q.c, q.r) and u.acts == 0 and S.roll and not G.plan, 'the second tap walks and rings'
        # by the ring instead of the button
        A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1); S = G.S; S.look = look; G.tgt = 6; G.changed(); A.H.refresh(True); h.run(1500)
        h.tap(90, 610); q = G.plan.q; x, y = A.G.centre(q.c, q.r); h.tap(int(x), int(y) + 46); u = S.units[1]
        assert (u.c, u.r) == (q.c, q.r) and u.acts == 0, 'so does the ring'
    print('who is moved: %s, all as the board said. Ways walked %d. A walk is shown first' % (', '.join('%s %d' % x for x in sorted(checked.items())), ways))


def look():
    """the bone look, on trial (0.3.5): every page of it by day and after dark, in both sizes of letter, and nothing else touched"""
    h = PC(BUILD, native=ALL); A, G = h.api, h.api.G
    def show(): A.H.refresh(True); h.run(1500); h.trouble(); return h.shot()
    def ink(im): return 255 - sum(im.convert('L').resize((48, 80)).tobytes()) / 3840
    A.open('home'); show(); pages = 0
    say = {k: [o[2] for o in q.o.values()] if q.o else [q.b[2]] for k, q in A.TALK.items()}
    for k, l in say.items():
        for t in l: assert t == 'done' or t in say, (k, t)
    for size in ('medium', 'small'):
        A.U.set_size(size)
        for hour in 'dn':
            A.hour(hour); A.open('look'); show(); A.open('saw'); show(); dark = []
            for k in say:                                            # every page, with and without a die
                for die in (None, 20) if k in ('3', '3x') else (None,):
                    A.open('talk'); A.SAY.at, A.SAY.die = k, die; dark.append(ink(show())); pages += 1
                    hits = [q for q in A.U.hits.values()]
                    assert len(hits) == len(say[k]) and all(q[2] + q[4] <= 800 for q in hits), k
                    for a, b in zip(hits, hits[1:]): assert a[2] + a[4] <= b[2] + 6, k
            assert (min(dark) > 90) == (hour == 'n'), (hour, min(dark), max(dark))
    # from the page of the trial to the end of the talk, by its buttons, both ways through the dice
    A.U.set_size('medium'); ends = set()
    for s in range(40):
        rnd = random.Random(s); A.open('look'); show()
        q = [q for q in A.U.hits.values() if q[4] == 60][1]; h.tap(200, q[2] + 30)
        while A.screen() == 'talk': ends.add(A.SAY.at); press(h, rnd.randint(1, len(A.U.hits)))
        assert A.screen() == 'look'
    assert ends == set(say), set(say) - ends
    # one empty frame before a page of another kind, and never without being asked for
    blank = lambda: A.H.blanks or 0
    assert blank() == 0
    for c in ('white', 'black'):
        A.SET.clear = c; A.open('look'); show(); n = blank()
        q = [q for q in A.U.hits.values() if q[4] == 60][0]; h.tap(200, q[2] + 30)
        if A.screen() != 'fight': raise AssertionError(A.screen())
        assert blank() == n + 1 and h.words().count('Round'), 'the page comes after the empty one'
        n = blank(); q = [q for q in A.U.hits.values() if q[3] in (38, 40) and q[2] < 454][0]; h.tap(int(q[1] + 19), int(q[2] + 19)); assert blank() == n, 'a walk is the same page'
        h.tap(100, 20); assert A.screen() == 'help' and blank() == n + 1
        A.yard('1'); show(); n = blank(); press(h, -1); assert blank() == n, 'the plain pages are left alone'
        A.G.S = None
    A.SET.clear = 'none'
    # the hour changed in the middle of a fight, and put down and picked up in it
    A.open('look'); show(); q = [q for q in A.U.hits.values() if q[4] == 60][0]; h.tap(200, q[2] + 30); was = bare(h, G.S)
    for k in range(4):
        look = G.S.look; h.tap(100, 20); assert A.screen() == 'help'
        q = [q for q in A.U.hits.values() if 640 < q[2] < 700][1]; h.tap(int(q[1] + 50), 670)
        assert A.screen() == 'fight' and G.S.look != look and (ink(h.shot()) > 90) == (G.S.look == 'n')
    assert bare(h, G.S) == was
    A.hour('n'); show(); one = h.shot(); h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A, G = h.api, h.api.G
    assert A.SET.hour == 'n'; A.open('look'); A.H.refresh(True); h.run(1500); q = [q for q in A.U.hits.values() if q[4] == 60][0]; h.tap(200, q[2] + 30)
    assert G.S.look == 'n' and h.shot().tobytes() == one.tobytes(), 'the fight came back looking different'
    for size in ('medium', 'small'):                 # what is said of everybody's skills fits on the bone
        A.U.set_size(size)
        for t in ['It fills when you are hurt, when a friend goes under, and by your trade. At 6: ' + A.F.tell(None, k.gives) + '.' for k in A.F.SKILL.values() if k.gives] + [A.F.says(k) for k in A.F.KIND.values() if k.about]:
            G.say = t; G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); assert not G.lost, G.lost
    A.U.set_size('medium')
    h.tap(100, 20); q = [q for q in A.U.hits.values() if 640 < q[2] < 700]; assert len(q) == 2
    for size in ('small', 'medium'):                # the page under the heading clears its own buttons
        A.U.set_size(size); A.H.refresh(True); h.run(1500); assert max(op[2] for op in h.panel if op[0] == 'text' and op[2] < 700) < 626
    A.open('results'); A.H.refresh(True); h.run(1500); h.shot(); assert 'Fights and talk' in h.words(), h.words()
    A.open('home'); A.H.refresh(True); h.run(1500)
    A.G.S = None; A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1); assert G.S.look is None and ink(h.shot()) < 90, 'the other fights stay plain'
    print('the new look: %d pages of talk, both hours, both sizes, empty frames only where asked for' % pages)


def hall(n):
    """the drill hall: any trade, any way, any level, played by tapping, put down and picked up, and nothing left behind in the other fights"""
    costs, pressed, ends, seen, walks, said, out = [], set(), {}, 0, 0, {}, 0
    h = PC(BUILD, native=ALL); A = h.api; F, C = A.F, A.C
    ways = {k: list(v.ways.values()) for k, v in F.TRADES.items()}
    was = {k: (C.BEFORE[k].trade, len(C.BEFORE[k].does), C.BEFORE[k].guard) for k in C.BEFORE}
    for size in ('medium', 'small'):                 # what is said of every one of them fits, wherever it is said
        A.U.set_size(size)
        for trade in ways:
            for i, way in enumerate(ways[trade]):
                H = A.HALL(); H.trade, H.way, H.school, H.level, H.all, H.friends = trade, way, ('lamp', 'bell', 'brine', 'bone')[len(trade) % 4], (1, 3, 6, 10)[(len(trade) + i) % 4], i == 1, 1 + (len(trade) + i) % 5
                H.salt, H.depth, H.fight = (0, 4, 8)[i], 1 + (len(trade) + i) % 4, list(A.C.HALLS.values())[seen % len(A.C.HALLS)]
                for p in ('hall', 'hallwho', 'hall2', 'salt'):
                    A.open(p); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
                    if p != 'hallwho': assert max(op[2] for op in h.panel if op[0] == 'text' and op[2] < 716) < 698 or p == 'salt', (p, trade, way)
                seen += 1
        for f in A.C.HALLS.values():                 # and what is said before every fight, with somebody gone as well
            for d in (2, 3, 4):
                H.fight, H.depth = f, d; H.out.tallow = 0 if d == 4 else None; H.friends = 1
                A.open('hall2'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); assert max(op[2] for op in h.panel if op[0] == 'text' and op[2] < 716) < 698, (f, d)
        for who in A.C.PEOPLE:                       # everybody walks home, and has left each of three things
            for what in range(3):
                H.out[who] = 0; A.walk(who); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
                l = sorted((q for q in A.U.hits.values() if q[2] > 60), key=lambda q: q[2]); assert len(l) == 3
                h.tap(200, int(l[what][2] + 20)); assert H.out[who] is None and H.home[who] == ('matter', 'trade', 'you')[what]; h.shot()
                H.friends = next(i for i in range(1, 6) if who == 'you' or who in A.C.FRIENDS[i].values()); C.drill(H); k = F.KIND[who]
                assert k.drowned and k.hush and bool(k.strange) == (what == 2) and (what != 1 or k.more is None and k.ways is None), (who, what)
                press(h, -1); assert A.screen() == 'hall2'; walks += 1
        for who in list(H.home): H.home[who] = None
        C.usual()
    for k in range(n):
        rnd = random.Random(4000 + k); h = PC(BUILD, native=ALL, start=100000 + 7919 * k); A, G = h.api, h.api.G
        if k % 5 == 4: A.U.set_size('small')
        H = A.HALL(); H.trade = rnd.choice(sorted(ways)); H.way = rnd.choice(ways[H.trade]); H.school = rnd.choice(('lamp', 'bell', 'brine', 'bone')); H.level = rnd.choice((1, 3, 6, 10)); H.all = rnd.random() < .5
        H.friends = 1 + k % 5; H.fight = list(A.C.HALLS.values())[k % len(A.C.HALLS)]; H.depth = 1 + (k + k // 10) % 4; H.salt = rnd.randrange(11)
        if k % 7 == 3: H.out[list(A.C.FRIENDS[H.friends].values())[k % 3]] = 1
        if k % 7 == 5: H.home[list(A.C.FRIENDS[H.friends].values())[k % 3]] = rnd.choice(('matter', 'trade', 'you'))
        A.SET.hour = 'dn'[k % 2]; A.open('hall2'); A.H.refresh(True); h.run(1500); h.shot(); press(h, -1); assert A.screen() == 'fight'
        h.shot(); alike(h, G.S)
        for part in range(30):
            c = []; play(h, rnd, 10, c); costs += [(x, H.trade, H.fight, m_, w_) for x, m_, w_ in c]
            if A.screen() == 'fight' and G.S and not G.S.over and G.mode == 'act':        # something from the list, by hand
                u = G.S.units[G.sel]; more = list(A.F.KIND[u.kind].more.values()) if A.F.KIND[u.kind].more else []
                if more and u.acts > 0:
                    G.mode = 'craft'; A.H.refresh(True); h.run(1500); h.shot()
                    l = [q for q in A.U.hits.values() if q[3] == 480 and q[4] < 90 and q[2] > 480]; q = rnd.choice(l)
                    costs.append((h.cost(lambda: h.tap(200, int(q[2] + q[4] / 2))), 'craft', H.fight)); h.trouble(); h.shot(); pressed.add(G.mode)
                    if G.lost: LOST.add((True, G.lost)); G.lost = None
            if A.screen() == 'fight' and G.S and not G.S.over and G.mode == 'act' and G.S.units[G.sel].acts > 0 and rnd.random() < .5:      # and a name, typed
                word = rnd.choice(('Cold Harriet', 'cold hariet', 'nineteen men', 'MOTHER THRIFT', 'a clock', 'Tam', 'you', 'wrecker', 'my aunt'))
                G.mode = 'more'; G.list_of = None; A.H.refresh(True); h.run(1500)
                q = min((q for q in A.U.hits.values() if q[3] == 480 and q[2] > 480), key=lambda q: q[2]); acts = G.S.units[G.sel].acts; called = dict(G.S.called or {}); u = G.S.units[G.sel]
                h.answer(word); costs.append((h.cost(lambda: h.tap(200, int(q[2] + q[4] / 2))), 'aloud', H.fight)); h.trouble(); h.shot(); assert h.kb[0] == 'Say which name?' and (G.mode == 'act' and G.say or G.mode in ('told', 'last') and G.told), (h.kb, G.mode, G.say, G.told, word, A.screen(), u.acts, acts)
                came = acts - u.acts if A.F.up(u) else 1; came = 1 if came == 2 and word.lower().startswith('cold') and not u.acts else came      # frozen where they stood
                assert came in (0, 1) and (dict(G.S.called or {}) == called or came) and (G.mode != 'act' or not came), (word, came, acts, u.acts, u.hp, u.under, u.gone, G.mode, G.say, G.told, G.S.over); said[word] = said.get(word, 0) + came
                if G.mode == 'told': press(h, -1); assert G.mode == 'act'
                if word == 'cold hariet' and H.depth > 2: assert not came
                if G.lost: LOST.add((True, G.lost)); G.lost = None
            if A.screen() == 'help': press(h, -1)
            if A.screen() == 'fight' and part % 7 == 3 and G.S and not G.S.over:
                before = G.save(); h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A, G = h.api, h.api.G
                assert A.kept() == before; A.H.refresh(True); h.run(1500); i = [x for x in h.words().split('\n')]
                assert A.hall_go(A.kept()) is not False and A.screen() == 'fight'; A.H.refresh(True); h.run(1500); h.shot()
                H = A.HALL()
            if A.screen() != 'fight': break
        ends[A.screen()] = ends.get(A.screen(), 0) + 1; h.shot(); assert h.most <= 6; out += any(u.gone == 'out' for u in (G.S.units.values() if G.S else ()))
        assert 0 <= H.salt <= 10
        A.open('home'); A.H.refresh(True); h.run(1500)
        for kk, v in was.items(): assert (A.F.KIND[kk].trade, len(A.F.KIND[kk].does), A.F.KIND[kk].guard) == v, 'somebody came back from the hall changed: ' + kk
    assert not LOST, LOST
    costs.sort()
    print('the hall: %d pages of who does what, %d fights, ended on %s, from the list into %s; dearest tap %d steps (%s); %d walks home, names that were answered %s, up the stair in %d' % (seen, n, ends, ' '.join(sorted(pressed)), costs[-1][0], costs[-1][1], walks, said, out))
    assert costs[-1][0] <= 550000, costs[-3:]        # the whole board, its ground and all the bone drawn again, on The Last Stair; the fights before it went to 385,000


def five():
    """boards of other shapes, buildings, and the four fights that go with them, by the rules and by tapping; and the fire"""
    h = PC(BUILD, native=ALL); A = h.api; F, C, G, H = A.F, A.C, A.G, A.HALL()
    T = h.L.table_from
    def go(where, depth=2, friends=1):
        H.fight, H.friends, H.depth, H.level, H.trade, H.way = where, friends, depth, 3, 'lead', 'seawall'
        F.SWING[1], F.SWING[2] = 1, 1            # they hit exactly as hard as is written, for this
        A.hall_go(); G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); return G.S
    def show(): G.say = None; G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); return h.words()
    def by(S, kind): return [u for u in S.units.values() if u.kind == kind and not u.gone]
    def sq(c, r): return T(dict(c=c, r=r))
    # buildings: nobody stands on one, and how far it is is counted round it. Squares that are not there are not there
    for where in ('lend', 'guests', 'fund'):
        S = go(where); walls = {(u.c, u.r) for u in by(S, 'wall')}; gone = {(c, r) for r in range(5) for c in range(6) if S.gaps and S.gaps[r * 6 + c] != '#'}
        assert bool(walls) == (where != 'fund') and bool(gone) == (where != 'lend')
        def true(a, b):                              # the same again, worked out another way
            seen, todo = {a: 0}, [a]
            for q in todo:
                for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = (q[0] + d[0], q[1] + d[1])
                    if 0 <= n[0] < 6 and 0 <= n[1] < 5 and n not in walls and n not in seen: seen[n] = seen[q] + 1; todo.append(n)
            return seen[b]
        free = [(c, r) for r in range(5) for c in range(6) if (c, r) not in walls]
        for a in free:
            assert F.on(*a) == (a not in gone)
            for b in free: assert F.dist(sq(*a), sq(*b)) == (true(a, b) if walls else abs(a[0] - b[0]) + abs(a[1] - b[1])), (where, a, b)
        for u in S.units.values():
            if u.side in (1, 2):
                for q in F.reach(S, u).values(): assert (q.c, q.r) not in walls | gone and F.way(S, u, q)
        for q in gone | walls: F.lay(S, q[0], q[1], 'oil'); assert not F.ground(S, *q)
    S = go('low'); assert F.dist(sq(0, 0), sq(5, 4)) == 9 and F.on(0, 0), 'the last place is still in force'
    # the Night Shift: a touch, somebody stands in, and changes back
    S = go('shift'); you, p = S.units[1], by(S, 'porter')[0]; assert p.want == 1 and [q.want for q in by(S, 'porter')] == [1, 2, 3, 4]
    p.c, p.r, p.knows = 0, 1, True; at = (you.c, you.r); you.hp -= 6; hp = you.hp
    assert 'and will not miss' in A.W.means(S, p, F.intent(S, p)), A.W.means(S, p, F.intent(S, p))
    F.their_turn(S); assert you.gone == 'off' and p.side == 3 and (p.c, p.r) == at and not S.over
    w = by(S, 'wrecker')[0]; w.c, w.r = 1, 2; S.units[4].c = 3; S.units[3].hp = S.units[3].max; all_ = lambda: {u.id: u.hp for u in S.units.values() if u.side in (2, 3)}; life = all_(); words_ = show(); assert 'standing in' in words_
    F.their_turn(S); assert not you.gone and p.side == 2 and p.signs and you.hp >= hp and sum(life[k] - v == 8 for k, v in all_().items()) == 1 and (you.c, you.r) == at and you.acts == 2, (you.gone, all_(), life)
    q = next(l for l in F.lines(S, you, p).values() if 'hurt' in l.l.text) if F.dist(you, p) <= 2 else None
    p.c, p.r = 0, 1; S.units[2].c, S.units[2].r = 5, 0; you.acts = 2
    lines = {l.l.text: l for l in F.lines(S, you, p).values()}; assert len(lines) == 5, list(lines)
    F.speak(S, you, p, lines['Report: there is a fire.']); assert not p.gone and p.knows, 'it was not true'
    F.speak(S, you, p, lines['Report: somebody is hurt.']); assert p.gone == 'left' and S.told.hurt
    q = by(S, 'porter')[0]; u = S.units[q.want]; q.c, q.r = u.c, u.r; assert not any('hurt' in l.l.text for l in F.lines(S, u, q).values()), 'it is only news once'
    S = go('shift')
    for x, y in zip(by(S, 'porter'), (1, 2, 3, 4)): A.Bo.relieve(S, x, S.units[y])
    assert S.over == 'lost' and S.off and not any(u.gone == 'off' for u in S.units.values()); G.mode = 'over'; G.ended(); A.H.refresh(True); h.run(1500); h.shot(); assert 'tucked in' in h.words()
    # Mr Lend: a button goes, and comes back
    S = go('lend'); l, you = by(S, 'lend')[0], S.units[1]; k = F.KIND.you; hit = F.intent(S, l)
    A.Bo.peg(S, you); name = next(iter(you.lost)); assert name == k.does[3] and F.can(S, you, name)[1] == 'Taken' and len([o for o in by(S, 'post') if o.has]) == 1
    G.sel, G.tgt = 1, next(o.id for o in by(S, 'post') if o.has); you.acts = 2; assert 'On a post' in show(); G.say = None
    post = S.units[G.tgt]; assert A.G.shape(S, post, False) == 'f48'
    ok = F.can_push(S, you, post); assert ok[0] is False
    you.c, you.r = next((c, r) for c, r in ((post.c + 1, post.r), (post.c - 1, post.r), (post.c, post.r + 1), (post.c, post.r - 1)) if F.on(c, r) and not F.at(S, c, r))
    show(); h.tap(90, 610); assert not you.lost[name] and not post.has and you.acts == 1 and 'has it back' not in (G.say or '') and 'have it back' in G.say, G.say
    for _ in range(3): A.Bo.peg(S, S.units[2])
    assert A.Bo.hung(S)[0] == 3 and not A.Bo.peg(S, S.units[2]), 'three buttons, and no more'
    l.c, l.r = 0, 3; you.c, you.r = 0, 2; you.acts = 2; n = F.intent(S, l).n; assert n == 5 + 9, n
    had = sum(S.bag.values()); buy = next(x for x in F.lines(S, you, l).values() if 'Buy' in x.l.text); F.speak(S, you, l, buy); assert l.gone == 'left' and A.Bo.hung(S)[0] == 0 and not S.units[2].lost.throw and sum(S.bag.values()) == had - 3
    # the Treasurer: nothing hurts him, and four charges shut the book
    S = go('fund'); t = by(S, 'treasurer')[0]; n = 0
    while not S.over and n < 12:
        n += 1; was = t.hp; F.hurt(S, t, 12, S.units[1]); assert t.hp == was and t.owed >= 10
        for u in S.units.values():
            if u.side == 1: u.hp, u.under = u.max, None
        it = F.intent(S, t); best = max((u for u in S.units.values() if u.side == 1 and not u.settled), key=lambda u: (u.hp, -u.id)); assert it.what == 'charges' and it.t == best.id and it.n == 10
        assert 'still owe' in A.W.means(S, t, it); show(); F.their_turn(S)
    assert S.over == 'won' and n == 4, (S.over, n)
    # the Stone Guests: whoever is looked at does not move, and the line on the board says who is looking
    S = go('guests'); moved_ = kept = 0
    for turn in range(40):
        if S.over: break
        seen = dict(A.Bo.seen(S)); at = {u.id: (u.c, u.r) for u in by(S, 'guest')}
        for u in S.units.values():
            if u.side == 1:
                u.hp, u.under, x = u.max, None, A.Bo.looking(S, u)
                if x: assert not crosses((u.c, u.r), (x.c, x.r), {(w.c, w.r) for w in by(S, 'wall')}), 'nobody sees through a house'
        assert set(seen) <= set(at) and h.words() is not None; seen = dict(A.Bo.seen(S))
        F.their_turn(S)
        for g in by(S, 'guest'):
            if g.id in seen: assert (g.c, g.r) == at[g.id], 'it was being looked at'; kept += 1
            else: moved_ += (g.c, g.r) != at[g.id]
        if turn % 9 == 0: show()
    assert moved_ and kept
    S = go('guests')
    for g, c, r in zip(by(S, 'guest'), (4, 5, 4, 1), (0, 1, 3, 3)): g.c, g.r = c, r
    for i, (c, r) in enumerate(((3, 0), (5, 2), (4, 4), (1, 4)), 1): S.units[i].c, S.units[i].r = c, r
    for i in range(3): assert len(dict(A.Bo.seen(S))) == 4, dict(A.Bo.seen(S)); assert not S.over; F.their_turn(S)
    assert S.over == 'won' and S.stills == 3
    # the fire: three at a time, whoever they are, kept when the reader is put away; and what the rest have done
    A.G.S = None; people = [p for p in C.BACK.values() if p != 'you']; pages = 0
    for size in ('medium', 'small'):
        A.U.set_size(size); H.friends = 2; A.fire(); assert list(C.FIVE.THREE.values()) == ['loosely', 'spill', 'tuck']
        for n in people * 2:
            A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); i = people.index(n); row = [q for q in A.U.hits.values() if q[3] == 480 and q[2] > 90][i]
            h.tap(200, int(row[2] + 40)); assert A.screen() == 'speak' and A.FIRE.at == n; h.shot(); pages += 1; there = n in C.FIVE.THREE.values(); press(h, -1)
            three = list(C.FIVE.THREE.values()); assert A.screen() == 'fire' and n in three and len(set(three)) == 3
            if not there: assert 'gets up' in h.words()
    h.G.on_leave(); h2 = PC(BUILD, native=ALL, store=h.store, start=h.now); assert list(h2.api.C.FIVE.THREE.values()) == three and h2.api.HALL().friends == 6
    A.U.set_size('medium'); C.FIVE.THREE[1], C.FIVE.THREE[2], C.FIVE.THREE[3] = 'tuck', 'purl', 'copy'; S = go('slip', friends=6)
    assert [u.kind for u in S.units.values() if u.side == 1] == ['you', 'tuck', 'purl', 'copy'] and dict(S.bag) == dict(bandage=2, pitch=2, oil=2, salt=2), dict(S.bag)
    A.open('home'); A.H.refresh(True); h.run(1500)
    # a board of eight by six, to try with a finger: twelve rings, one of them missed
    for size in ('medium', 'small'):
        A.U.set_size(size); A.open('home'); A.H.refresh(True); h.run(1500); press(h, -4); assert A.screen() == 'big'; h.run(1500); h.trouble(); h.shot(); press(h, -1); G_ = A.BIG; been = set(); h.tap(3, 480); assert G_.wrong == 1 and G_.left == 12
        while G_.left > 0: been.add((G_.c, G_.r)); h.shot(); h.tap(32 + 46 * G_.c + 17 * G_.r + 9, 246 - 13 * G_.c + 36 * G_.r - 8)
        assert G_.wrong == 1 and len(been) == 12, been; h.trouble(); h.shot(); q = [q for q in A.U.hits.values() if 600 < q[2] < 700][1]; h.tap(int(q[1] + 20), int(q[2] + 20)); assert A.ANS.bigsee == 'Nearly'; h.shot(); press(h, -2); assert A.screen() == 'home'
        A.open('results'); A.H.refresh(True); h.run(1500); h.shot()
    print('five new rules: distances round buildings, four fights won and lost by their own rule, %d pages at the fire' % pages)


def six():
    """the newest five: cut the line, stand in a ring, make them drop it, tie them on, sit down. By the rules, and every screen looked at"""
    h = PC(BUILD, native=ALL); A = h.api; F, Bo, G, H = A.F, A.Bo, A.G, A.HALL()
    def go(where):
        H.fight, H.friends, H.depth, H.level, H.trade, H.way = where, 1, 2, 3, 'lead', 'seawall'
        F.SWING[1], F.SWING[2] = 1, 1
        A.hall_go(); show(); return G.S
    def show(): G.say = None; G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); return h.words()
    def by(S, kind): return [u for u in S.units.values() if u.kind == kind and not u.gone]
    def tap(S, t): G.sel, G.tgt = 1, t.id; show(); return [q for q in F.lines(S, S.units[1], t).values()] if t.side == 2 else None
    S = go('awning'); l, you = by(S, 'lend')[0], S.units[1]; c = by(S, 'corner'); assert len(c) == 4
    Bo.peg(S, you); assert sum(bool(x.has) for x in c) == 1; full = next(x for x in c if x.has); tap(S, full); assert F.hand(S, full) == 'Take down'
    F.their_turn(S); Bo.unpeg(S, you, full); Bo.cut(S, you, c[0]); assert F.hand(S, c[0]) is None; show(); F.their_turn(S); assert F.hand(S, c[0]) in ('Cut', 'Take down'), 'he ties it up again'
    Bo.all_down(S)
    for x in c: Bo.cut(S, you, x)
    assert S.over == 'won' and S.fallen; show()
    S = go('sleepers'); s = by(S, 'sleeper'); it = F.intent(S, s[0]); assert it.what in ('leads', 'comes'); tap(S, s[0])
    for u, (cc, r) in zip([S.units[i] for i in (1, 2, 3, 4)], ((1, 2), (1, 3), (0, 2), (0, 3))): u.c, u.r = cc, r
    assert Bo.ring(S); n = 0
    while not S.over and n < 6: F.their_turn(S); n += 1; show()
    assert S.over == 'won' and n <= 3, (S.over, n)
    S = go('lost'); p = by(S, 'umbrella'); assert len(Bo.things(S)) == 3 and G.shape(S, p[0], False) == 'f48'; tap(S, p[0]); n = 0
    while not any(m.has for m in by(S, 'remover')) and n < 5: F.their_turn(S); n += 1; show()
    m = next(m for m in by(S, 'remover') if m.has); tap(S, m); F.hurt(S, m, 1, S.units[1]); F.kind(m).struck(S, m) if m.has else None; assert not m.has and len(Bo.things(S)) >= 2; show(); n = 0
    while not S.over and n < 30:
        n += 1
        for u in S.units.values():
            if u.side == 1: u.hp, u.under = u.max, None
        F.their_turn(S); show()
    assert S.over, 'they take what there is, and go'
    S = go('bath'); w = by(S, 'overflow')[0]; assert F.intent(S, w).what == 'floods'; f = [by(S, k)[0] for k in ('p_lend', 'p_treasurer', 'p_porter')]
    for u in f: tap(S, u); assert F.hand(S, u) == 'Tie on'
    F.their_turn(S); show()
    for u in f:
        if not u.gone: Bo.tie(S, S.units[1], u)
    assert S.over == 'won' and S.roped; show()
    S = go('bath'); n = 0
    while not S.over and n < 20:
        n += 1
        for u in S.units.values():
            if u.side == 1: u.hp, u.under = u.max, None
        F.their_turn(S); show()
    assert S.over == 'lost', 'and if nobody ties them on it has them'
    S = go('tin'); k = by(S, 'collector')[0]; n = 0; had = sum(S.bag.values()); tap(S, k)
    while not (k.stash and len(list(k.stash.values()))) and n < 12: F.their_turn(S); n += 1; show()
    assert sum(S.bag.values()) < had; F.kind(k).struck(S, k); assert sum(S.bag.values()) == had
    sit = lambda u: next(x for x in F.lines(S, u, k).values() if 'Sit' in x.l.text)
    for i in (1, 2, 3, 4): S.units[i].acts = 2; S.units[i].under = None; F.speak(S, S.units[i], k, sit(S.units[i]))
    assert S.over == 'won' and S.sat; show()
    print('the newest five: cut down, stood in a ring, dropped, tied on, and sat upon')


def stepped(n):
    """their turn one by one (0.6.3): the same things in the same order, each on the board as it was, and the setting is kept"""
    turns = steps = 0; dear = []
    h = PC(BUILD, native=ALL); A = h.api; G, F, H = A.G, A.F, A.HALL()
    def spots(S): return [(u.kind, u.c, u.r, round(u.hp), u.under, u.gone, u.side) for u in S.units.values()]
    for k in range(n):
        rnd = random.Random(700 + k); A.U.set_size('small' if k % 4 == 3 else 'medium'); A.hour('dn'[k % 2])
        H.fight, H.friends, H.depth, H.level = list(A.C.HALLS.values())[k % len(A.C.HALLS)], 1 + k % 5, 2 + k % 2, 3
        A.hall_go(); S = G.S; G.steps = True; A.H.refresh(True); h.run(1500)
        for _ in range(7):
            if S.over: break
            for u in S.units.values():                       # a walk or two of yours, so that no turn is like the last
                if u.side == 1 and not u.gone and not u.under and u.acts > 0:
                    q = list(F.reach(S, u).values())
                    if q: F.move(S, u, rnd.choice(q))
            if S.over: break
            before = spots(S); G.changed(); G.sure = True; G.end_turn(); A.H.refresh(True); h.run(1500); h.trouble(); turns += 1
            ev = list(G.events.values())
            if not ev: press(h, -1); continue
            assert G.step == 1 and all(e.now for e in ev); told = []
            for i, e in enumerate(ev):
                assert G.step == i + 1 and '%d of %d' % (i + 1, len(ev)) in h.words(); h.shot(); steps += 1; told.append(e.text)
                assert ' '.join(e.text.encode('latin-1').decode('utf-8').split()) in ' '.join(h.words().split()) or G.laid and len(G.laid.leaves) > 1, (e.text, h.words())
                now = spots(e.now)
                if e.f and e.now.units[e.f].gone is None: assert (e.now.units[e.f].c, e.now.units[e.f].r) == (e.to.c, e.to.r)
                if i == 1 and k % 3 == 0:                    # changed in the middle, and changed back: from the first of them again
                    press(h, -2); assert G.step is None and not G.steps and 'Their turn' in h.words() or '1 of' not in h.words(); h.shot(); press(h, -2); assert G.step == 1 and G.steps; press(h, -1); assert G.step == 2
                while G.laid and G.leaf < len(G.laid.leaves): press(h, -1); h.shot()
                if i + 1 < len(ev): dear.append(h.cost(lambda: press(h, -1)))
            assert [x for x in now if x[5] != 'off'] is not None
            press(h, -1); assert G.mode == ('over' if S.over else 'act') and G.step is None, G.mode
        A.G.S = None; A.open('home'); A.H.refresh(True); h.run(1500)
    # it can be changed on the first page as well, and is still so tomorrow
    assert 'One by one' in h.words(); h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api; assert A.G.steps
    A.H.refresh(True); h.run(1500); press(h, -3); assert not A.G.steps and A.screen() == 'home' and 'All at once' in h.words()
    print('one by one: %d turns in %d steps, dearest step %d' % (turns, steps, max(dear))); assert max(dear) <= 550000


def crosses(a, b, walls):
    for i in range(1, 400):
        t = i / 400; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        if any(abs(x - c) < .47 and abs(y - r) < .47 for c, r in walls): return True
    return False


def asks():
    """a hit that asks something (0.8.0): both answers, by day and after dark, and the question is still there when the reader has been put
    down; the tide in the corner, and the die that a Pilot has seen; a shield, a fire that goes on, and a Spark that strikes again"""
    n = 0
    for look in (None, 'n', 'd'):
        for trade, way, skill, d in (('harpoon', 'line', 'throw', 3), ('bone', 'surgeon', 'crack', 1)):
            for answer in (0, 1):
                h = PC(BUILD, native=ALL); A = h.api; F, G, H = A.F, A.G, A.HALL(); T = h.L.table
                H.trade, H.way, H.level, H.fight, H.friends, H.people = trade, way, 3, 'slip', 1, 'coast'
                A.hall_go(); S = G.S; S.look = look; me = S.units[1]; f = [u for u in S.units.values() if u.side == 2][0]
                for u in S.units.values():
                    if u.id > 1 and u.r == 2: u.r = 4 if u.c != 3 else 0
                S.ground = T(); me.c, me.r, f.c, f.r, f.hp = 1, 2, 1 + d, 2, f.max; G.sel, G.tgt = 1, f.id; G.changed(); A.H.refresh(True); h.run(1500)
                S.force = T(14); h.tap(90, 610); assert G.mode == 'choose' and S.choose.name == skill and me.acts == 1, (G.mode, G.say)
                assert '14 and' in h.words() and F.SKILL[skill].ask in h.words() and not G.lost, h.words()
                h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api; F, G = A.F, A.G; press(h, 2)      # put down, and picked up
                assert A.screen() == 'fight' and G.mode == 'choose' and '14 and' not in h.words() and F.SKILL[skill].ask in h.words(), (A.screen(), G.mode)
                S = G.S; f = S.units[f.id]; hp, c = f.hp, f.c; press(h, -2 + answer); h.shot()
                assert G.mode == 'act' and not S.choose and S.units[1].acts == 1, G.mode
                if trade == 'harpoon': assert (f.c == c - 1 and f.hp == hp) if answer == 0 else (f.c == c and 1 <= hp - f.hp <= 6), (answer, f.c, c, hp, f.hp)
                else: assert (f.weak == 3 and not f.limp) if answer == 0 else (f.limp and not f.weak)
                n += 1
    # the ranges move with every point, and what is thrown stays inside them and reaches both ends
    h = PC(BUILD, native=ALL); A = h.api; F, H, G = A.F, A.HALL(), A.G; T = h.L.table
    lim = lambda v: F.limits(T(brawn=v), T(5, 2, 'brawn'))
    assert [tuple(lim(v)) for v in range(2, 9)] == [(2, 6), (2, 7), (3, 7), (3, 8), (4, 8), (4, 9), (5, 9)], [tuple(lim(v)) for v in range(2, 9)]
    def fight(trade, way, where='slip'):
        H.trade, H.way, H.level, H.fight, H.friends, H.people = trade, way, 3, where, 1, 'coast'; A.hall_go(); S = G.S; S.ground = T(); return S, S.units[1], [u for u in S.units.values() if u.side == 2]
    for trade, way, skill in (('harpoon', 'line', 'throw'), ('rain', 'rod', 'spark'), ('lamp', 'arson', 'lamp'), ('lead', 'ram', 'lead'), ('wreck', 'cutpurse', 'knife')):
        S, me, foes = fight(trade, way); f = foes[0]; me.c, me.r, f.c, f.r = 1, 2, 2, 2; got = set(); again = 0
        for u in S.units.values():
            if u.id not in (1, f.id): u.c, u.r = 5, u.id % 5
        lo, hi = F.range(S, me, F.SKILL[skill], f)
        for k in range(300):
            me.acts, f.hp, f.max, f.gone, f.limp = 2, 900, 900, None, None; need = F.need(S, me, f, F.SKILL[skill].attr, F.SKILL[skill]); S.force = T(need); assert F.act(S, me, skill, f)
            if S.roll.leapt: again += 1
            else: got.add(S.roll.n)
        assert min(got) == lo and max(got) == (hi - 1 if skill == 'spark' else hi), (skill, lo, hi, sorted(got)); assert (again > 10) == (skill == 'spark')
        if skill == 'lamp':                          # it goes on for two rounds, and water puts it out
            assert f.alight == 2; F.wet(S, f.c, f.r, 1); assert not f.alight
    # a foe's number is the one over its head, and is another one next round
    S, me, foes = fight('lead', 'ram'); seen = set()
    for k in range(60):
        F.arm(S); f = foes[0]; it = F.intent(S, f)
        if it.n: seen.add(it.n)
    assert len(seen) >= 4, seen
    # a shield
    me.hp = me.max = 900; soaked = set()
    for k in range(200):
        me.hp = 900; S.force = T(15); F.take_log(S); n_ = F.blow(S, foes[0], me, 10, 'blunt'); n_ = n_[0] if isinstance(n_, tuple) else n_; soaked.add(10 - n_)
    lo, hi = F.limits(F.kind(me), F.ROLLS.soak); assert min(soaked) == lo and max(soaked) == hi, (soaked, lo, hi)
    # the next die, seen, said, and thrown
    S, me, foes = fight('pilot', 'press'); f = foes[0]; assert 1 <= S.next <= 20; S.next = 17; me.c, me.r, f.c, f.r = 1, 2, 2, 2
    G.sel, G.tgt = 1, f.id; G.changed(); A.H.refresh(True); h.run(1500); assert 'Next die 17' in h.words() and 'Will hit' in h.words(), h.words()
    h.tap(90, 610); assert S.roll.d == 17 and not S.next and 'Next die' not in h.words()
    S.next = 1; G.mode = 'act'; me.acts = 2; G.changed(); A.H.refresh(True); h.run(1500); assert 'Will miss' in h.words()
    # the tide: in on the first round, out on the next
    S, me, foes = fight('tide', 'neap'); f = foes[0]; me.c, me.r, f.c, f.r = 1, 2, 3, 2; G.changed(); A.H.refresh(True); h.run(1500); a = F.range(S, me, F.SKILL.douse, f); assert 'Tide in' in h.words()
    S.round = 2; G.changed(); A.H.refresh(True); h.run(1500); b = F.range(S, me, F.SKILL.douse, f); assert 'Tide out' in h.words() and a[0] == b[0] + 2 and a[1] == b[1] + 2
    print('a hit that asks: %d answers given, kept while the reader was down. Ranges, shield, fire, tide and the next die are as they say' % n)


def full():
    """the Lab made as big as the game will be (FULL=1): it opens pages from all over by itself, and says how long it took"""
    if not (Path(BUILD) / 'data/full.txt').exists(): print('the full size: not in this build'); return
    for kw in (dict(native=ALL), dict(native=ALL, refuse=['read']), dict(native=ALL, refuse=['read', 'seek']), dict(fail_images=True)):
        h = PC(BUILD, **kw); A = h.api
        A.open('home'); A.H.refresh(True); h.run(1500); assert 'One minute, by itself' in h.words(); h.shot()
        A.open('full'); A.H.refresh(True); h.run(1500); h.shot(); press(h, -1); h.run(300); seen = {h.words()}
        h.shot(); A.H.err = None
        for _ in range(4000):
            h.run(50); seen.add(h.words()); h.trouble()
            if A.ANS.full: break
        h.run(1500); h.shot(); s = A.ANS.full; assert s and '48 of 48 opened' in s and len(seen) >= 40 and s[:3] == '211', (s, len(seen))
        assert 'not known yet' in s and s in h.store['lab.txt'], 'the times are saved before the rest is tried'
        h.run(4000); h.shot(); s = A.ANS.full; assert 'not known' not in s and s in h.store['lab.txt'], s
        if 'fail_images' not in kw: assert 'Trouble' not in s and 'More code 1' in s and 'back in no' not in s, s
        A.open('results'); A.H.refresh(True); h.run(1500); h.shot(); assert h.most <= 6
    A.ANS.full = None; A.open('full'); A.H.refresh(True); h.run(1500); press(h, -1); h.run(900); assert h.G.on_input
    A.open('home'); A.H.refresh(True); h.run(3000); assert A.screen() == 'home' and not A.ANS.full, 'left in the middle, it stops'
    w, pages, pics = open(Path(BUILD) / 'data/fullby.txt').readline().split()
    print('the full size: %s words, %s pages, %s pictures, %d data files, %d KB of code; %s' % (w, pages, pics, len(list((Path(BUILD) / 'data').iterdir())), sum(f.stat().st_size for f in Path(BUILD).glob('*.lua')) // 1024, s[:90]))


def said():
    """everything that can be said, in the bone look and on the plain page"""
    for fight in ('sheet', 'lend', 'low'):
        h = PC(BUILD, native=ALL); A = h.api; H = A.HALL()
        if fight == 'low': A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1)
        else: H.fight, H.friends, H.depth, H.level, H.trade, H.way = fight, 1, 2, 3, 'lead', 'seawall'; A.hall_go(); A.H.refresh(True); h.run(1500)
        assert A.screen() == 'fight'; all_is_said(h)


def room():
    """the ceiling, met in a fight on purpose: at the size of the finished game, with all its code, nothing may be lost with little more
    than half of what the reader has. And the page that measures the ceiling and the card"""
    for cap in (0, 4500, 4000, 3500):          # here everything takes about a fifth more than on the reader, which stops at 5194
        h = PC(BUILD, native=ALL, room=cap); A = h.api; rnd = random.Random(cap); H = A.HALL()
        if (Path(BUILD) / 'ballast.lua').exists(): h.L.execute("BALLAST = pyrequire('ballast')")
        for f in ('guests', 'stair', 'lend'):
            H.fight, H.friends, H.depth, H.level, H.trade, H.way = f, 2, 2, 6, 'pilot', 'chart'
            A.hour(rnd.choice('dn')); A.hall_go(); A.H.refresh(True); h.run(1500)
            for _ in range(3): play(h, rnd, 10); h.trouble(); assert not A.P.why, (cap, A.P.why)
            A.G.S = None; A.open('home'); A.H.refresh(True); h.run(1500)
        assert h.peak < 4800, h.peak
        print('room for %s KB: %d at most, cleared %d times, tried again %s' % (cap or 'any', h.peak, h.collects, A.P.again or 0))
    h = PC(BUILD, native=ALL, room=6000); A = h.api
    A.open('results'); A.H.refresh(True); h.run(1500); press(h, 2); assert A.screen() == 'room'; h.shot(); press(h, -1); h.run(1500); h.trouble(); h.shot()
    near = int(re.search(r'near (\d+) KB', A.ANS.room)[1]); assert 5500 < near <= 6000, A.ANS.room
    if A.ANS.card: assert 'as now 0 ms for 23 KB' in A.ANS.card and '8 KB lines 0 ms for 23 KB' in A.ANS.card, A.ANS.card
    A.open('results'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); assert 'the ceiling near' in h.words()
    store = dict(h.store); store['lab.txt'] = store['lab.txt'].replace('a_ver=', 'a_ver=0').replace('a_room=', 'a_peak=9\na_room=')
    h = PC(BUILD, native=ALL, store=store); assert not h.api.ANS.peak and not h.api.ANS.room, 'numbers of another version are dropped'


def ahead():
    """what a fight needs is fetched while the page before it is read, so that its first page opens nothing, and a story's next picture"""
    h = PC(BUILD, native=ALL); A = h.api; H = A.HALL(); worst, late = 0, []
    A.open('results'); A.H.refresh(True); h.run(1500)
    for id in ('low', 'light'):
        A.P.let_go(); A.intro(id); A.H.refresh(True); h.run(3000); h.wholes.clear(); press(h, -1); h.run(1500); assert A.screen() == 'fight'
        worst = max(worst, sum(n[0] == 'p' for n in h.wholes)); late.append((id, list(h.wholes))); A.G.S = None
    for id in A.C.HALLS.values():
        H.fight, H.friends, H.depth, H.level, H.trade, H.way = id, 2, 2, 6, 'pilot', 'low'
        A.P.let_go(); A.open('hall2'); A.H.refresh(True); h.run(3000); h.wholes.clear(); A.hall_go(); A.H.refresh(True); h.run(1500)
        worst = max(worst, sum(n[0] == 'p' for n in h.wholes)); late.append((id, list(h.wholes))); A.G.S = None
    assert worst == 0, late
    assert h.readers == 0
    print('fetched ahead: the first page of a fight opens %d files at most' % worst)


def late():
    """a fault in something put off for later is written on the page: it does not close the app (0.6.1 was closed by one)"""
    h = PC(BUILD, native=ALL); A = h.api
    h.L.globals().LATE = A.H
    h.L.execute("LATE.after(100, function() local a; return 'x' .. a end)")
    h.run(400); h.shot(); assert 'concatenate' in str(A.H.err) and 'ERR' in h.words(), h.words()
    A.H.err = None; A.open('home'); A.H.refresh(True); h.run(1500); h.trouble(); print('a late fault: written on the page')


def wild(n, seed, **kw):
    rnd = random.Random(seed)
    h = PC(BUILD, **kw)
    been = set()
    for i in range(n):
        k, x, y = rnd.random(), rnd.randint(0, 479), rnd.randint(0, 799)
        if rnd.random() < .8:
            l = list(h.api.U.hits.values())
            if l: r = rnd.choice(l); x, y = min(479, max(0, int(r[1] + rnd.random() * r[3]))), min(799, int(r[2] + rnd.random() * r[4]))
        if k < .1: h.hold(x, y, rnd.choice((50, 600, 1500)), rnd.random() < .7)
        elif k < .93: h.tap(x, y, rnd.choice((50, 300, 600, 1500)))
        elif k < .97: h.key('back')
        else: h.swipe(rnd.choice((1, -1)))
        h.trouble(); been.add(h.api.screen())
        if i % 25 == 0: h.shot()
    print('wild finger: %d moves, screens %s, %d commands at most, %d pictures at most' % (n, ' '.join(sorted(been)), h.most_ops, h.most))


def slow(n):
    for busy in (200, 450, 900):
        for lose in (False, True):
            rnd = random.Random(busy); h = PC(BUILD, busy=busy, lose=lose, native=ALL); blind = stale = acted = 0
            h.api.intro('low'); h.api.H.refresh(True); h.run(4000); press(h, -1); h.run(4000)
            for i in range(n):
                r = rnd.choice(list(h.api.U.hits.values()))
                x, y = max(0, min(479, int(r[1] + r[3] / 2))), int(r[2] + r[4] / 2)
                h.ev('down', x, y); h.run(60)
                seen, was, ig = h.seen, h.where(), h.api.H.ignored
                h.ev('up', x, y, 'tap')
                if h.api.H.ignored == ig: acted += 1; blind += seen != was
                h.run(rnd.choice((80, 250, 600, 1200)))
                if i % 10 == 9: h.run(5000); stale += h.seen != h.where()
            print('panel busy %d ms, loses requests %s: acted on %d, too early %d, unseen %d, stale %d' % (busy, lose, acted, h.api.H.ignored, blind, stale))
            assert not blind + stale


def bases():
    """white under your side, black under theirs: the ink just beside everybody's feet"""
    h = PC(BUILD, native=ALL); A = h.api; seen = {1: [], 2: []}
    A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1); G, S = A.G, A.G.S
    free = [(0, 0), (1, 1), (2, 2), (3, 3), (4, 4), (0, 4), (4, 0), (2, 0), (0, 2), (5, 2), (2, 4), (5, 0)]
    for i, u in enumerate(S.units.values()): u.c, u.r = free[i]
    S.ground = h.L.table(); S.gver = S.gver + 1; G.changed(); G.mode = 'last'; A.H.refresh(True); h.run(1500); im = h.shot().convert('L')
    for u in S.units.values():
        if u.side != 0 and A.F.up(u):
            x, y = G.centre(u.c, u.r); seen[u.side].append(im.getpixel((int(x - 19), int(y + 46 + 2))) < 128)
    assert not any(seen[1]) and all(seen[2]), seen
    print('bases: %d white, %d black' % (len(seen[1]), len(seen[2])))


def touching():
    """on every board: a tap on a ring walks to that square, a tap on a body finds that body or somebody in front of it,
    a square is where it says it is, and the two sides look at each other"""
    rings = found = 0
    for f in ('low', 'light'):
        for k in range(40):
            rnd = random.Random(k); h = PC(BUILD, native=ALL, start=100000 + k); A = h.api; G, F = A.G, A.F
            A.intro(f); A.H.refresh(True); h.run(1500); press(h, -1)
            S = G.S
            free = [(c, r) for c in range(6) for r in range(5)]; rnd.shuffle(free)
            for u in S.units.values(): u.c, u.r = free.pop()
            S.gver = S.gver + 1; G.changed(); A.H.refresh(True); h.run(1500); h.trouble()
            for c in range(6):
                for r in range(5):
                    x, y = G.centre(c, r)
                    for dx, dy in ((0, 0), (30, 0), (-30, 0), (0, 20), (0, -20)): assert G.square_at(x + dx, y + dy) == (c, r)
            up = [u for u in S.units.values() if u.side != 0 and F.up(u)]
            for u in up:
                foes = [(F.dist(u, o), o) for o in up if o.side != u.side]; d = min(q[0] for q in foes)
                ways = {(G.centre(o.c, o.r)[0] > G.centre(u.c, u.r)[0]) - (G.centre(o.c, o.r)[0] < G.centre(u.c, u.r)[0]) for q, o in foes if q == d}
                look = 1 if G.looks_right(S, u) else -1
                assert look in ways or 0 in ways, (f, k, u.kind)
            me = S.units[G.sel]
            hits = [r for r in A.U.hits.values() if r[2] < 454]
            assert all(r[1] + r[3] > 0 and r[1] < 480 for r in hits)
            ring = [r for r in hits if r[3] == 40]
            if ring:
                r = rnd.choice(ring); x, y = int(r[1] + 20), int(r[2] + 18)
                was = (me.c, me.r); h.tap(x, y); h.trouble(); rings += 1
                assert (me.c, me.r) != was, (f, k, 'the ring did not walk')
                a, b = G.centre(me.c, me.r); assert abs(a - x) < 8 and abs(b + 46 - y) < 6
            foe = rnd.choice([u for u in S.units.values() if u.side == 2 and F.up(u)])
            a, b = G.centre(foe.c, foe.r)
            if S.units[G.sel].acts > 0 or True:
                h.tap(int(a), int(b + 46 - 30)); h.trouble(); found += G.tgt == foe.id
    print('touching: %d rings walked to, %d of 80 foes found with a tap on the chest' % (rings, found))
    assert found > 55


def poses():
    """no two in a picture stand alike: neither in the pictures of the pages, nor in a fight"""
    sys.path.insert(0, str(ROOT / 'sealed/workshop/art')); import poses as art
    bad, n = art.count(); assert not bad, 'the same pose twice: %s' % bad
    h = PC(BUILD, native=ALL); m = 0
    for f in ('low', 'light'):
        h.api.intro(f); h.api.H.refresh(True); h.run(1500); press(h, -1); m += alike(h, h.api.G.S)
    near = art.nearest(); assert near[0] > .12, near
    mine = art.player(); assert mine[0] > .15, mine
    with_ = art.mates(); assert with_[0] > .15, with_
    print('poses: %d figures in the pictures and %d in two fights, each with its own; the two nearest on the board are %s and %s, %.2f apart, and of the player %s and %s, %.2f. A friend with a new trade: %s and %s, %.2f' % (n, m, near[1], near[2], near[0], mine[1], mine[2], mine[0], with_[1], with_[2], with_[0]))


if __name__ == '__main__':
    q = sys.argv[1:] == ['quick']
    t = time.time()
    words(); terms(); yard(); moved(4 if q else 10); look(); touching(); bases(); poses(); five(); six(); stepped(10 if q else 30); hall(10 if q else 40); asks(); fights(6 if q else 30); full(); said(); room(); ahead(); late(); print('dice shown: %(yours)d of yours, %(theirs)d of theirs' % DICE, '; read about something %d times' % READ[0])
    for s in range(1 if q else 4): wild(300 if q else 1000, s, native=ALL if s else ())
    wild(200, 9, fail_images=True); wild(200, 10, refuse=['read', 'seek'])
    slow(100 if q else 200)
    print('all passed in %d s' % (time.time() - t))
