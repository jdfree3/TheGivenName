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
    A.open('home'); see(False)
    H.fight = 'lend'; A.open('hall2'); see(False); A.fire(); see(False); A.FIRE.at = 'tuck'; A.open('speak'); see(False)
    S = fight('shift', 'n'); p = [u for u in S.units.values() if u.kind == 'porter']; p[1].c, p[1].r, p[1].knows = 1, 0, True; A.F.their_turn(S); G.tgt = p[1].id; G.say = None; G.changed(); see(False)
    S = fight('lend', 'd'); A.Bo.peg(S, S.units[1]); A.Bo.peg(S, S.units[2]); S.units[1].c, S.units[1].r = 3, 1; G.tgt = next(u.id for u in S.units.values() if u.has); G.say = None; G.changed(); see(False)
    S = fight('fund', 'n'); t = next(u for u in S.units.values() if u.kind == 'treasurer'); A.F.hurt(S, t, 14, S.units[1]); G.tgt = t.id; G.say = None; G.changed(); see(False)
    S = fight('guests', 'd'); G.sel = 2; S.units[2].c, S.units[2].r = 2, 0; G.tgt = next(u.id for u in S.units.values() if u.kind == 'guest'); G.say = None; G.changed(); see(False)
    A.G.S = None; A.open('home'); A.open('big'); see(False); A.ANS.full = None
    S = fight('slip', 'd', 1); G.steps = True
    for _ in range(2): G.sure = True; G.end_turn(); G.steps = _ == 0; G.step = G.step if _ == 0 else None; see(False); G.step, G.mode, G.events = None, 'act', None
    G.sure, G.steps = True, True; G.end_turn(); see(False); G.steps = False
    save('lab', o, 4)


def given():
    h = PC(str(ROOT / 'apps/given/build'))
    B = h.api.B
    o = [h.shot()]
    def at(code): B.go(code); h.api.H.refresh(True); h.run(1500); h.trouble(); o.append(h.shot())
    press(h, 1); o.append(h.shot())
    B.S.name = 'Wyn'; at('0A08'); at('0A15'); B.S.prop = 2; at('0B01')
    B.go('0B02'); h.api.H.refresh(True); h.run(1500)
    h.stroke(circ(165, 335, 40, .85)); h.stroke(circ(165, 335, 18, 1)); press(h, 4); h.stroke([(292, 210), (300, 250), (290, 300), (300, 350)])
    o.append(h.shot())
    B.S.mark = 'snail'
    B.go('0B04'); h.api.M.leave(); h.api.H.refresh(True); h.run(1500); o.append(h.shot())
    h.api.to('settings'); h.api.H.refresh(True); h.run(1500); o.append(h.shot())
    save('given', o, 4)


for a in sys.argv[1:] or ('lab', 'given'):
    globals()[a]()
