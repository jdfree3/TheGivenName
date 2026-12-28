"""Preview pictures for the two apps: only screens that are safe to see (docs/mockups, or the Lab)."""
import json, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pc import *
ROOT = Path(__file__).resolve().parent.parent
circ = lambda cx, cy, r, a=1, n=30: [(cx + r * math.cos(t * 2 * math.pi / n), cy + r * math.sin(t * 2 * math.pi / n)) for t in range(int(n * a) + 1)]


def save(app, ims, cols):
    m = json.loads((ROOT / 'apps' / app / 'app/manifest.json').read_text())
    icon = Image.open(ROOT / 'apps' / app / 'app/icon.png').convert('L')
    w, h = ims[0].size
    r = (len(ims) + cols - 1) // cols
    s = Image.new('L', (cols * (w + 20) + 20, r * (h + 20) + 150), 255)
    s.paste(icon, (24, 24))
    d = ImageDraw.Draw(s)
    f = ImageFont.truetype(SERIF, 34)
    d.text((144, 50), '%s %s' % (m['display_name'], m['version']), fill=0, font=f)
    for i, im in enumerate(ims):
        s.paste(im, (20 + i % cols * (w + 20), 140 + i // cols * (h + 20)))
    p = ROOT / 'apps' / app / ('%s %s preview.png' % (m['display_name'], m['version']))
    for old in p.parent.glob('* preview.png'):
        old.unlink()
    s.save(p)
    print(p.name, s.size)


def lab():
    h = PC(str(ROOT / 'apps/lab/build'), native=('hex', 'base64', 'zlib'), start=103000)
    A, T = h.api, h.api.T
    o = []
    def see(day=True):
        if day: A.day()
        A.H.refresh(True); h.run(1500); h.trouble(); o.append(h.shot())
    H = A.HALL(); G = A.G
    def fight(where, hour, friends=1, **kw):
        H.fight, H.friends, H.depth = where, friends, 2
        for k, v in kw.items(): H[k] = v
        A.hour(hour); A.hall_go(); return G.S
    def say(word):
        G.mode = 'more'; G.list_of = None; A.H.refresh(True); h.run(1500)
        q = min((q for q in A.U.hits.values() if q[3] == 480 and q[2] > 480), key=lambda q: q[2]); h.answer(word); h.tap(200, int(q[2] + q[4] / 2))
    def did(name, t, die=None):                  # a skill, with the die laid down first, and what is said of it
        S.units[1].acts, S.units[1].breath = 2, 9; A.F.take_log(S)
        if die: S.force = h.L.table(die)
        assert A.F.act(S, S.units[1], name, t), name
        l = h.L.table()
        if S.roll and die: l[1] = A.W.roll(S.roll); l[2] = A.W.twist(S, S.roll) or None
        G.finish(l, S.roll if die else None); see(False)
    def near(l):                                 # the foes, where they are wanted, and nobody of yours in the way
        for u in S.units.values():
            if u.side == 1 and u.id != 1: u.c, u.r = 0, u.id
        f = [u for u in S.units.values() if u.side == 2]
        for u, (c, r) in zip(f, l): u.c, u.r = c, r
        G.sel, G.tgt, G.say = 1, f[0].id, None; G.changed(); return f
    def asked(name, t, die, answer):             # a hit that asks something: the question, and then what came of the answer
        S.units[1].acts = 2; S.force = h.L.table(die); G.mode, G.say, G.plan = 'act', None, None; G.changed(); A.H.refresh(True); h.run(1500)
        h.tap(90, 610); assert G.mode == 'choose', (G.mode, G.say); o.append(h.shot()); press(h, answer); o.append(h.shot())
    def place(l): S.units[1].c, S.units[1].r = 1, 2; return near(l)
    A.open('home'); see(False)
    H.trade, H.way, H.level, H.people = 'harpoon', 'line', 3, 'selk'; S = fight('slip', 'n'); f = place([(3, 2), (3, 3), (5, 1), (4, 0)]); see(False)
    asked('throw', f[0], 14, -1); f = place([(3, 2), (3, 3), (5, 1), (4, 0)]); f[0].hp = f[0].max; asked('throw', f[0], 14, -2)
    H.trade, H.way, H.people = 'bone', 'ox', 'coast'; S = fight('slip', 'd'); f = place([(2, 2), (3, 3), (5, 1), (4, 0)]); asked('crack', f[0], 14, -2)
    H.trade, H.way = 'pilot', 'press'; S = fight('slip', 'd'); f = place([(2, 2), (3, 3), (5, 1), (4, 0)]); S.next = 17; see(False)
    A.Rd.open(h.L.table(skill='hook', u=S.units[1])); G.was, G.mode = 'act', 'read'; see(False); G.mode = 'act'
    H.trade, H.way = 'tide', 'neap'; S = fight('slip', 'n'); f = place([(3, 2), (3, 3), (5, 1), (4, 0)]); see(False)
    H.trade, H.way = 'lamp', 'keeper'; S = fight('slip', 'n'); f = place([(3, 2), (3, 3), (5, 1), (4, 0)]); did('lamp', f[0], 13)
    G.sure = True; G.end_turn(); see(False)
    G.mode = 'act'
    A.C.usual()
    o = [o[0]]; H.leaf = None; H.fight = 'awning'; A.open('hall2'); see(False)      # the newest five, and the page they are on
    H.trade, H.way, H.level, H.people = 'lead', 'seawall', 3, 'coast'
    S = fight('awning', 'd'); A.Bo.peg(S, S.units[1]); G.tgt = next(u.id for u in S.units.values() if u.kind == 'corner' and u.has); G.changed(); see(False)
    fight('sleepers', 'n'); see(False); fight('lost', 'd'); see(False)
    S = fight('bath', 'n'); f = [u for u in S.units.values() if u.kind == 'p_lend'][0]; S.units[1].c, S.units[1].r = 1, 1; G.tgt = f.id; G.changed(); see(False)
    fight('tin', 'd'); see(False); G.sure = True; G.end_turn(); see(False)
    A.C.usual()
    save('lab', o, 4)


def given():
    h = PC(str(ROOT / 'apps/given/build'))
    B = h.api.B
    o = [h.shot()]
    def at(code): B.go(code); h.api.H.refresh(True); h.run(1500); h.trouble(); o.append(h.shot())
    press(h, 1); o.append(h.shot())
    B.S.name = 'Wyn'; B.S.prop = 2
    B.go('0B02'); h.api.H.refresh(True); h.run(1500)
    h.stroke(circ(165, 335, 40, .85)); h.stroke(circ(165, 335, 18, 1)); press(h, 4); h.stroke([(292, 210), (300, 250), (290, 300), (300, 350)])
    o.append(h.shot())
    B.S.mark = 'snail'
    A = h.api
    F = B.S.flags
    last = None
    for t in ('harpoon', 'pilot', 'tide'):       # the class page, for three of them
        if last: F['t_' + last] = None
        F['t_' + t] = 1; last = t; B.S.at = '1A04'; B.forget(); A.H.refresh(True); h.run(1500); o.append(h.shot())
    F.t_tide, F.t_harpoon = None, 1; B.S.at = '1A06'; B.forget(); A.H.refresh(True); h.run(1500); o.append(h.shot())
    at('HO01')                                   # he has read this one, and sent a photo of it
    import shelf_test as s                       # and what is asked when somebody joins, with people he has met
    o = o[:4] + [o[-1]]; h = s.PC(s.BUILD, native=s.ALL); A = h.api; s.born(h, 2, 'coast', 'bell')
    for q in s.JOIN: A.T.join(q)
    s.show(h, s.KNOW['hub'][0])
    def see(name, n): A.L.to(name, h.L.table(n=n)); A.set_screen('read'); A.H.refresh(True); h.run(1500); h.trouble(); o.append(h.shot())
    see('joins', next(k for k in A.T.D.party.values() if k != 'you')); s.press(h, 1); h.tap(330, 252); o.append(h.shot()); s.press(h, -1); o.append(h.shot())
    A.T.rise(2); see('way', s.JOIN[1]); h.tap(200, 100); o[-1] = h.shot()
    A.L.to('stats', h.L.table(n=s.JOIN[0])); A.H.refresh(True); h.run(1500); h.trouble(); o[3] = h.shot()      # what the five are like
    save('given', o[:3] + o[4:], 4)              # HO01 as it reads now, where the stats page was in 0.7.1


for a in sys.argv[1:] or ('lab', 'given'):
    globals()[a]()
