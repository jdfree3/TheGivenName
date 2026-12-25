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
    A.intro('low'); A.H.refresh(True); h.run(1500); press(h, -1)
    S = A.G.S; A.G.sel = 3; A.G.say = A.F.KIND.tallow.about; A.F.flame(S, 3, 1, S.units[3]); S.units[4].c, S.units[4].r = 3, 1; S.units[5].c, S.units[5].r = 4, 0; A.G.changed(); see(False)
    h.hold(250, 589); o.append(h.shot())                       # what a skill does
    A.G.back(); A.G.sel = 2; A.G.say = A.F.KIND.tam.about; A.G.changed(); see(False); h.hold(90, 589); o.append(h.shot())
    A.G.back(); A.G.changed(); A.H.refresh(True); h.run(1500)
    x, y = A.G.centre(3, 2); h.hold(int(x), int(y) + 46 - 20); o.append(h.shot())
    A.G.S = None
    T.begin(2); A.K.clock()
    for l in ('walking', 'party', 'odds'): T.learn(l)
    T.S.at = 'wreck'; A.K.go('WR03'); A.L.to('roll', h.L.table(c=A.K.page().choices[1], n=1, got=14)); see()
    T.S.hour = 18; T.S.water = 9; T.S.at = 'gate'; A.L.read(); A.K.go('CA01'); see()
    save('lab', o, 4)


def given():
    h = PC(str(ROOT / 'apps/given/build'))
    B = h.api.B
    o = [h.shot()]
    press(h, 1); o.append(h.shot())
    B.go('0B02'); h.api.H.refresh(True); h.run(1500)
    h.stroke(circ(165, 335, 40, .85)); h.stroke(circ(165, 335, 18, 1)); press(h, 4); h.stroke([(292, 210), (300, 250), (290, 300), (300, 350)])
    o.append(h.shot())
    B.S.mark = 'snail'
    B.go('0B04'); h.api.M.leave(); h.api.H.refresh(True); h.run(1500); o.append(h.shot())
    save('given', o, 4)


for a in sys.argv[1:] or ('lab', 'given'):
    globals()[a]()
