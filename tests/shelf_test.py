"""A Name Given from the first morning on, on the pretend reader: every page and screen in both sizes, every word that can
be asked about, whole tellings by bots that tap, fights put down, a wild finger and a slow panel. Prints codes and numbers only.

    python3 tests/shelf_test.py [quick]
"""
import collections, itertools, random, re, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pc import *
ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools'))
import scenes
BUILD = str(ROOT / 'apps/given/build')
ALL = ('hex', 'base64', 'zlib')
SC = scenes.load()
PAGES = {p['code']: p for s in SC.values() for p in s['pages'].values()}
CODES = [c for c in PAGES if c[:2] not in ('0A', '0B', '1A')]
KIND = {c: p['kind'] for c, p in PAGES.items()}
WORDS = {c: sum(len(t.split()) for k, t in p['lines'] if k in 'pil?') + sum(len(t.split('\t')[0].split()) for k, t in p['lines'] if k == 'c') for c, p in PAGES.items()}
KNOW = collections.defaultdict(list)
for q in [ROOT / 'sealed/data/test.txt'] + ([scenes.NEXT / 'data/test.txt'] if scenes.NEXT and (scenes.NEXT / 'data/test.txt').exists() else []):      # NEXT=1: with the stage that is being written
    for l in q.read_text().split('\n'):
        if l and l[0] != '#': KNOW[l.split()[0]] += l.split()[1:]
PLACE = dict(x.split('=') for x in KNOW['place'])
JOIN, SAID = KNOW['join'], KNOW['said'][0]
PEOPLE, TRADES, KNACKS = ('coast', 'selk', 'oak', 'drowned', 'benthe', 'hermit'), ('lead', 'harpoon', 'fist', 'bone', 'wreck', 'pilot', 'lamp', 'bell', 'tide', 'rain'), ('haul', 'menace', 'sneak', 'tinker', 'notice', 'lore', 'endure', 'handle', 'persuade', 'deceive')


def told(name):                                  # one of the lists of the game, with what the next stage adds to it
    return '\n'.join(q.read_text() for q in (ROOT / 'sealed/data' / name, *([scenes.NEXT / 'data' / name] if scenes.NEXT else [])) if q.exists())
ENDS = {m[1]: re.findall(r"'([0-9A-Z]{2}\d\d)'", m[2]) for m in re.finditer(r'C\.fights\.(\w+) = \{(.*?\n.*?\n)', told('1.lua') + (told('4.lua') + told('act.lua')))}
ROAD = {m[1]: re.findall(r"'([0-9A-Z]{2}\d\d)'", m[2]) for m in re.finditer(r"(?m)^fight\('(\w+)', \{(.*)", told('5.lua'))}      # the short ones, on the road
ENDS.update(ROAD)


HOMING = False                                   # tests/aloud.py: a telling that goes home once, in Act One


def born(h, depth=2, people='coast', trade='bell', knacks=('persuade', 'notice'), button=True, asks=False):
    """a telling that stands on the first morning, without reading the pages before it"""
    A = h.api
    A.begin(); B = A.B
    B.S.name, B.S.mark = 'Wyn', 'heron'
    for k in ('p_' + people, 't_' + trade) + tuple('k_' + k for k in knacks): B.S.flags[k] = 1
    B.S.flags.deep = depth
    if button: B.S.flags.button = 1
    B.go('1B01'); A.T.S.pend = None if not asks else A.T.S.pend
    A.H.refresh(True); h.run(1500); h.trouble()


def quiet(h):
    """nobody on the road but those of the story: for tests that are about something else"""
    h.api.T.S.met = h.L.table_from({c: True for c in CODES if c[:2] in ('RF', 'RH')})


def show(h, code, leaf=1):
    A = h.api
    A.T.S.at = PLACE.get(code[:2], A.T.S.at)
    A.B.S.at, A.B.S.leaf = code, leaf
    A.T.S.pend = None                          # nobody is asked anything while the pages are looked at
    A.B.forget(); A.L.read(); A.set_screen('read'); A.H.refresh(True); h.run(1500); h.trouble()
    assert not A.P.why, (code, 'a picture that is not in the package', A.P.why)


def brink(h):
    """the page before a fight, open at its last leaf"""
    c = KNOW['fight'][0]; show(h, c); show(h, c, len(list(h.api.B.laid.leaves.values())))


def flags_of():
    """for each flag a page asks about, both ways round; three at a time in turn"""
    asked = set()
    for p in PAGES.values():
        for k, t in p['lines']:
            if k == '?': asked |= set(re.findall(r'!?([a-z_]\w*)', t.split('\t')[0]))
        for c in p['choices']: asked |= set(re.findall(r'!?([a-z_]\w*)', c['if']))
    return sorted(a for a in asked if not re.match(r'(water|hour|day|depth|late|poorly|wounded|dry|empty)$|(bag|own|heard|at|been|with|apart|can|cross|trusts)_', a))


LOOKS = (('medium', False), ('small', False), ('medium', True))      # size of letter, and whether it is the plain page
def every_page():
    dear, fl, capped, wrong = [], flags_of(), set(), []
    for size, plain in LOOKS:
        h = PC(BUILD, native=ALL); h.api.B.set.plain = plain
        h.api.U.set_size(size); h.api.B.set.size = size
        more, hubs, crowd, thin, lost, gave = set(), set(), set(), set(), set(), set()
        for n in range(8):
            rnd = random.Random(n)
            born(h, 1 + n % 3, PEOPLE[n % 6], TRADES[n % 10])
            T, B = h.api.T, h.api.B
            if n % 2: T.join(JOIN[0])
            if n > 2: T.join(JOIN[0]); T.join(JOIN[1])
            for k in fl: B.S.flags[k] = rnd.randint(0, 1) if n not in (0, 7) else int(n == 7)
            for x in KNOW['implies'] * 3:        # one of them cannot be so without the other, nor that without a third
                x, y = x.split('=')
                if B.S.flags[x] == 1: B.S.flags[y] = 1
            for x in KNOW['only']:               # and only one of these can be so
                got = [k for k in x.split(',') if B.S.flags[k] == 1]
                for k in got[:-1]: B.S.flags[k] = 0
            for k in PEOPLE: B.S.flags['p_' + k] = int(k == PEOPLE[n % 6])
            for k in TRADES: B.S.flags['t_' + k] = int(k == TRADES[n % 10])
            if n % 3 == 1:
                for g in KNOW['give'][-2:]: T.give(g)
                T.S.water = 30
            T.S.hour, T.S.day, T.S.said = (8, 19, 12, 18, 10, 20, 18, 21)[n], 1 + n % 4, SAID
            for c in CODES:
                if B.S.flags.again == 1: B.S.trail = h.L.table(c)       # the shorter words of a page that was open a moment ago
                cost = h.cost(lambda: show(h, c))
                i = 1
                L_ = lambda: len(list(B.laid.leaves.values()))
                if KIND[c] == 'camp':                # all of it is drawn in one piece: the words must end above the first name
                    t = ' '.join(i[2] for i in B.page()['items'].values())
                    if not (len(list(B.page().choices.values())) <= 6 and (plain and 354 + len(list(h.api.U.wrap(t, 440).values())) * h.api.U.pitch() + 6 <= 522 or not plain and 372 + len(list(h.api.U.wrap(t, 424).values())) * h.api.U.pitch() + 3 <= 660 - 42 * len(list(B.page().choices.values())) + 2)): hubs.add(c)
                leaf = [q for k_, q in sorted((k, v) for k, v in B.laid.leaves[1].items() if isinstance(k, int))] if B.laid else []
                caps = [q for q in leaf if q[1] == 'cap']
                if caps:                             # the cut letter and the words beside it are how the page begins. HO01 had a Y for a T
                    want = next(q[2] for q in B.page()['items'].values() if q[1] == 'p')
                    line = next(q[4] for q in leaf if q[1] == 'line')
                    assert want.startswith(caps[0][4] + line.strip()), (c, caps[0][4], line[:20], want[:20])
                    capped.add(c)
                while B.laid and KIND[c] == '' and i < L_():
                    i += 1; show(h, c, i); h.shot(); more.add(c)
                    if size == 'medium' and not plain and i == L_():        # a leaf with next to nothing on it
                        last = B.laid.leaves[i]
                        if last.rows and not any(isinstance(k_, int) for k_ in last): thin.add(c)          # answers under an empty piece of bone
                        if not last.rows and sum(1 if q[1] == 'line' else 3 for k_, q in last.items() if isinstance(k_, int)) < 4: thin.add(c)
                if KIND[c] == '' and L_() > 2: crowd.add(c)
                if KIND[c] == 'hub' and L_() > 1: hubs.add(c)
                try: h.shot()
                except AssertionError as e: raise AssertionError('%s: %s' % (c, e))
                dear.append((cost, c, size))
                if KIND[c] == '' and B.laid.none:              # the picture gives way when the answers would stand apart from every word about them, and only then (he allowed it, 29 December 2026)
                    assert L_() == 1 and B.laid.leaves[1].rows, c; gave.add(c)
                elif KIND[c] == '' and (B.laid.lost or any((q.bare or bool(PAGES[c]['face']) != bool(q.face)) and not q.many for q in B.laid.leaves.values())): lost.add(c)      # he asked on 28 December 2026: the picture is there on every leaf
        print('pages %d, %s%s: run to a second leaf %d: %s. To a third: %s. Places that do not fit: %s' % (len(CODES), size, ', plain' if plain else '', len(more), ' '.join(sorted(more)) if size == 'medium' else '', ' '.join(sorted(crowd)) or 'none', ' '.join(sorted(hubs)) or 'none') + ('. Without a picture, to keep the answers with the words: ' + ' '.join(sorted(gave)) if gave else ''))
        wrong += [(c, 'does not fit') for c in sorted(hubs)] + [(c, 'a third leaf') for c in sorted(crowd)] + [(c, 'a leaf without its picture') for c in sorted(lost)] + [(c, 'a leaf with next to nothing on it') for c in sorted(thin)]
    assert not wrong, wrong
    dear.sort(reverse=True)
    print('cut letters: %d pages, each beside its own words' % len(capped)); assert capped == {c for c in CODES if PAGES[c]['cap']}, {c for c in CODES if PAGES[c]['cap']} - capped
    print('dearest pages:', ', '.join('%s %s %d' % (c, s, n) for n, c, s in dear[:4]))
    assert dear[0][0] <= 150000, dear[:6]


