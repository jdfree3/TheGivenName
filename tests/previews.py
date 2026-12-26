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
    A.open('home'); see(False)
    A.hour('n'); A.open('look'); see(False)
    q = [q for q in A.U.hits.values() if q[4] == 60]; h.tap(200, q[0][2] + 30)
    S = A.G.S; A.G.tgt = 6; A.G.say = None; A.G.changed(); see(False)          # the dotted line and its arrow
    o[-1] = (h.tap(90, 610), h.shot())[1]; A.G.plan = None              # a walk, shown before it is taken
    A.G.sel = 2; S.units[2].hp, S.units[2].swell = 13, 4; A.G.tgt = 6; A.G.say = A.F.KIND.tam.about; A.F.flame(S, 3, 1, S.units[3]); A.G.changed(); see(False)
    A.hour('d'); A.G.sel = 3; S.units[3].hp, S.units[3].swell = 12, 6; A.G.say = None; A.G.changed(); see(False)
    h.hold(90, 610); o.append(h.shot()); A.G.S = None                 # what a skill does
    for hour, at in (('n', '1'), ('d', '5')):
        A.hour(hour); A.open('talk'); A.SAY.at = at; see(False)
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
