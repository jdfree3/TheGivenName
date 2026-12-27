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
    A.open('home'); see(False)
    H.trade, H.way, H.level, H.people = 'rain', 'rod', 6, 'selk'; A.open('hall'); see(False)
    S = fight('slip', 'n'); S.units[1].c, S.units[1].r = 1, 2; f = near([(3, 2), (4, 2), (3, 3), (3, 1)]); see(False)
    did('spark', f[0], 20); did('squall', None)
    H.trade, H.way, H.people = 'fist', 'crane', 'oak'; S = fight('low', 'd', 2); S.units[1].c, S.units[1].r = 2, 2; f = near([(5, 0), (3, 2), (2, 1), (4, 3), (5, 2)]); G.tgt = f[1].id; see(False)
    did('heave', f[1], 12); did('fist', f[2], 1); did('comeon', None)
    G.sure = True; G.end_turn(); see(False)
    G.mode = 'act'; A.set_screen('fight') if A.set_screen else None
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
    F = B.S.flags; F.t_rain = 1; B.go('1A04'); A.H.refresh(True); h.run(1500); o.append(h.shot())
    F.t_rain, F.t_fist = None, 1; B.forget(); A.H.refresh(True); h.run(1500); o.append(h.shot())
    B.go('0A03'); A.H.refresh(True); h.run(1500)
    c = next(q for q in B.page().choices.values() if q.check); A.check(c, 3, 20); A.H.refresh(True); h.run(1500); o.append(h.shot())
    A.check(c, 3, 1); A.H.refresh(True); h.run(1500); o.append(h.shot())
    A.to('tellings'); A.H.refresh(True); h.run(1500); o.append(h.shot())
    save('given', o, 4)


for a in sys.argv[1:] or ('lab', 'given'):
    globals()[a]()