def places():
    """a place has one leaf, whatever has happened: every way that its paragraphs and its answers can come together"""
    n, over = 0, {}
    look = lambda one, v: (lambda no, k, o, x: ((v[k] > int(x) if o == '>' else v[k] < int(x) if o == '<' else v[k] != 0) != (no == '!')))(*re.match(r'(!?)([a-z_]\w*)([<>]?)(\d*)$', one).groups())
    sure = {tuple(x.split('=')) for x in KNOW['implies']}
    for _ in range(4): sure |= {(a, d) for a, b in sure for c, d in sure if b == c}      # and what follows from that
    for c in CODES:
        if KIND[c] not in ('hub', 'camp'): continue
        said = [t.split('\t', 1) for k, t in PAGES[c]['lines'] if k == '?']
        asks = [(q['text'], q['if'], re.match(r'\[(\w+)\|', q['text'])) for q in PAGES[c]['choices']]
        conds = [q[0] for q in said] + [q[1] for q in asks]
        most = {}
        for k, o, x in re.findall(r'([a-z_]\w*)([<>]?)(\d*)', '&'.join(conds)):
            most.setdefault(k, {0, 1}).update({int(x), int(x) + 1} if o == '>' else {int(x) - 1, int(x)} if o == '<' else ())
        if 'day' in most: most['day'].discard(0)
        keys = sorted(most)
        whole = 1
        for k in keys: whole *= len(most[k])
        rnd = random.Random(1)
        ways = itertools.product(*(sorted(most[k]) for k in keys)) if whole <= 70000 else (tuple(rnd.choice(sorted(most[k])) for k in keys) for _ in range(70000))
        sets = {}
        for w in ways:
            v = dict(zip(keys, w))
            if any(v.get(a) and not v.get(b, 1) for a, b in sure) or any(sum(bool(v.get(k)) for k in x.split(',')) > 1 for x in KNOW['only']): continue
            if sum(bool(v[k]) for k in keys if k.startswith('at_')) > 1: continue      # a camp is in one place
            see = lambda cond: all(look(one, v) for one in cond.split('&') if one)
            sets.setdefault((tuple(i for i, q in enumerate(said) if see(q[0])), tuple(i for i, q in enumerate(asks) if see(q[1]))), v)
        top = [s for s in sets if not any(s != z and set(s[0]) <= set(z[0]) and set(s[1]) <= set(z[1]) for z in sets)]
        for size, plain in LOOKS:
            h = PC(BUILD, native=ALL); born(h, 2, 'coast', 'lamp'); A = h.api; B = A.B; B.set.plain = plain; A.U.set_size(size); B.set.size = size
            B.hook.can = h.L.eval('function(k, l) return l ~= "" and l or k, "you" end')
            for s in top:
                have = h.L.table_from(sets[s]); B.value = h.L.eval('function(t, old) return function(k) if t[k] then return t[k] end return old(k) end end')(have, B.value)
                n += 1
                try: show(h, c); bad = KIND[c] == 'hub' and len(list(B.laid.leaves.values())) > 1
                except AssertionError as e: bad = str(e)          # at a camp the words must end above the first name
                if bad: over.setdefault(c, []).append((size, plain, [said[i][0] for i in s[0]], [asks[i][0] for i in s[1]], sum(len(said[i][1].split()) for i in s[0]), bad))
                else: h.shot()
    # a box that comes as the place is opened may be too much for one leaf: then there is a way to the second, and the way out is there
    h = PC(BUILD, native=ALL); born(h, 2, 'coast', 'lamp'); c = KNOW['hub'][0]; show(h, c); B = h.api.B
    B.box('Thirst', 'Nobody has drunk anything since this morning, and the road was long. ' * 3); h.api.H.refresh(True); h.run(1500); h.shot()
    assert len(list(B.laid.leaves.values())) == 2 and B.S.leaf == 1; press(h, -1); h.shot(); assert B.S.at == c and B.S.leaf == 2 and B.laid.leaves[2].rows, 'no way on from a place with two leaves'
    h.tap(357, 767); h.run(1500); assert h.api.L.screen == 'chart', h.api.L.screen
    print('places: %d ways that a place can look, each on one leaf' % n if not over else over)
    assert not over, sorted(over)


def parish():
    """the pages where you say what you are: every people with every trade, points moved about, both sizes"""
    n = 0
    for size in ('medium', 'small'):
        h = PC(BUILD, native=ALL); A = h.api; A.U.set_size(size); A.B.set.size = size
        for p, t in itertools.product(range(6), range(10)):
            A.begin(); B = A.B
            def at(c): B.S.at = c; B.forget(); A.to('read'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
            at('1A02'); press(h, 2 + p); h.shot(); press(h, -1); assert B.S.at == '1A03'; h.shot()
            assert A.Q.people() == PEOPLE[p], (A.Q.people(), p)
            at('1A04'); press(h, 2 + t); h.shot(); press(h, -1); assert B.S.at == '1A05'; h.shot()
            assert A.Q.trade() == TRADES[t]
            at('1A06'); left = A.Q.left(); assert left == (1 if p == 0 else 0), left
            press(h, -1); assert B.S.at == ('1A06' if left else '1A07')
            at('1A06')
            for i in (2, 5, 8, 2, 2, 11): press(h, i); h.shot()      # take some away, put some back
            for i in (3, 3, 3, 3, 3, 3, 3, 6, 9, 12, 15, 15): press(h, i); h.shot()
            assert A.Q.left() == 0; press(h, -2); assert A.Q.left() == left; a = h.shot().tobytes(); press(h, 4); assert h.shot().tobytes() != a; press(h, 4); assert h.shot().tobytes() == a; press(h, 3); press(h, -1); assert B.S.at == '1A07'      # a name is read about, and put away; then a point is moved
            press(h, -1); assert B.S.at == '1A07'
            for i in (2 + p, 8 + t % 4): press(h, i); h.shot()
            press(h, -1); assert B.S.at == '1A08', B.S.at
            at('1A09'); press(h, 2 + n % 3); h.shot(); press(h, -1); assert B.S.at == '1B01' and A.T.S.depth == 1 + n % 3; h.shot()
            k = A.F.KIND.you
            assert 9 <= k.life <= 40 and 11 <= k.guard <= 20 and sum(k[a] for a in ('brawn', 'grace', 'wits', 'nerve', 'voice')) == (16 if p == 0 else 15), (k.life, k.guard)
            assert sum(v for v in A.T.D.knacks.values()) == 6
            n += 1
    print('peoples and trades: %d ways through the book' % n)


def who_does_what():
    """behind the heading of a fight: four people, whatever you are, and the words end above the buttons"""
    h = PC(BUILD, native=ALL); A = h.api
    for p, t in itertools.product(PEOPLE, TRADES):
        born(h, 2, p, t); A.T.join(JOIN[0]); A.T.join(JOIN[1])
        for size in ('medium', 'small'):
            A.U.set_size(size); A.set_screen('who'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
            low = max(float(o[2]) for o in h.panel if o[0] == 'text')
            assert low <= 700, (p, t, low)
    print('who does what: 60 parties fit')


def falls(h, see, q, i):
    """a 20 and a 1: a line of its own for every page they lead to, a penny or 2 Life, and there is room for it"""
    A = h.api; T, S, Fa, k = A.T, A.T.S, A.Fa, q.check
    pennies, hp = S.pennies, S.hp.you
    for d, to in ((20, q.go), (1, k.fail)):
        for have in (3, 1):
            S.pennies, S.hp.you = have, 5
            said = Fa.falls(T, d, to, k.attr)
            assert said and S.pennies == (min(3, have + 1) if d == 20 else have) and S.hp.you == (5 if d == 20 else 3), (to, d, have, S.pennies, S.hp.you, said)
            assert fated.setdefault(A.B.S.at[:2] + to, said[:44]) == said[:44]
            see('roll', c=q, n=i, got=d, fell=said)
            deep, S.depth, S.free = S.depth, 1, ''; see('roll', c=q, n=i, got=d, fell=said); S.depth = deep      # where one throw a scene is free, and the page says so (RB50, 0.6.0)
    assert Fa.line(q.go, k.attr, True) != Fa.line('none', k.attr, True) and Fa.line(k.fail, k.attr, False) != Fa.line('none', k.attr, False), (A.B.S.at, q.go, 'has no line of its own')
    S.hp.you = 1; Fa.falls(T, 1, k.fail, k.attr); assert S.hp.you == 1, 'a die killed somebody'
    S.pennies, S.hp.you = pennies, hp


fated = {}


def every_screen():
    dear = []
    for size, plain in LOOKS:
        for full in (False, True):
            h = PC(BUILD, native=ALL); h.api.B.set.plain = plain
            A = h.api; A.U.set_size(size); A.B.set.size = size
            born(h, 2, 'hermit' if full else 'coast', 'lamp'); T, L = A.T, A.L
            tab = h.L.table
            T.S.seen.town = True
            if full:
                for n in JOIN + KNOW['walk']: T.join(n)
                for k in KNOW['full']: A.B.S.flags[k] = 1
                for g in KNOW['give']: T.give(g)
                for l in told('journal.txt').split('\n'):
                    if l and l[0] != '#': T.note(l.split('\t')[0])
                T.S.hour, T.S.water, T.S.pennies, T.S.day = 18, 3, 3, 3
                for n in T.D.party.values(): T.S.wound[n] = True; T.S.hp[n] = 3
                for n in KNOW['heard']: T.S.heard[n] = True
                for k in T.D.lessons: T.learn(k)
            show(h, KNOW['hub'][0])
            def see(name, **x):
                def go(): L.to(name, tab(**x)); A.set_screen('read'); A.H.refresh(True); h.run(1500); h.trouble()
                dear.append((h.cost(go), name, size)); h.shot()
            for at in T.D.order.values():
                T.S.at = at
                for on in (None,) + tuple(T.D.order.values()): see('chart', on=on)
            for n in list(T.D.party.values()):
                see('who', n=n); see('stats', n=n)
                for s in ('arm', 'worn', 'cord'): see('swap', n=n, slot=s)
            for g in T.D.goods:
                see('thing', id=g); see('thing', id=g, buy=True); see('thing', id=g, sell=True)
                if T.D.goods[g].slot: see('hand', id=g)
            for l in T.D.lessons: see('lesson', id=l)
            see('lesson', said='nothing of the kind')
            for s in T.D.shops: see('shop', id=s); see('shop', id=s, selling=True)
            for d in (1, 2, 3): T.S.depth = d; see('depth'); see('names')
            for s in ('party', 'mend', 'journal', 'lessons', 'menu', 'recap'): see(s)
            for i in range(2, 8): see('journal', leaf=i)
            for c in CODES:
                if KIND[c] != 'stop': T.S.at = PLACE.get(c[:2], 'town'); A.B.S.at = c; A.B.forget(); see('recap')
            for c in CODES:
                A.B.S.at = c; A.B.forget()
                for i, q in enumerate(list(A.B.page().choices.values()), 1):
                    if q.check: see('roll', c=q, n=i); see('roll', c=q, n=i, got=2); see('roll', c=q, n=i, got=20); falls(h, see, q, i)
            A.to('report'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
    dear.sort(reverse=True)
    seen = {}
    for n, c, s in dear: seen.setdefault(c, n)
    print('screens, dearest of each:', ', '.join('%s %d' % x for x in seen.items()))
    assert dear[0][0] <= 150000, dear[:6]


def figures():
    """the player on the board: six peoples by ten trades, both ways, and what is fixed to the mask on each of them"""
    seen, tall = set(), 0
    for p in PEOPLE:
        for t in TRADES:
            h = PC(BUILD, native=ALL); A = h.api; born(h, 2, p, t); A.T.join(JOIN[0]); A.T.join(JOIN[1]); brink(h); press(h, -1); G, S = A.G, A.G.S
            me = [u for u in S.units.values() if u.kind == 'you'][0]; assert A.F.KIND.you.look == '%d%d' % (PEOPLE.index(p), TRADES.index(t)), (p, t, A.F.KIND.you.look)
            for right in (False, True): assert A.P.entry(G.shape(S, me, right)), (p, t)
            foe = [u for u in S.units.values() if u.side == 2]
            for c in (0, 5):                          # at either edge, looking in: nothing of it may stop the drawing
                me.c, me.r = c, 0
                for u in foe: u.c, u.r = 2 + foe.index(u) % 2, foe.index(u) // 2
                for prop in range(7) if (PEOPLE.index(p) + TRADES.index(t)) % 5 == 0 else (0,):
                    A.B.S.prop = prop; S.gver = S.gver + 1; G.changed(); A.H.refresh(True); tall = max(tall, h.cost(lambda: h.run(1500))); h.trouble()
                    seen.add(h.shot().crop((0, 40, 480, 460)).tobytes())
    want = 60 * 2 + 12 * 6 * 2; assert len(seen) == want, (len(seen), want)
    print('figures: 60 of the player, each on two sides, with six things on the mask, none like another; dearest %d' % tall)


def friends():
    """whoever walks with you, with every trade there is: on the board in a pose of their own, both ways round, with the tool of the trade"""
    seen, n, ours = {}, 0, JOIN + KNOW['walk']
    own = dict(re.findall(r"person\('(\w+)', \{[^\n]*?trade = '(\w+)'[^\n]*?drawn = '", told('1.lua') + told('4.lua'))); assert set(own) == set(ours) | {'hedra'}, own
    for i, t in enumerate(TRADES):
        h = PC(BUILD, native=ALL); A = h.api; T = A.T; born(h, 2, PEOPLE[i % 6], t)
        for q in ours: T.join(q)
        for shift in (0, 3, 7):                       # everybody with one trade, which is yours as well, and then a mixture
            for k, q in enumerate(q for q in T.D.party.values() if q != 'you'): T.grow(q, 'trade', TRADES[(i + (k * shift if shift else 0)) % 10])
            for row in KNOW['fights'][1:4] if shift else KNOW['fights'][-1:]:
                id = row.split('/')[0]
                if id == 'yard': continue
                show(h, KNOW['hub'][0]); A.L.fight(id, True); A.H.refresh(True); h.run(1500); h.trouble(); assert A.screen() == 'fight' and not A.P.why, (id, A.P.why); n += 1
                G, S = A.G, A.G.S; alike(h, S)
                for u in S.units.values():
                    if u.side != 1 or u.kind == 'you': continue
                    k = A.F.KIND[u.kind]
                    name = G.shape(S, u, False); assert name[0] == ('f' if own.get(u.kind, k.of) == k.of else 'y'), (u.kind, k.of, name)
                    assert name[0] == 'f' or name[2] == str(TRADES.index(k.of)), (u.kind, k.of, name)
                    for r in ('', 'r'): e = A.P.entry(name + r); seen[name + r] = (e.rec, e.bytes)
                A.G.S = None; T.S.fighting = None; A.set_screen('read')
    for q in ours:                                    # and those who had no place on a board above
        for t in TRADES:
            T.grow(q, 'trade', t); k = A.F.KIND[q].look; assert (k is None) == (t == own[q]), (q, t, k)
            for r in ('', 'r') if k else ():
                e = A.P.entry('y%s%s' % (k, r)); assert e, (q, t); seen['y%s%s' % (k, r)] = (e.rec, e.bytes)
    have = set(re.findall(r'(y[a-z]\dr?)=', (Path(BUILD) / 'data/ixp.txt').read_text())); mine = {k for k in seen if k[0] == 'y'} | {'ya%d%s' % (i, r) for i in range(10) if TRADES[i] != 'harpoon' for r in ('', 'r')}
    assert len(have) == 6 * 9 * 2, len(have); assert mine == have and len({v for v in seen.values()}) == len(seen)
    print('friends: %d fights, and %d figures with a new trade, nobody like anybody else' % (n, len(have) // 2))


def bareheaded():
    """Jory has nothing over his face until he is given a mask. Until then he is drawn from behind: on his pages, on his own screens and in a fight"""
    h = PC(BUILD, native=ALL); A = h.api; T = A.T; born(h, 1, 'coast', 'rain'); T.join('jory'); T.S.pend = None; tab = h.L.table
    hand = [r.split('/')[0] for r in KNOW['fights'] if '/jory' in r][0]; out = []
    for given in (0, 1):
        A.B.S.flags.jory_mask = given or None; l = []
        for c in ('1C41', '1C47', 'CA10'): show(h, c); assert A.B.page().face == ('fjory' if given else 'fjorybare'), (c, A.B.page().face); l.append(h.shot().crop((0, 40, 190, 262)).tobytes())
        for s in ('joins', 'who'): A.L.to(s, tab(n='jory')); A.set_screen('read'); A.H.refresh(True); h.run(1500); h.trouble(); l.append(h.shot().crop((20, 60, 220, 290)).tobytes())
        show(h, KNOW['hub'][0]); A.L.fight(hand, True); A.G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); l.append(h.shot().crop((0, 700, 484, 804)).tobytes())
        A.G.S = None; T.S.fighting = None; A.set_screen('read'); out.append(l)
    assert all(a != b for a, b in zip(*out)), [a != b for a, b in zip(*out)]
    print('bareheaded: %d places show him without a mask, and with it when he has one' % len(out[0]))


def mouths():
    """the five mouths: chosen on the page, saved, on every cut of the eyes and in every view, under the ink and in a fight"""
    h = PC(BUILD, native=ALL); A = h.api; B, M = A.B, A.M
    A.begin(); B.S.name, B.S.mark = 'Wyn', 'heron'; dear = 0
    def at(c): B.go(c); A.H.refresh(True); h.run(1500); h.trouble(); return h.shot()
    assert B.S.mouth == 1 and B.load_text(re.sub('mouth=.*\n', '', B.save_text())).mouth == 1, 'an old save has the mouth it always had'
    for eyes in range(1, 5):
        B.S.eyes = eyes; looks = {c: set() for c in ('0B01', '0B02', '0B04')}
        for i in (2, 3, 4, 5, 1):
            at('0B01'); spots = [q for q in A.U.hits.values() if q[4] == 46 and q[2] > 300]; assert len(spots) == 5
            q = spots[i - 1]; dear = max(dear, h.cost(lambda: h.tap(int(q[1] + 30), int(q[2] + 20)))); h.run(1500); h.trouble(); assert B.S.mouth == i
            assert B.load_text(B.save_text()).mouth == i
            for c in looks: looks[c].add(at(c).crop((0, 60, 484, 520 if c != '0B01' else 290)).tobytes())
        assert all(len(v) == 5 for v in looks.values()), 'two of them look the same'
    # with a prop and with ink: neither takes the mouth away, and what is drawn across it lies on it
    for i in range(2, 6):
        B.S.mouth, B.S.prop, B.S.ink = i, 1 + i % 6, ''; M.leave(); a = at('0B02').crop((42, 128, 442, 528))
        m, want = (Image.open(ROOT / ('sealed/workshop/img/mo%df%s.png' % (i, x))).convert('L') for x in 'ma')
        on = Image.new('L', (400, 400), 255); a = a.convert('L').point(lambda v: 255 if v > 127 else 0)
        assert Image.composite(a, on, m).tobytes() == Image.composite(want, on, m).tobytes(), 'mouth %d is not on the mask' % i
        dear = max(dear, h.cost(lambda: h.stroke([(200, 400), (240, 402), (280, 400)])))
        assert a.tobytes() != h.shot().crop((42, 128, 442, 528)).convert('L').point(lambda v: 255 if v > 127 else 0).tobytes()
    B.S.prop, B.S.ink = 0, ''; born(h); A.T.join(JOIN[0]); brink(h); press(h, -1); assert A.screen() == 'fight'; seen = set()
    A.G.sel = 2
    for i in range(1, 6): B.S.mouth = i; A.G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); seen.add(h.shot().crop((0, 700, 484, 804)).tobytes())
    assert len(seen) == 5, len(seen)
    assert dear <= 150000, dear
    print('mouths: 5 on 4 cuts of the eyes, saved, with ink, with a prop and in a fight; dearest %d' % dear)


def dressed():
    """the six things that can be fixed to your mask: chosen, taken off, saved, over the ink, and wherever the mask is"""
    h = PC(BUILD, native=ALL); A = h.api; B, M = A.B, A.M
    A.begin(); B.S.name, B.S.mark = 'Wyn', 'heron'; dear = 0
    def at(c): B.go(c); A.H.refresh(True); h.run(1500); h.trouble(); return h.shot()
    def spots(): return [q for q in A.U.hits.values() if q[4] == 62]
    for eyes in range(1, 5):
        B.S.eyes = eyes; bare = {c: at(c).tobytes() for c in ('0B01', '0B02', '0B04')}; looks = {c: {bare[c]} for c in bare}
        for i in range(1, 7):
            at('0B01'); assert B.S.prop == 0 and len(spots()) == 6
            q = spots()[i - 1]; dear = max(dear, h.cost(lambda: h.tap(int(q[1] + 30), int(q[2] + 30)))); h.run(1500); h.trouble(); assert B.S.prop == i
            s = B.load_text(B.save_text()); assert s.prop == i
            for c in bare: looks[c].add(at(c).tobytes())
            at('0B01'); q = spots()[i - 1]; h.tap(int(q[1] + 30), int(q[2] + 30)); h.run(1500); assert B.S.prop == 0
        assert all(len(v) == 7 for v in looks.values()), 'two of them look the same'
    assert B.load_text(re.sub('prop=.*\n', '', B.save_text())).prop == 0, 'an old save has nothing on it'
    assert max(float(o[2]) for o in h.panel if o[0] == 'text') < 760
    # ink that is drawn across it lies underneath
    for i in range(1, 7):
        B.S.prop, B.S.ink = i, ''; M.leave(); a = at('0B02').crop((42, 128, 442, 528)); x = [q for q in A.U.hits.values()]
        m = Image.open(ROOT / ('sealed/workshop/img/pr%dfm.png' % i)).convert('L'); on = Image.new('L', (400, 400), 255)
        for y in (60, 90, 120, 150, 190): h.stroke([(60, 126 + y), (240, 126 + y + 6), (420, 126 + y)])
        dear = max(dear, h.cost(lambda: h.stroke([(150, 300), (240, 420), (330, 300)])))
        b = h.shot().crop((42, 128, 442, 528)); assert a.tobytes() != b.tobytes()
        assert Image.composite(a, on, m).tobytes() == Image.composite(b, on, m).tobytes(), 'ink on top of number %d' % i
    # and in a fight, on the small one
    born(h); A.T.join(JOIN[0]); brink(h); press(h, -1); assert A.screen() == 'fight'; seen = set()
    A.G.sel = 2
    for i in range(7): B.S.prop = i; A.G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); seen.add(h.shot().crop((0, 700, 484, 804)).tobytes())
    assert len(seen) == 7, len(seen)
    assert dear <= 150000, dear
    print('dressed: 6 things on 4 cuts of the eyes, on, off, saved and in a fight; dearest %d' % dear)


def begins():
    """whatever the road may bring must be a first page. R203 was one that follows from an answer, and everybody met it with nothing before it"""
    led = {(c['go'] if len(c['go']) == 4 else p[:2] + c['go']): p for p, q in PAGES.items() for c in q['choices']}
    led.update({(q['turn'] if len(q['turn']) == 4 else p[:2] + q['turn']): p for p, q in PAGES.items() if q['turn']})
    got = [c for f, end in (('4.lua', 'function D.road'), ('5.lua', 'local FULL')) for c in re.findall(r"\{ '(\w{4})'", told(f).split('local MEET')[1].split(end)[0])]
    assert len(got) > 5 + len(ROAD), got
    for c in got: assert c in PAGES and c not in led, (c, 'comes after', led.get(c))
    print('begins: %d things that the road may bring, each with its first page' % len(got))


def thirsty():
    """he asked how it could be made clear that walking without water costs life (28 December 2026). The chart says the price before anybody sets out,
    the life goes on the page that says so and not before, that page shows who has lost what, and a night without water says what it did not give"""
    sleeps = [c for c in CODES if re.search(r'(?m)^\.set .*\bsleep 1', next(q for q in re.split(r'(?m)^\.page ', (ROOT / 'sealed/scenes' / (c[:2] + '.txt')).read_text())[1:] if q.startswith(c[2:])))]
    assert len(sleeps) > 8, sleeps
    n, wrong = 0, set()
    for size, plain in LOOKS:
        h = PC(BUILD, native=ALL); A = h.api; A.B.set.plain = plain; A.U.set_size(size); A.B.set.size = size
        for depth in (1, 2, 3):
            for more in range(1 + len(JOIN)):
                born(h, depth, PEOPLE[more % 6], TRADES[more % 10]); T, B = A.T, A.B
                for q in JOIN[:more]: T.join(q)
                T.S.pend = None
                for k in ('jory_mask', 'rd_first', 'rd_drip'): B.S.flags[k] = 1
                who = list(T.D.party.values())
                for water in (0, 1, len(who) + 1):
                    for times in (0, 1, 2):
                        for q in who: T.S.hp[q] = T.max(q)
                        T.S.hp[who[-1]] = 2
                        T.S.at, T.S.hour, T.S.water, T.S.dried = 'hollow', 9, water, times
                        B.S.flags.rd_pillar = 0           # there is a thing on the road before it, and it must not find them hurt already
                        was = {q: T.S.hp[q] for q in who}
                        hours, w = T.leg('hollow', 'sow'); assert w > water, (w, water)
                        dry, life = T.dearth(hours, w); assert 1 <= dry <= hours and life > 0
                        if times == 0:
                            B.S.at = 'HO20'; A.L.to('chart', h.L.table_from({'on': 'sow'})); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
                            say = h.words(); assert 'would lose %s life' % T.number(life) in ' '.join(say.split()), say
                        quiet(h); T.walk('sow')
                        assert T.S.short == w and T.S.water == water and all(T.S.hp[q] == was[q] for q in who), 'hurt before anything has said so'
                        B.save(); B.load(); T.wake()
                        T.onward(); code = B.S.at
                        assert code == ('RD40', 'RD42', 'RD43')[times], code
                        assert T.S.water == 0 and not T.S.short and all(T.S.hp[q] == (max(1, was[q] - life) if T.thirsts(q) else was[q]) for q in who) and not T.thirsts('jory')
                        show(h, code); leaves = len(list(B.laid.leaves.values())); assert leaves < 3, (code, size, plain, len(who))
                        show(h, code, leaves); h.shot(); say = h.words()
                        for q in filter(T.thirsts, who): assert '%d to %d' % (was[q], T.S.hp[q]) in say, (code, q, say)
                        n += 1
                for c in sleeps:
                    T.S.water, T.S.hour, T.S.wound[who[1]] = 0, 19, True
                    B.S.at = 'HO20'; B.go(c); T.S.pend = None; assert B.S.trip.box[1] == c
                    B.save(); B.load(); T.wake()
                    show(h, c); leaves = len(list(B.laid.leaves.values()))
                    if leaves > 2: wrong.add(c)
                    show(h, c, leaves); h.shot(); assert 'four life back' in ' '.join(h.words().split()), (c, h.words())
                T.S.water = 30; B.go(sleeps[0]); assert not B.S.trip.box
    assert not wrong, ('three leaves with the box of a dry night', sorted(wrong))
    print('thirsty: %d dry walks, and %d pages where a night can be dry, all say what it costs' % (n, len(sleeps)))


def choosing():
    """he found the game railroaded (28 December 2026). A choice changes something, who you are opens answers, companions act on what they think of you,
    there are two roads to the Ribs, and what is put off is not there any more"""
    import subprocess
    r = subprocess.run([sys.executable, str(ROOT / 'tools/choices.py')], capture_output=True, text=True); assert r.returncode == 0, r.stdout
    n = dict(x.rsplit(' ', 1) for x in r.stdout.split('. ', 1)[1].strip().split(', '))
    for k in TRADES + PEOPLE: assert int(n.get(k, 0)) >= 2, (k, 'has nothing of its own to do')
    keyed = [(c, i, re.match(r'\[(\w+)\|', q['text'])[1]) for c in CODES for i, q in enumerate(PAGES[c]['choices']) if q['text'][:1] == '[']
    seen = 0
    for k in TRADES + PEOPLE:                        # each of them, by somebody who can, and not by somebody who cannot
        h = PC(BUILD, native=ALL); A = h.api
        born(h, 2, k if k in PEOPLE else 'coast', k if k in TRADES else 'bell'); T, B = A.T, A.B
        for q in JOIN: T.join(q)
        T.S.pend = None
        for c, _i, key in keyed:
            here = [str(x.key) for x in PAGE(h, c).choices.values() if x.key]
            can = T.can(key, 'x')
            if key == k and (key in here):
                x = next(x for x in B.page().choices.values() if x.key == k); assert x.tag and B.hook.doer() is not None
                B.choose(x, 1); h.run(200); s = ' '.join(str(i[2]) for i in B.page()['items'].values()) if L_is_page(A) else ''; assert '{' not in s and '|' not in s, (c, s)
                seen += 1
            elif not (can[0] if isinstance(can, tuple) else can): assert key not in here, (c, key)
    h = PC(BUILD, native=ALL); A = h.api; born(h, 2, 'coast', 'lamp'); T, B = A.T, A.B
    T.join('jory'); T.S.pend = None
    B.apply('re_hedra:+2'); B.S.at = 'HO20'; B.go('HO02'); s = [i[2] for i in B.page()['items'].values()]; assert s[-1] == 'Hedra thinks much better of you.', s
    B.save(); B.load(); T.wake(); B.forget(); assert [i[2] for i in B.page()['items'].values()][-1] == s[-1]
    B.go('HO03'); assert 'thinks' not in ' '.join(i[2] for i in B.page()['items'].values())
    assert not T.friend(); B.apply('re_hedra:+1'); assert T.friend() == 'hedra' and 'trusts you' in T.thinks('hedra')
    c = h.L.table_from({'attr': 'wits', 'knack': 'none', 'need': 12, 'help': ''}); a = T.sum(c)[0]; B.S.flags.re_hedra = 0; assert a - T.sum(c)[0] == 1
    B.S.flags.re_jory = -3; assert T.sum(c)[0] == a - 2; T.S.at, T.S.hour = 'hollow', 19
    assert T.page(T.D.camp) == 'RG21'; B.go('RG21'); B.go('RG23'); assert T.apart('jory') and list(T.comers().values()) == ['you', 'hedra'] and T.page(T.D.camp) == 'CA01'
    B.go('RG25'); assert not T.apart('jory') and T.page(T.D.camp) == 'CA01'
    B.S.flags.re_hedra = 4; assert T.page(T.D.camp) == 'RG71'; B.go('RG71'); assert T.page(T.D.camp) == 'CA01'
    A.L.fight('hollow', True); S = A.G.S; me = S.units[1]; assert me.kind == 'you' and me.friend == 'hedra'      # she gets in the way, once
    me.hp = 2; A.F.hurt(S, me, 9); assert me.hp == 1 and S.stood; A.F.hurt(S, me, 9); assert me.under
    for day, to, want in ((2, 'sow', 'FS01'), (3, 'sow', 'FS50'), (2, 'cart', 'CT01'), (3, 'cart', 'CT20'), (4, 'patience', 'LB01'), (5, 'patience', 'LB30')):
        h = PC(BUILD, native=ALL); A = h.api; born(h, 2, 'coast', 'lamp'); T, B = A.T, A.B; T.join('jory'); T.S.pend = None
        for k in ('jory_mask', 'rd_first', 'rd_pillar', 'rd_drip', 'rd_dusk', 'know_cart', 'know_patience'): B.S.flags[k] = 1
        T.S.at, T.S.hour, T.S.day, T.S.water = 'town', 6, day, 90; assert first(T.can_walk(to)), to
        quiet(h); T.walk(to)
        if to != 'sow' and day > 2: assert B.S.at == 'FS70', B.S.at; B.go('FS74'); assert getattr(T, 'with')('merrin'); T.S.pend = None; T.onward()
        assert B.S.at == want, (day, to, B.S.at)
    for road in (('town', 'sow', 'anchors', 'ribs'), ('town', 'hollow', 'patience', 'ribs')):
        for a, b in zip(road, road[1:]): assert T.leg(a, b)[0] <= 12, (a, b)
    print('choosing: %d answers opened by who somebody is, two roads, and nothing that changes nothing' % seen)


def PAGE(h, c):
    h.api.B.S.at = c; h.api.B.forget(); return h.api.B.page()


def L_is_page(A): return A.B.S.at in PAGES and A.screen() == 'read'


def crowd():
    """as many answers as there can be, for whoever they are: they fit on one leaf"""
    import itertools
    of = {c: [re.match(r'\[(\w+)\|', q['text'])[1] for q in PAGES[c]['choices'] if q['text'][:1] == '['] for c in CODES}
    fl, n = flags_of(), 0
    for size, plain in LOOKS:
        for c, keys in of.items():
            if not keys or KIND[c] == 'camp': continue
            tr, pe = [k for k in keys if k in TRADES], [k for k in keys if k in PEOPLE] or ['coast']
            sets = {tuple(sorted(x)) for x in itertools.combinations(tr, min(3, len(tr)))} or {()}
            for people, q, turn in itertools.product(pe, sets, range(4)):
                    rnd = random.Random(turn)
                    h = PC(BUILD, native=ALL); h.api.B.set.plain = plain; h.api.U.set_size(size); h.api.B.set.size = size
                    born(h, 2, people, q[0] if q else 'fist'); T, B = h.api.T, h.api.B
                    for x in JOIN[:2]: T.join(x)
                    for x, k in zip(JOIN[:2], q[1:]): h.api.F.KIND[x].of = k
                    for k in fl: B.S.flags[k] = (1, 0, rnd.randint(0, 1), rnd.randint(0, 1))[turn]
                    for x in KNOW['implies'] * 3:
                        a, b = x.split('=')
                        if B.S.flags[a] == 1: B.S.flags[b] = 1
                    for x in KNOW['only']:
                        for k in [k for k in x.split(',') if B.S.flags[k] == 1][1:]: B.S.flags[k] = 0
                    for k in keys:
                        if h.api.T.D.goods[k]: T.give(k)
                    for k in PEOPLE: B.S.flags['p_' + k] = int(k == people)
                    for k in TRADES: B.S.flags['t_' + k] = int(k == (q[0] if q else 'fist'))
                    show(h, c); L_ = len(list(B.laid.leaves.values())); assert L_ <= (1 if KIND[c] == 'hub' else 2), (c, people, q)
                    if L_ == 2: show(h, c, 2)
                    h.shot(); n += 1
    print('crowd: %d pages with all the answers that somebody could have' % n)


def joining():
    """nobody's screen comes up before a page has said that they are with you, and it comes as that page is left, before a fight (he asked, 28 December 2026)"""
    told = collections.defaultdict(set)
    for f in sorted((ROOT / 'sealed/scenes').glob('*.txt')):
        for pg in re.split(r'(?m)^\.page ', f.read_text())[1:]:
            code = f.stem + pg.split()[0]
            for m in re.finditer(r'(?m)^(\.set|\* .*?\| (\w+) \|).*?\bjoin_(\w+) 1', pg): told[m[3]].add(f.stem + m[2] if m[2] else code)
    assert set(told) == {'hedra'} | set(JOIN) | set(KNOW['walk']), sorted(told)
    n = 0
    for who, codes in told.items():
        for code in sorted(codes):
            h = PC(BUILD, native=ALL); A = h.api; born(h, 2, 'coast', 'bell'); T, B, L = A.T, A.B, A.L
            if who != 'hedra': T.made('hedra').asked = True
            T.S.pend = None
            for q in JOIN:                    # whoever was there before
                if q == who: break
                T.join(q); T.made(q).asked = True
            T.S.pend = None
            show(h, code); T.join(who); B.forget(); A.H.refresh(True); h.run(1500); h.trouble()
            p = B.page()
            assert any(i[1] == 'i' and T.name(who) in i[3] for i in p['items'].values()), (code, 'does not say that %s is with you' % who)
            go = p.turn.go if p.turn else [c.go for c in p.choices.values()][0]
            if p.turn: assert B.hook.label(p).lower().endswith('what %s can do' % T.name(who).lower()), code
            before = B.S.at; assert L.screen == 'read'
            B.go(go); A.set_screen('read'); assert L.screen == 'joins' and B.S.at == before, (code, L.screen, B.S.at)
            A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); h.tap(360, 765); h.shot(); n += 1      # Keep
            assert T.made(who).asked and (A.screen() == 'fight' if go.startswith('fight') else B.S.at != before), (code, A.screen(), B.S.at)
    print('joining: %d ways, each said on a page before it is asked about' % n)


def changes():
    """keeping and changing everybody, and what levels 3 and 4 ask: every trade, both ways it turns, everything that may be learned"""
    n = 0
    for (size, plain), trades in zip(LOOKS, (TRADES, TRADES[:5], TRADES[5:])):
        for k, t in enumerate(trades):
            h = PC(BUILD, native=ALL); A = h.api; A.B.set.plain = plain; A.U.set_size(size); A.B.set.size = size
            born(h, 2, PEOPLE[k % 6], t); T, L, U = A.T, A.L, A.U
            for q in JOIN + KNOW['walk']: T.join(q)
            show(h, KNOW['hub'][0])
            who = list(T.D.party.values())[1:]
            tab = h.L.table
            def see(name, m):
                nonlocal n
                L.to(name, tab(n=m)); A.set_screen('read'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); n += 1
                assert not U.Lk.long, (name, m, t, U.Lk.long)
            def at(x, y): h.tap(x, y); h.shot()
            m = who[k % len(who)]
            see('joins', m)
            press(h, 1); assert L.screen == 'trade'
            i = TRADES.index(t)
            order = [x for x in T.D.grows.TRADES.values()]
            for j, o in enumerate(order): at(100 + j % 2 * 230, int(U.y) + 30 + j // 2 * 48); assert L.turning() .startswith(o) or not L.turning(), (o, L.turning())
            j = order.index(t); at(100 + j % 2 * 230, int(U.y) + 30 + j // 2 * 48)
            press(h, -1); assert L.screen == 'points', L.screen
            at(int(U.r) - 92, int(U.y) + 40); at(int(U.r) - 28, int(U.y) + 40 + 74); press(h, -1)
            assert L.screen == 'read' and T.S.made[m].trade == t, (L.screen, m, t)
            k_ = h.L.eval('function(F, m) return F.KIND[m] end')(A.F, m); assert k_['of'] == t and T.S.hp[m] <= T.max(m)
            arms = [T.S.kit[x].arm for x in T.D.party.values()]; assert len(set(arms)) == len(arms), arms
            see('who', m)
            T.rise(2)
            for q in ['you'] + who: see('way', q); at(200, int(U.y) + 60); see('way', q); at(200, 560); press(h, -1); assert T.S.made[q].way, q
            T.rise(1)
            for q in ['you'] + who: see('work', q); at(200, int(U.y) + 60 + 150 * (k % 4)); press(h, -1); assert T.S.made[q].work, q
            see('who', 'you'); see('who', m); T.S.pend = None
            for q in who: T.S.made[q].work = None; T.made(q).asked = True      # and all of them at once, if they are left to it
            T.rise(0); left = [x.n for x in T.S.pend.values()] if T.S.pend else []; assert sorted(left) == sorted(who), (left, who)
            see('work', left[0]); press(h, -2); assert all(T.S.made[q].work for q in who) and not len(list(T.S.pend.values())) and L.screen == 'read'
            T.S.pend = None
            for q in who: T.made(q).asked = True
            before = A.B.save_text(); h.G.on_leave()
            h2 = PC(BUILD, native=ALL, store=h.store, start=h.now); assert h2.api.B.save_text() == before
    print('changes: %d screens, everybody can be kept or changed' % n)


def fetched():
    """the pictures of a fight are fetched while the page before it is read: how many files its first look still has to open"""
    h = PC(BUILD, native=ALL); A = h.api; born(h, 2, 'selk', 'harpoon'); T = A.T; late = {}
    for n in JOIN + KNOW['walk']: T.join(n)
    for i, n in enumerate(list(T.D.party.values())[1:]): T.grow(n, 'trade', TRADES[i])      # and with new trades, whose figures lie somewhere else
    for row in KNOW['fights']:
        id = row.split('/')[0]
        if id == 'yard': continue
        for n in T.D.party.values(): T.S.hp[n] = 40; T.S.wound[n] = None
        show(h, KNOW['hub'][0]); A.P.let_go(); l = A.B.hook.fight(id)
        while A.P.ahead(l): pass
        h.wholes.clear(); A.L.fight(id, True); A.H.refresh(True); h.run(1500); h.trouble(); assert A.screen() == 'fight', id
        late[id] = sum(w[0] == 'p' for w in h.wholes); A.G.S = None; T.S.fighting = None; A.set_screen('read')
    assert max(late.values()) <= 2 and sum(late.values()) <= 3, late
    print('fetched before a fight: %d fights, and %d files that their first look had to open' % (len(late), sum(late.values())))


def room():
    """the later fights with less memory than the reader has: nothing may be lost, and nothing may fail to open"""
    for cap in (0, 4500, 4000, 3500):
        h = PC(BUILD, native=ALL, room=cap); A = h.api; born(h, 2, 'coast', 'rain'); T = A.T; rnd = random.Random(cap)
        for n in JOIN + KNOW['walk']: T.join(n)
        for row in KNOW['fights'][4:]:
            id = row.split('/')[0]
            for n in T.D.party.values(): T.S.hp[n] = 40; T.S.wound[n] = None
            show(h, KNOW['hub'][0]); A.L.fight(id, True); A.H.refresh(True); h.run(1500); h.trouble(); assert A.screen() == 'fight', id
            for _ in range(12):
                if A.screen() != 'fight' or not A.G.S or A.G.S.over: break
                h.tap(*rnd.choice([(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2)) for r in A.U.hits.values()])); h.trouble(); assert not A.P.why, (id, cap, A.P.why)
            A.G.S = None; T.S.fighting = None; A.set_screen('read')
        print('room for %s KB: %d at most, cleared %d times, tried again %s' % (cap or 'any', h.peak, h.collects, A.P.again or 0))


def explained():
    """whoever is on a board, whatever they do, and whatever can be done to them by hand has its entry"""
    h = PC(BUILD, native=ALL); A = h.api; born(h)
    has = {l.split('\t')[0] for l in (Path(BUILD) / 'data/terms.txt').read_text().split('\n') if l}
    K, M = A.F.KIND, h.L.eval('GOT and GOT.read or nil')
    moves = re.findall(r"MOVES\.(\w+)", (told('4.lua') + told('5.lua') + told('act.lua'))) + ['bailiff', 'caller', 'curate', 'wrecker', 'linkman']
    lost, n = set(), 0
    for f in A.D.fights.values():
        for u in f.units.values():
            k = K[u[1]]
            if u[1] == 'wall' and 't.wall' not in has: lost.add('t.wall')
            if not k or k.side == 1 or u[1] in ('rock', 'barrel', 'wall', 'watcher'): continue
            n += 1
            if 'f.' + u[1] not in has: lost.add('f.' + u[1])
            if k.term and k.term not in has: lost.add(k.term)
            if k.side == 2 and u[1] not in moves: lost.add('moves of ' + u[1])
            if k.take and 's.takedown' not in has: lost.add('s.takedown')
    said_ = {l.split('\t')[0].split('.')[0] for p in ('words.txt', 'words2.txt') if (Path(BUILD) / 'data' / p).exists() for l in (Path(BUILD) / 'data' / p).read_text().split('\n') if l}
    for f in A.D.fights.values():
        for u in f.units.values():
            if K[u[1]] and K[u[1]].side == 2 and u[1] not in said_: lost.add('words of ' + u[1])
    way = lambda a, b: A.D.legs[a + ' ' + b] or A.D.legs[b + ' ' + a]
    late = {p for p in A.D.order.values() if A.D.places[p].when and '!' not in A.D.places[p].when}
    lost |= {(a, b) for a, b in itertools.combinations(A.D.order.values(), 2) if not way(a, b) and not (a in ('cart', 'patience') and b in late)}      # every two places, or it would be an hour. Those two are off the chart by then
    lost |= {n for n in KNOW['heard'] if not A.D.names[n]}
    lost |= {'t.' + g for f in A.D.fights.values() if f.ground for g in f.ground if 't.' + g not in has}
    five = {l.split('\t')[0]: l.split('\t')[3] for l in (Path(BUILD) / 'data/terms.txt').read_text().split('\n') if l.startswith('t.') and l.split('\t')[0][2:] in ('brawn', 'grace', 'wits', 'nerve', 'voice')}
    assert len(five) == 5 and not any(re.search(r'\d|\bpoint', t) for t in five.values()), 'what the five are like is said without sums'
    A.B.go(KNOW['hub'][0]); A.L.read(); A.L.aside('who', h.L.table(n='you')); A.set_screen('read'); A.H.refresh(True); h.run(1500)
    h.tap(300, 120); assert A.L.screen == 'stats' and A.T.S.learned.stats; h.shot(); press(h, -1); assert A.L.screen == 'who'
    assert not lost, lost
    for id in A.D.fights:                            # and a finger held on every square of every board opens something, or nothing, and never closes the app
        if id in ('steps', 'hollow'): continue
        for q in JOIN: A.T.join(q)
        show(h, KNOW['hub'][0]); A.L.fight(id, True); A.H.refresh(True); h.run(1500)
        for u in list(A.G.S.units.values()):
            x, y = A.G.centre(u.c, u.r); h.hold(int(x), int(y) + 40); h.shot()
            if A.G.mode == 'read': press(h, 1 + sum(q[2] < 700 for q in A.U.hits.values())); assert A.G.mode != 'read', id
        A.G.S = None; A.T.S.fighting = None; A.set_screen('read')
    print('explained: %d on the boards, each with its entry' % n)


def poses():
    n = 0
    for p in PEOPLE:
        for f in ENDS:
            h = PC(BUILD, native=ALL); A = h.api; born(h, 2, p, 'bell'); A.T.join(JOIN[0]); A.T.join(JOIN[1])
            A.L.fight(f); assert A.screen() == 'fight'; n += alike(h, A.G.S)
    print('poses: %d figures in %d fights, nobody like anybody else' % (n, len(PEOPLE) * len(ENDS)))


def yard():
    """every page of the lesson, in both sizes and both looks"""
    n = 0
    for size, plain in LOOKS:
        h = PC(BUILD, native=ALL); A = h.api; A.U.set_size(size); A.B.set.size, A.B.set.plain = size, plain
        born(h)
        for at in re.findall(r"^  \['(\w+)'\] = \{ n", (ROOT / 'sealed/data/3.lua').read_text(), re.M):
            A.Te.go(at); A.set_screen('yard'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); n += 1
        def go(): A.Te.go('6'); A.set_screen('yard')
        theirs(h, go, press, lambda: A.Te.place()); n += 3; assert A.B.set.steps == A.G.steps
        go(); A.H.refresh(True); h.run(1500); press(h, -2); assert A.B.set.steps, 'what is chosen in the yard holds for every fight'; press(h, -2); assert not A.B.set.steps
    print('the yard: %d pages, and the turn of the others both ways' % n)


def by_the_hour():
    """day by day and dark after dark, everywhere at once; the plain page and the empty frames when they are asked for"""
    h = PC(BUILD, native=ALL); A = h.api
    ink = lambda im: 100 - ImageStat.Stat(im.crop((2, 2, 482, 48))).mean[0] / 2.55       # how dark the heading is
    assert A.U.look == 'n' and ink(h.shot()) > 50, 'the title page is not dark'
    born(h); T = A.T; T.join(JOIN[0])
    def is_(want):
        A.H.refresh(True); h.run(1500); h.trouble(); im = h.shot()
        assert A.U.look == want and (ink(im) > 40) == (want == 'n'), (A.screen(), A.L.screen, A.U.look, want, ink(im))
        return im
    for hour in range(5, 24):
        T.S.hour = hour; want = 'n' if hour >= T.D.dusk else 'd'
        show(h, KNOW['hub'][0]); is_(want)
        for s in ('chart', 'party', 'journal', 'menu', 'recap'): A.L.to(s); is_(want)
    for k, v in T.D.sky.items():
        assert v in 'dn' and any(c.startswith(k) for c in PAGES), k
        for c in CODES:
            if c.startswith(k) and len(k) == 4 or c[:2] == k and c not in T.D.sky: show(h, c); is_(v)
    T.S.hour = 11; brink(h); press(h, -1); assert A.screen() == 'fight'; is_('d'); assert A.G.S.look == 'd'
    T.S.hour = 20; is_('n'); assert A.G.S.look == 'n'
    A.B.set.plain = True; is_(None); assert A.G.S.look is None
    A.B.set.plain = False; is_('n')
    # what you drew is on your small mask as well, when somebody else is to act
    A.G.sel = 2; A.G.changed(); a = is_('n').crop((2, 710, 80, 800))
    A.B.S.ink = h.L.eval('function(K) return K.encode(K.mark(5)) end')(A.K); b = is_('n').crop((2, 710, 80, 800))
    assert a.tobytes() != b.tobytes(), 'no mark on the small mask'
    A.G.S = None; A.T.S.fighting = None; show(h, KNOW['hub'][0])
    # the two settings, and that they are kept
    A.to('settings'); is_('n'); n = len(list(A.U.hits.values())); blank = lambda: int(A.H.blanks or 0)
    assert blank() == 0
    press(h, 8); assert A.B.set.clear == 'white'; press(h, 8); assert A.B.set.clear == 'black'; press(h, 3); assert A.B.set.steps and A.G.steps and 'One by one' in h.words()
    press(h, -1); was = blank(); assert was >= 1, 'no empty frame'
    A.to('settings'); A.H.refresh(True); h.run(1500); press(h, 7); assert A.B.set.plain and A.U.look is None
    h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api
    assert A.G.steps and A.B.set.plain and A.B.set.clear == 'black' and A.U.look is None; h.shot()
    A.to('report'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); assert 'day' in h.words() and 'dark' in h.words(), h.words()
    print('by the hour: day, dark and plain, on pages, screens and in fights; settings kept')


def asking():
    h = PC(BUILD, native=ALL); born(h); T = h.api.T; T.join(JOIN[0]); T.join(JOIN[1])
    rows = [l.split('\t') for l in told('asks.txt').split('\n') if l and l[0] != '#']
    who_at = {}
    for c, p in PAGES.items():
        for q in p['choices']:
            if q['go'].startswith('ask:'): who_at[q['go'][4:]] = c
    n = 0
    lat = lambda t: t.encode().decode('latin-1')
    def ask(who, word):
        show(h, who_at[who])
        for f in flags_of(): h.api.B.S.flags[f] = None
        for want in (1, None):                          # the choice may need a flag to be there at all
            for q in PAGES[who_at[who]]['choices']:
                if q['go'] == 'ask:' + who:
                    for f in q['if'].split('&'):
                        if f: h.api.B.S.flags[f.lstrip('!')] = None if f[0] == '!' else 1
        for f, v in extra.items(): h.api.B.S.flags[f] = v
        show(h, who_at[who])
        last = len(list(h.api.B.laid.leaves.values()))
        if last > 1: show(h, who_at[who], last)               # the answers are at the foot of the last leaf
        i = next(i for i, r in enumerate(h.api.B.page().choices.values(), 1) if r['go'].startswith('ask:'))
        h.answer(word); press(h, i + 1)
        return h.api.L.about()
    for w, words, sets, text in rows:
        if words == '?' or w == 'all': continue
        extra, cond = {}, ''
        if words[0] == '[': cond, words = words[1:].split(']', 1); extra[cond.lstrip('!')] = None if cond[0] == '!' else 1
        for word in words.split(',')[:3]:
            got = ask(w, word.title())
            want = [lat(t) for a, b, c, t in rows if any(' %s ' % x in ' %s ' % word for x in b.split(']')[-1].split(',')) and a in (w, 'all')]
            assert got.text in want and (not cond or got.text == lat(text)), (w, words[:12])
            h.shot(); n += 1
    extra = {}
    for w in {r[0] for r in rows} - {'all'}: assert ask(w, 'zebra').known is False; h.shot()
    print('asked %d words of %d people, all answered' % (n, len({r[0] for r in rows}) - 1))


def decide(h, rnd):
    G = h.api.G; S = G.S
    r = rnd.random()
    for u in S.units.values():
        if u.side == 1:
            u.hp = max(1, u.hp - rnd.randint(0, 10))
            if r > .75 or rnd.random() < .12: u.under, u.hp = 3, 0
        elif u.side == 2 and r <= .75: h.api.F.leave(S, u, 'dead' if r < .38 else 'left')
    S.over = 'lost' if r > .75 else 'won'
    G.mode = 'over'
    h.api.H.refresh(True); h.run(1500); h.trouble()


first = lambda v: v[0] if isinstance(v, tuple) else v
tried = collections.Counter()


def telling(k, seen, real=False, first_time=False, h=None):
    """from the first morning to the last page. first_time: reads everything once and goes on, as a person would"""
    done, rnd = set(), random.Random(k)
    if not h:
        h = PC(BUILD, native=ALL, start=100000 + 7919 * k)
        born(h, 2 if first_time else 1 + k % 3, PEOPLE[k % 6], TRADES[(k + k // 10) % 10], rnd.sample(KNACKS, 2), button=k % 4 != 3, asks=True)
    A = h.api; T, B, L = A.T, A.B, A.L
    words = taps = fights = dry = 0
    log, low, scared = [], 99, 0
    for step in range(3000):
        if A.screen() == 'fight':
            fights += 1
            if real:
                from lab_test import play
                for _ in range(80):
                    play(h, rnd, 10)
                    if A.screen() == 'help': press(h, -1)
                    if A.screen() != 'fight': break
                else: decide(h, rnd)
            else: decide(h, rnd)
            assert A.screen() == 'read', A.screen()
            continue
        if A.screen() == 'yard': press(h, -1); taps += 1; continue
        code, at = B.S.at, L.screen
        if at == 'read':
            if not log or log[-1] != code: words += sum(len(i[2].split()) for i in B.page()['items'].values() if i[1] in 'pi') + sum(len(c.text.split()) for c in B.page().choices.values()); log.append(code); dry += code == KNOW['dry'][0]
            seen[code] += 1
            if KIND[code] == 'stop' or code in KNOW['end']: break
        S = T.S
        low = min(low, S.water)
        scared = max(scared, sum(S.hp[n] * 2 < T.max(n) for n in T.D.party.values()))
        assert S.water >= 0 and all(1 <= S.hp[n] <= T.max(n) for n in T.D.party.values()) and S.hour <= 23, (code, S.water, S.hour)
        hits = [r for r in A.U.hits.values() if r[2] > 46]
        assert hits, 'nothing to tap at %s %s' % (code, at)
        h.answer(rnd.choice(['name', 'sea', 'cheese', 'mother', SAID, '']))
        rows = [r for r in hits if r[1] == 0 and r[3] == 480]
        foot = [r for r in hits if r[2] >= 650 and r[3] < 480]
        r = None
        if at == 'read' and rows:
            ch = B.page().choices
            goes = [ch[i + 1].go for i in range(len(rows))]
            fresh = [i for i in range(len(rows)) if (code, goes[i]) not in done]
            kind = KIND[code]
            stay = [i for i in fresh if goes[i] != 'chart']
            if kind == 'camp' and T.can_sleep() and (not fresh or not first_time and rnd.random() < .25): r = foot[0]
            elif kind == 'camp' and not T.can_sleep() and not fresh: r = foot[-1] if any(first(T.can_walk(p)) and B.test(T.D.places[p].when) for p in T.D.order.values()) else foot[0]      # nowhere to go today: wait for evening
            elif kind == 'camp' and not fresh: r = foot[0]
            elif kind == 'hub' and not stay:
                can = [p for p in T.D.order.values() if first(T.can_walk(p)) and B.test(T.D.places[p].when)]
                r = foot[-1] if can else foot[1] if len(foot) > 2 else rows[-1]      # camp, or the bed at the end of the list
            elif kind == 'hub' and not first_time and rnd.random() < .15: r = rnd.choice(foot)
            else:
                pool = (stay or fresh) if fresh and rnd.random() < .9 else list(range(len(rows)))
                if goes and code == KNOW['market'][0] and first_time: pool = pool
                i = min(pool, key=lambda i: (tried[code, goes[i]], rnd.random())) if rnd.random() < .6 and not first_time else rnd.choice(pool)
                tried[code, goes[i]] += 1; done.add((code, goes[i])); r = rows[i]
        elif at == 'chart':
            ok = [p for p in T.D.order.values() if first(T.can_walk(p)) and B.test(T.D.places[p].when)]
            new = [p for p in ok if not S.seen[p]]
            if L.about().on and first(T.can_walk(L.about().on)): r = foot[-1]
            elif ok:
                near = sorted((p for p in new if p != 'drop'), key=lambda p: first(T.leg(S.at, p)))      # somebody who reads goes to the nearest that they have not seen, and then to where they are wanted
                to = near[0] if near and rnd.random() < .8 else 'newbottom' if first_time and B.value('nb_done') == 0 and B.value('well_ready') == 1 and 'newbottom' in ok else 'drop' if 'drop' in ok else None
                if HOMING and B.value('li_done') == 1 and B.value('tb_seen') == 0: to = next((x for x in ('town', 'hollow', 'sow', 'anchors') if x in ok), to)
                lost = T.S.day > 20 and rnd.random() < .6 and next((x for x in ('drop', 'newbottom', 'town') if x in ok and T.S.at != x), None)      # one that has wandered for three weeks goes where it is wanted
                p = T.D.places[lost if lost else to if first_time and to else rnd.choice(new) if new else ok[-1] if rnd.random() < .5 else rnd.choice(ok)]      # sooner or later they go on
                h.tap(int(p.x), int(p.y) + 46); taps += 1; continue
            else: h.key('back', 1500); h.trouble(); taps += 1; done -= {x for x in done if x[1] == 'chart'}; continue
        elif at in ('joins', 'trade', 'points', 'way', 'work'):      # keep them, or change them; which way, and what else
            if at in ('way', 'work'): r = foot[-1] if L.turning() != '' else rnd.choice(rows)
            elif at == 'joins': r = foot[-1] if first_time or rnd.random() < .6 else foot[0]
            else: r = rnd.choice(hits) if rnd.random() < .6 else foot[-1] if rnd.random() < .7 else foot[0]
        elif at in ('read', 'roll'): r = foot[-1] if foot and rnd.random() < .8 else rnd.choice(foot or hits)
        elif rnd.random() < .45: r = rnd.choice(hits)
        else: h.key('back', 1500); h.trouble(); taps += 1
        if r: h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2)); taps += 1
        if A.screen() == 'title': press(h, 1)
        if step % 41 == 40:                       # put it down, open it again
            before = B.save_text(); h.G.on_leave()
            h = PC(BUILD, native=ALL, store=h.store, start=h.now)
            A = h.api; T, B, L = A.T, A.B, A.L
            if before != B.save_text(): raise AssertionError('a save came back different at ' + B.S.at)
            press(h, 1); h.trouble()
            if L.screen == 'recap': h.shot(); press(h, -1)
        if step % 9 == 0: h.shot()
    else:
        print('telling %d did not end: %s %s day %d hour %d' % (k, B.S.at, ' '.join(log[-12:]), T.S.day, T.S.hour))
        return None
    return dict(words=words, taps=taps, fights=fights, walks=T.S.walks, water=T.S.water, low=low, pages=len(log), day=T.S.day, dry=dry, parts=dict(collections.Counter(c[:2] for c in log)))


def tellings(n, real=0, person=0):
    seen, out = collections.Counter(), []
    for k in range(n): out.append(telling(k, seen, real=k < real))
    per = [telling(1000 + k, seen, first_time=True) for k in range(person)]
    bad = [o for o in out + per if o is None]
    mid = lambda l, key: sorted(o[key] for o in l)[len(l) // 2]
    keys = ('words', 'pages', 'taps', 'fights', 'walks', 'day', 'low', 'water')
    print('tellings %d, unfinished %d' % (n + person, len(bad)))
    for name, l in (('bots', [o for o in out if o]), ('read like a person', [o for o in per if o])):
        if l: print('%s, the middle one: ' % name + ', '.join('%s %d' % (q, mid(l, q)) for q in keys) + '. Ran dry %d of %d' % (sum(o['dry'] > 0 for o in l), len(l)))
    missed = sorted(set(CODES) - set(seen))
    print('pages never reached: %s' % (' '.join(missed) or 'none'))
    assert not bad
    return missed


def three_tellings():
    """one is put down in the middle of a fight, another is begun, and the first is there again as it was. Ending one leaves the others"""
    h = PC(BUILD, native=ALL); born(h, trade='lead'); A = h.api; A.T.join(JOIN[0]); brink(h); press(h, -1); assert A.screen() == 'fight'
    was = A.G.save()
    def at(s): A.to(s); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
    for size in ('medium', 'small'): A.U.set_size(size); at('title'); at('tellings'); at('sure')
    at('tellings'); press(h, 2); h.shot(); assert A.B.set.slot == 2 and not A.B.S and not A.T.S and not A.G.S
    press(h, -1); assert A.B.S.at == '0A01'
    born(h, trade='rain', people='hermit'); assert A.T.S.me.trade == 'rain'; at('tellings')
    h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api
    assert A.B.set.slot == 2 and A.T.S.me.trade == 'rain'
    A.to('tellings'); A.H.refresh(True); h.run(1500); h.shot(); press(h, 1); h.shot(); assert A.B.set.slot == 1 and A.T.S.me.trade == 'lead', A.T.S.me.trade
    press(h, -1); assert A.L.screen == 'recap', A.L.screen; press(h, -1)
    assert A.screen() == 'fight' and re.sub('time=[0-9]+', '', A.G.save()) == re.sub('time=[0-9]+', '', was)
    A.to('tellings'); A.H.refresh(True); h.run(1500); press(h, 5); assert A.screen() == 'sure', A.screen(); press(h, -1); assert A.screen() == 'tellings' and not A.B.S; h.shot()
    h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api; assert not A.B.S
    A.to('tellings'); A.H.refresh(True); h.run(1500); press(h, 2); assert A.T.S.me.trade == 'rain'
    print('three tellings: put down, picked up, ended, and none in the way of another')


def every_blow():
    """all ten trades in a fight, by tapping: each of their skills at somebody near and somebody far, and nothing too wide for its button"""
    n, did, chosen = 0, collections.defaultdict(set), set()
    for k, t in enumerate(TRADES):
        for size in ('medium', 'small'):
            h = PC(BUILD, native=ALL); A = h.api; born(h, 1, PEOPLE[k % 6], t); A.U.set_size(size); A.T.join(JOIN[0]); A.L.fight(KNOW['fights'][0].split('/')[0]); G = A.G; S = G.S
            foes = [u for u in S.units.values() if u.side == 2]; me = S.units[1]
            for at in ((1, 0), (3, 0)):
                for b in range(4):
                    if not G.S or G.S.over: break
                    me.acts, me.breath, me.swell, me.hp, me.under = 2, 9, 6, me.max, None
                    f = next(iter([u for u in foes if not u.gone and not A.F.kind(u).heavy] or [u for u in foes if not u.gone])); f.hp = f.max = 99
                    for u in S.units.values():
                        if u.id != me.id and u.c == me.c + at[0] and u.r == me.r: u.c, u.r = f.c, f.r
                    f.c, f.r = me.c + at[0], me.r
                    G.sel, G.tgt, G.mode, G.plan, G.say, G.told = 1, f.id, 'act', None, None, None; G.changed(); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
                    hits = [q for q in A.U.hits.values()]
                    row = [q for q in hits if 560 < q[2] < 640 and q[3] < 200] if b < 3 else [q for q in hits if 640 <= q[2] < 700]
                    if b < 3 and len(row) > b: q = row[b]
                    elif row: q = row[0]
                    else: continue
                    if b == 0: S.force = h.L.table(15)      # the first of them lands
                    h.tap(int(q[1] + q[3] / 2), int(q[2] + q[4] / 2)); h.run(1500); h.trouble(); h.shot(); n += 1
                    if G.mode == 'choose':                # a hit that asks something: the one answer near, the other from afar
                        assert not G.lost, G.lost
                        press(h, -1 if at[0] == 1 else -2); chosen.add((t, at[0])); assert G.mode in ('act', 'told', 'last') and not S.choose, G.mode; h.shot()
                    if b < 3: did[t].add(me.last if me.last else G.mode + (G.plan and '+' or ''))
    assert all(len(v) > 1 or t in ('tide',) for t, v in did.items()) and len(did) == 10, did
    assert {t for t, _d in chosen} == {'harpoon', 'bone'}, chosen
    print('every blow: %d buttons pressed in the hands of ten trades' % n)


def who_comes():
    """five walk and four fight: each of them is asked for in turn, and those who stay do something at the camp"""
    if not KNOW['walk']: return
    fight = next(x.split('/')[0] for x in KNOW['fights'] if 'jory' in x and 'merrin' not in x)
    for size, plain in LOOKS:
        h = PC(BUILD, native=ALL); A = h.api; A.B.set.plain = plain; A.U.set_size(size); born(h, 2, trade='lamp'); T, L = A.T, A.L
        for n in JOIN + KNOW['walk']: T.join(n)
        rest = [n for n in T.D.party.values() if n != 'you']
        show(h, KNOW['hub'][0]); L.fight(fight); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
        assert L.screen == 'fire' and [n for n in rest if T.comes(n)] == rest[:3]
        for i, n in enumerate(rest + rest[::-1]):
            k = rest.index(n)
            press(h, k + 1); h.shot(); assert T.comes(n) and sum(bool(T.comes(m)) for m in rest) == 3, n
        came = set(T.comers().values())
        press(h, -1); assert A.screen() == 'fight', A.screen(); h.shot()
        assert {u.kind for u in A.G.S.units.values() if u.side == 1} == came, came
        A.set_screen('who'); A.H.refresh(True); h.run(1500); h.trouble(); h.shot()
        decide(h, random.Random(1)) if A.set_screen('fight') is None else None; assert A.screen() == 'read'
    print('who comes: %d to choose from, three taken, and the fight has the right ones' % len(rest))


def ends():
    """where a fight or a throw leads that bots seldom come to. test.txt says which: a page, what has happened, what is done there, and the page after it"""
    for row in KNOW['ends']:
        code, flags, what, want = row.split('/')
        h = PC(BUILD, native=ALL); A = h.api; born(h, 2); T, F, G = A.T, A.F, A.G
        for n in JOIN: T.join(n)
        T.S.level = 2
        for f in filter(None, flags.split(',')): k, v = f.split('='); A.B.S.flags[k] = int(v)
        show(h, code); show(h, code, len(list(A.B.laid.leaves.values()))); what, *n = what.split(':')
        if what == 'press':
            A.B.force = int(n[0]); press(h, -1)
            if A.L.screen == 'roll': press(h, -1); press(h, -1)
        else:
            press(h, -1); S = G.S; mine = [u for u in S.units.values() if u.side == 1]
            assert A.screen() == 'fight', code
            for i in range(4):
                if S.over: break
                if what in ('dead', 'left'): [F.leave(S, u, what) for u in S.units.values() if u.side == 2]
                elif what == 'lost': [F.leave(S, u, 'off') for u in mine]
                else:
                    t, u = S.units[int(n[0])], mine[i % 4]; t.c, t.r, u.acts = 3, 2, 2
                    line = next(l for l in F.lines(S, u, t).values() if l.n == int(n[1])); F.speak(S, u, t, line); S.round += 1
            assert S.over, (code, what)
            G.mode = 'over'; A.H.refresh(True); h.run(1500); h.trouble()
        assert A.B.S.at == want, (row, A.B.S.at); h.shot()
    if KNOW['ends']: print('ends: %d ways out of a page or a fight, each where it should be' % len(KNOW['ends']))


def road():
    """the short fights (he asked for them on 31 December 2026): one on every walk of two hours or more while there are any left, at an hour that
    comes neither before you set out nor after what is met next, none when most of you have had enough. Whatever was done on the page before
    is so when the fight begins. A net can be folded, a pipe can be corked, and a jar that gets away is water gone"""
    walks = met = 0
    for late in (False, True):
        for trade in TRADES[:4]:
            h = PC(BUILD, native=ALL); A = h.api; born(h, 2, 'coast', trade); T, B = A.T, A.B
            for n in JOIN: T.join(n)
            B.S.flags.jory_mask, B.S.flags.rd_first, T.S.level = 1, 1, 3 if late else 1
            if late: B.S.flags.know_line, B.S.flags.met_dogs, B.S.flags.met_tolls = 1, 1, 1
            for k in KNOW['full']: B.S.flags[k] = 1 if late or k != 'know_line' else 0
            T.S.seen = h.L.table_from({k: True for k in T.D.places}); at = [k for k in T.D.places if k not in ('town', 'light2', 'drop', 'resolve', 'haul', 'gully', 'newbottom', 'patience', 'cart')]
            got = []
            for i in range(26):
                to = at[(i + 1) % len(at)] if at[(i + 1) % len(at)] != T.S.at else at[i % len(at)]
                if T.leg(T.S.at, to) is None: continue
                T.S.water, T.S.day, T.S.hour = 60, 3 + i, (9, 21 - (T.leg(T.S.at, to)[0] if isinstance(T.leg(T.S.at, to), tuple) else T.leg(T.S.at, to)), 10)[i % 3]
                for n in T.D.party.values(): T.S.hp[n] = T.max(n)
                hurt = i > 5 and 'RH01' not in got
                if hurt: T.S.hp.you = 1
                out = T.S.hour; hours = T.leg(T.S.at, to)[0] if isinstance(T.leg(T.S.at, to), tuple) else T.leg(T.S.at, to)
                if not T.walk(to): continue
                walks += 1
                due = [B.S.at] + list(T.S.next.values())
                short = [c for c in due if c[:2] in ('RF', 'RH')]
                assert len(short) < 2, due
                full = any(c in ('RD08', 'FS70', 'R220', 'R230') for c in due)
                if short:
                    met += 1; got.append(short[0]); assert not full, due
                    assert out < T.S.meet <= T.S.hour, (out, T.S.meet, T.S.hour, due)
                    if short[0] == 'RF40': assert T.S.meet % 24 >= 19 or T.S.meet % 24 < 5, T.S.meet
                    if hurt: assert short[0] == 'RH01', short
                elif not full and hours >= 2 and i % 3 != 1: assert len(got) >= (8 if not late else 11), (i, due, got)      # nothing is left to meet
                T.S.next = h.L.table(); T.S.short = None
            assert len(got) == len(set(got)) == (11 if late else 8), got
    # how it begins
    for f in ROAD:
        for how in range(8):
            h = PC(BUILD, native=ALL); A = h.api; born(h, 2); [A.T.join(n) for n in JOIN]; A.B.S.flags.rf_how = how
            A.L.fight(f); A.H.refresh(True); h.run(1500); h.trouble(); S = A.G.S; us, them = [u for u in S.units.values() if u.side == 1], [u for u in S.units.values() if u.side == 2]
            spots = [(u.c, u.r) for u in S.units.values() if not u.gone]; assert len(spots) == len(set(spots)), (f, how, spots)
            if how == 1: assert all(u.stun for u in them), f
            if how == 2: assert all(u.splint == 2 for u in us), f
            if how == 4: assert len([u for u in them if u.gone]) == int(len(them) > 1), f
    def fight(f):
        h = PC(BUILD, native=ALL); A = h.api; born(h, 2); [A.T.join(n) for n in JOIN]; A.B.S.flags.rf_how = 0
        A.L.fight(f); return h, A, A.F, A.G.S, {u.kind: u for u in A.G.S.units.values()}
    h, A, F, S, by = fight('conger')
    by['hull'].c, by['hull'].r = 4, 2; F.their_turn(S); assert S.over == 'won' and by['conger'].gone == 'left', 'corked'
    h, A, F, S, by = fight('conger'); assert F.guard(S, by['conger']) == 17
    by['you'].c, by['you'].r = 3, 2; F.their_turn(S); assert by['conger'].has and F.guard(S, by['conger']) == 11, 'it has come out'
    h, A, F, S, by = fight('net'); net = by['net']; net.c, net.r = 3, 2; by['you'].c, by['you'].r, by['hedra'].c, by['hedra'].r = 2, 2, 4, 2
    for n in ('you', 'hedra'): F.speak(S, by[n], net, next(iter(F.lines(S, by[n], net).values())))
    assert S.over == 'won' and net.gone == 'left' and S.folded, 'folded'
    h, A, F, S, by = fight('net'); net = by['net']; by['you'].held = by['hedra'].held = net.id
    F.hurt(S, net, 1, by['jory'], 'blade'); assert (by['you'].held is None) != (by['hedra'].held is None), 'one hole, one of you'
    F.hurt(S, net, 999, by['jory'], 'blade'); assert by['you'].held is None and by['hedra'].held is None
    h, A, F, S, by = fight('jars'); A.T.S.water = 30; S.carried = 2; A.D.fights.jars.after(h.L.table_from({'over': 'won', 'carried': 2})); assert A.T.S.water == 18 and A.B.S.flags.jars_gone == 2
    print('road: %d walks and %d short fights on them, and how each of %d begins' % (walks, met, len(ROAD)))


def puts_down():
    for close in (False, True):
        h = PC(BUILD, native=ALL); born(h); h.api.T.join(JOIN[0]); brink(h); press(h, -1); A = h.api
        assert A.screen() == 'fight', A.screen()
        press(h, -1); h.run(1500)
        was = A.G.save()
        if close:
            h.G.on_leave(); h = PC(BUILD, native=ALL, store=h.store, start=h.now); A = h.api
            press(h, 1); assert A.L.screen == 'recap', A.L.screen; press(h, -1)
        else:
            A.set_screen('help'); A.H.refresh(True); h.run(1500); press(h, 2); assert A.screen() == 'title', A.screen(); press(h, 1)
            if A.L.screen == 'recap': press(h, -1)
        assert A.screen() == 'fight' and re.sub('time=[0-9]+', '', A.G.save()) == re.sub('time=[0-9]+', '', was), A.screen()
        A.set_screen('help'); A.H.refresh(True); h.run(1500); press(h, 1); press(h, 1); assert A.screen() == 'read' and A.B.S.at == KNOW['fight'][1], (A.screen(), A.B.S.at)
    # a save that was made by 0.1.0, on what was then its last page
    h = PC(BUILD, native=ALL); A = h.api; A.begin(); B = A.B; B.S.name, B.S.mark, B.S.ink = 'Kit', 'spoon', ''; B.S.at = '0B05'; B.save()
    h = PC(BUILD, native=ALL, store=h.store); press(h, 1); assert h.api.B.S.at == '0B05'; h.shot(); press(h, -1); assert h.api.B.S.at == '1A01'
    print('fights put down and picked up, and an old save goes on')


def ahead():
    """how many pages have to wait for the card, when somebody plays on from page to page and reads for three seconds"""
    turns = waited = files = 0
    for seed in range(8):
        h = PC(BUILD, native=ALL); born(h); A = h.api; rnd = random.Random(seed)
        for _ in range(260):
            if A.screen() in ('title', 'tellings', 'sure'): A.to('read'); A.H.refresh(True); h.run(3000)      # nobody begins again here
            at = A.B.S.at if A.B.S else ''; l = list(A.U.hits.values())
            if not l: break
            h.wholes.clear(); r = rnd.choice(l[-3:]); h.tap(int(r[1] + r[3] // 2), int(r[2] + r[4] // 2)); h.run(200)
            if A.screen() == 'read' and A.B.S.at != at:
                w = [n for n in h.wholes if n[0] in 'ps']; turns += 1; files += len(w); waited += bool(w)
            h.run(3000)
    assert turns > 100 and waited < turns / 3, (turns, waited)      # the same 39 in 127 as in 0.4.8, walked the same way
    print('played on from page to page: %d turns, %d had to wait for the card, for %d files in all' % (turns, waited, files))


def said():
    h = PC(BUILD, native=ALL); born(h); h.api.T.join(JOIN[0]); brink(h); press(h, -1); press(h, -1); h.run(1500)
    assert h.api.screen() == 'fight'; all_is_said(h)


def wild(n, seed):
    rnd = random.Random(seed); h = PC(BUILD, native=ALL); born(h, 1 + seed % 3, PEOPLE[seed % 6], TRADES[(seed * 3 + 2) % 10])
    been = set()
    for i in range(n):
        l = list(h.api.U.hits.values())
        x, y = rnd.randint(0, 479), rnd.randint(0, 799)
        if l and rnd.random() < .85: r = rnd.choice(l); x, y = min(479, max(0, int(r[1] + rnd.random() * r[3]))), min(799, int(r[2] + rnd.random() * r[4]))
        h.answer(rnd.choice(['', SAID, '===', 'tab\tand|{pipe}', 'x' * 80, 'é']))
        k = rnd.random()
        if k < .92: h.tap(x, y, rnd.choice((50, 300, 600, 1500)))
        elif k < .97: h.key('back')
        else: h.swipe(rnd.choice((1, -1)))
        h.trouble(); been.add(h.api.screen() + ':' + (h.api.L.screen if h.api.screen() == 'read' else ''))
        if i % 20 == 0: h.shot()
        if h.api.screen() in ('title', 'report', 'settings') and rnd.random() < .7: h.api.to('title'); h.api.H.refresh(True); h.run(1500); press(h, 1)
    print('wild finger: %d moves, %d screens, %d commands at most, %d pictures at most, save %s bytes, page %s' % (n, len(been), h.most_ops, h.most, h.api.B.save_size, h.api.B.S.at))
    assert h.most <= 6


def slow(n):
    for busy, lose in ((200, True), (450, False), (900, True)):
        rnd = random.Random(busy); h = PC(BUILD, busy=busy, lose=lose, native=ALL); born(h); h.run(4000); blind = stale = acted = 0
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


# in pieces, each in a process of its own: what one of them has held is given back before the next begins (0.10.0 ran out of memory here)
FIRST = 'parish choosing thirsty who_does_what mouths dressed poses figures friends bareheaded yard by_the_hour asking every_blow three_tellings who_comes ends road puts_down ahead fetched said begins joining changes explained places room'
LOOKED = 'crowd', 'every_page', 'every_screen'
if __name__ == '__main__':
    q, t = 'quick' in sys.argv, time.time()
    if 'only' in sys.argv:                      # python3 tests/shelf_test.py only crowd every_page [look 0, 1 or 2]
        names = sys.argv[sys.argv.index('only') + 1:]
        one = names[-1] in '012'
        if one: LOOKS = (LOOKS[int(names.pop())],)
        for n in names:
            if n in LOOKED and not one:         # all three looks in one process fill the memory, and it is killed without a word
                import subprocess
                for l in '012':
                    if subprocess.run([sys.executable, __file__] + ['quick'] * q + ['only', n, l]).returncode: sys.exit('failed: %s %s' % (n, l))
                continue
            if n == 'tellings': tellings(24 if q else 150, 1 if q else 4, 8 if q else 30)
            elif n == 'wild':
                for s in range(1 if q else 4): wild(300 if q else 1000, s)
            elif n == 'slow': slow(80 if q else 200)
            else: globals()[n]()
        sys.exit()
    import subprocess
    for part in [FIRST.split()] + [[n, l] for l in '012' for n in LOOKED] + [['tellings'], ['wild', 'slow']]:
        if subprocess.run([sys.executable, __file__] + ['quick'] * q + ['only'] + part).returncode: sys.exit('failed: ' + ' '.join(part))
    # and once more with letters as wide as the widest lines on the reader (pc.WIDER): a word lay under the mask on 0B02
    for part in ['choosing thirsty mouths dressed who_comes said changes joining places'.split()] + [[n, '0'] for n in LOOKED]:
        if subprocess.run([sys.executable, __file__] + ['quick'] * q + ['only'] + part, env=dict(os.environ, WIDER='1.04')).returncode: sys.exit('failed with wider letters: ' + ' '.join(part))
    print('all passed in %d s' % (time.time() - t))
