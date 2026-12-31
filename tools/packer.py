"""Packs pictures, figures and letters for the reader. Used by apps/*/prebuild.py.

Pictures go into p00.txt, p01.txt and so on: records of one length, 120 to a file, so that no file passes
30 KB. A record is five hex digits (its number) and 240 of data. Letters go into f<size>.txt, one a line.
"""
import os, base64, collections, re, struct, subprocess, sys, zlib
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOP = ROOT / 'sealed/workshop'
PAY, PER = 240, 480                              # 118 KB a file: a package holds 128 files at most, and the reader seeks
STRIDE = PAY + 6


def kept(raw):
    """a data file as it will be in the package. When nine lines in ten are of one length the packer (xtpack.py) takes the file for
    records, and leaves out every line that is not of that length, an empty one, and one that begins with #, quizzes or puzzle"""
    lines = [l.rstrip(b'\r') for l in raw.split(b'\n')]
    if lines[-1] == b'':
        lines.pop()
    body = [l for l in lines if l and l[:1] != b'#' and not l.lower().startswith((b'quizzes', b'puzzle'))]
    size = collections.Counter(len(l.decode('utf-8', 'surrogateescape')) for l in body).most_common(1)
    if size and size[0][1] >= .9 * len(body):
        lines = [l for l in body if len(l.decode('utf-8', 'surrogateescape')) == size[0][0]]
    return b'\n'.join(lines) + b'\n'


def whole(build):
    """the last thing a prebuild does: nothing we wrote may be left out of the package"""
    for p in sorted((Path(build) / 'data').iterdir()):
        if kept(p.read_bytes()) != p.read_bytes():
            sys.exit('refused: the packer would leave lines out of ' + p.name)


def met(want, scenes):
    """pictures in the order in which the story comes to them, so that the next one is likely to be in the same file"""
    at = {}
    for s in scenes.values():
        for p in s['pages'].values():
            at.setdefault(p['plate'], len(at))
    return sorted(want, key=lambda n: (at.get(n, -1), n))


def shop():
    if not SHOP.exists():
        subprocess.run([sys.executable, str(ROOT / 'tools/workshop.py'), 'open'], check=True)
    return SHOP


def pic(name):
    """a finished picture as an array, 1 is white"""
    return (np.array(Image.open(shop() / 'img' / (name + '.png')).convert('L')) > 127).astype(np.uint8)


def bmp(a):
    """1 bit BMP, bottom row first, 0 black and 1 white: the kind the reader takes"""
    h, w = a.shape
    row = (w + 31) // 32 * 4
    pad = np.ones((h, row * 8), np.uint8)
    pad[:, :w] = a
    pix = np.packbits(pad[::-1], axis=1).tobytes()
    return (b'BM' + struct.pack('<IIIIiiHHIIiiII', 62 + len(pix), 0, 62, 40, w, h, 1, 1, 0, len(pix), 2835, 2835, 2, 0)
            + bytes([0, 0, 0, 0, 255, 255, 255, 0]) + pix)


def figure(a, m):
    """a masked figure as rows of 24 bit groups, mask then colour"""
    h, w = a.shape
    g = (w + 23) // 24
    A, M = np.zeros((h, g * 24), np.uint8), np.zeros((h, g * 24), np.uint8)
    M[:, :w] = m
    A[:, :w] = a & m
    mb, ab = np.packbits(M, axis=1).reshape(h, g, 3), np.packbits(A, axis=1).reshape(h, g, 3)
    return np.stack([mb, ab], axis=2).tobytes()


def index(parts):
    """entries with ; between them, in lines the reader will take"""
    out, cur = [], ''
    for p in parts:
        if len(cur) + len(p) > 380:
            out.append(cur)
            cur = ''
        cur += p + ';'
    return '\n'.join(out + [cur]) + '\n'


# Opening a file of 118 KB takes the reader 77 ms, and what is read from it after that next to nothing (Given Lab 0.6.5). So
# what is wanted together lies together: the bone under a fight by day, the same after dark, what every fight has, the foes, the
# ground, and the bone of a page. Each group begins a file of its own. Everything else follows in the order it was given
UNDER = 'head who skl pty slab ptop stop pty1 pty2'.split()
PAGE = 'foot1 foot2 foot3 mid hea0 hea1 hea2 rtop0 rtop1 rmid rbot0 rbot1 wbot talk wide deep'.split()


def group(name, ours):
    if name[0] in 'dn' and name[1:] in UNDER:
        return 'dn'.index(name[0]), UNDER.index(name[1:])
    if name[0] in 'dn' and name[1:] in PAGE:
        return 6 + 'dn'.index(name[0]), PAGE.index(name[1:])
    if re.fullmatch(r'[dn]slab\w+', name):
        return 'dn'.index(name[0]), 99
    y = re.fullmatch(r'y(\w)\dr?', name)               # the player, a people to a file. And whoever walks with them, one after another
    if y:
        return (20 + int(y[1]), 0) if y[1].isdigit() else (30, ord(y[1]))
    f = re.fullmatch(r'f(\d\d)[bcd]?r?', name)
    if f:
        return (2, 1) if int(f[1]) in ours else (3, 0)
    if re.fullmatch(r'base\w+|small[wb]|bank|gnext|t[wn]\d.*|sw\d.*|mk\w+|wn\w+', name) or name[0] == 'i' and not name.startswith('init'):
        return 2, 0
    if re.fullmatch(r'g\d{3}', name):
        return 4, 0
    if re.fullmatch(r'w\d\d|stair\d', name):
        return 5, 0
    return 8, 0


class Pack:
    def __init__(self, build, ours=()):
        self.out = Path(build) / 'data'
        self.out.mkdir(exist_ok=True)
        self.ours, self.idx = ours, []            # ours: the figures who are on your side

    def add(self, name, data, w, h, ox=0, oy=0):
        assert name.isalnum(), name
        whole = data + bytes(-len(data) % (PAY * 3 // 4))
        t = base64.b64encode(whole).decode()    # 180 bytes a record; the host unpacks it (docs/device-results.md)
        self.idx.append((name, [t[i:i + PAY] for i in range(0, len(t), PAY)], (len(data), w, h, ox, oy)))

    def picture(self, name, a):
        self.add(name, bmp(a), a.shape[1], a.shape[0])

    def figure(self, name, a, m):
        """cut to what it covers; the offsets keep its place in the frame it was drawn in"""
        ys, xs = np.where(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        self.add(name, figure(a[y0:y1, x0:x1], m[y0:y1, x0:x1]), (x1 - x0 + 23) // 24, y1 - y0, x0, y0)

    def write(self, build):
        recs, idx, starts, last = [], [], [0], None
        for name, r, rest in sorted(self.idx, key=lambda q: group(q[0], self.ours)):
            g = group(name, self.ours)[0]
            if g != last and recs or len(recs) - starts[-1] + len(r) > PER:       # no picture lies in two files
                starts.append(len(recs))
            last = g
            idx.append('%s=%d,%d,%s' % (name, len(recs), len(r), ','.join(map(str, rest))))
            recs += r
        for k, (a, b) in enumerate(zip(starts, starts[1:] + [len(recs)])):
            (self.out / ('p%02d.txt' % k)).write_text(''.join('%05x%s\n' % (a + i, r) for i, r in enumerate(recs[a:b])))
        # the first record of every file, up to a line with =; then name = first record, records, bytes, width (figures: groups of 24), height, offsets.
        # Read by engine/pics.lua
        (self.out / 'ixp.txt').write_text('%d\n' % STRIDE + index(map(str, starts)) + '=\n' + index(idx))
        return len(recs)


LATIN = ''.join(chr(c) for c in range(33, 127)) + '\u2018\u2019\u201c\u201d'
ACCENTS = ''.join(chr(c) for c in range(0xC0, 0x100) if c not in (0xD7, 0xF7))


def letters(build, size, chars, font='alm.ttf'):
    """one line a letter: code, advance in 16ths, left, top (from the baseline), groups, rows, hex"""
    f = ImageFont.truetype(str(shop() / 'fonts' / font), size)
    f4 = ImageFont.truetype(str(shop() / 'fonts' / font), size * 16)
    lines, base = [], size + size // 4
    for ch in ' ' + chars:
        a16 = round(f4.getlength(ch))
        if ch == ' ':
            lines.append('32\t%d\t0\t0\t0\t0\t' % a16)
            continue
        # draw at four times the size, then threshold: truer thin strokes than hinting at size
        big = ImageFont.truetype(str(shop() / 'fonts' / font), size * 4)
        im = Image.new('L', (size * 12, size * 8), 0)
        ImageDraw.Draw(im).text((size * 4, base * 4), ch, fill=255, font=big, anchor='ls')
        a = np.array(im.resize((size * 3, size * 2), Image.BOX)) > 118
        ys, xs = np.where(a)
        if not len(ys):
            continue
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        cut = a[y0:y1, x0:x1]
        g = (cut.shape[1] + 23) // 24
        full = np.zeros((cut.shape[0], g * 24), np.uint8)
        full[:, :cut.shape[1]] = cut
        left, top = int(x0) - size, int(y0) - base
        line = '%d\t%d\t%d\t%d\t%d\t%d\t%s' % (ord(ch), a16, left, top, g, cut.shape[0], np.packbits(full, axis=1).tobytes().hex())
        assert len(line) < 500, (ch, size, len(line))
        lines.append(line)
    body = '\n'.join(lines) + '\n'
    assert len(body) <= 30720, (size, len(body))
    (Path(build) / 'data' / ('f%d.txt' % size)).write_text(body)
    return len(body)


def engine(build):
    for p in sorted((ROOT / 'engine').glob('*.lua')):
        (Path(build) / 'src' / p.name).write_text(p.read_text())


def b64(data): return base64.b64encode(data).decode()
def deflate(data): return zlib.compress(data, 9)


def bends(build, who, marks=()):
    """maps from the front view to each tilt, the rim as distances round a middle, and ready made marks"""
    import json, math
    out = ['-- made by tools/packer.py', 'return {']
    for name in who:
        d = json.loads((shop() / 'out/d' / (name + '.json')).read_text())
        for tilt in ('level', 'up', 'down'):
            out.append("%s%s = '%s'," % (name, tilt, ','.join(str(round(v * 10)) for v in d[tilt])))
        r = d['rim']
        pts = list(zip(r[0::2], r[1::2]))
        cx, cy = round(sum(p[0] for p in pts) / len(pts)), round((min(p[1] for p in pts) + max(p[1] for p in pts)) / 2)
        dist = []
        for i in range(72):
            a = 2 * math.pi * i / 72
            ux, uy = math.cos(a), math.sin(a)
            best = 0
            for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                ex, ey = x1 - x0, y1 - y0
                den = ux * ey - uy * ex
                if abs(den) < 1e-9:
                    continue
                t = ((x0 - cx) * ey - (y0 - cy) * ex) / den
                s = ((x0 - cx) * uy - (y0 - cy) * ux) / den
                if t > 0 and -1e-6 <= s <= 1 + 1e-6:
                    best = max(best, t)
            dist.append(int(best))
        assert min(dist) > 60, dist
        out.append("%srim = '%s'," % (name, ','.join(map(str, [cx, cy] + dist))))
    dig = '0123456789abcdefghijklmnopqrstuvwxyz'
    enc = lambda v: dig[v // 36] + dig[v % 36]
    out.append('marks = {')
    for m in marks:
        out.append("'%s'," % '.'.join(str(w + 1) + ''.join(enc(int(x)) + enc(int(y)) for x, y in p) for w, p in m))
    out.append('} }')
    (Path(build) / 'src/bend.lua').write_text('\n'.join(out) + '\n')


def ready_marks():
    src = (shop() / 'canvas/ink.py').read_text()
    a, b = src.index('def presets():'), src.index('def rnd(')
    env = {}
    exec('import math\n' + src[a:b], env)
    return env['presets']()


def fight_art(pk, both, one):
    """the slab, the ground tiles (g<kind><shape>), and the figures: f05 faces left, f05r faces right"""
    pk.picture('slab', pic('isboard'))
    for k in sorted(set(both) | set(one)):
        if not (shop() / 'img' / ('is_l%02da.png' % k)).exists():
            pk.figure('f%02d' % k, pic('sp%02da' % k), pic('sp%02dm' % k))
            continue
        for way in ('', 'b', 'c', 'd'):                   # f12b and f12c: the second and the third of a kind, who do not stand as the first does
            for side, r in (('l', ''), ('r', 'r'))[:2 if k in both else 1]:
                n = 'is_%s%02d%s' % (side, k, way)
                if way == '' or (shop() / 'img' / (n + 'a.png')).exists():
                    pk.figure('f%02d%s%s' % (k, way, r), pic(n + 'a'), pic(n + 'm'))
    for n in ('basew', 'baseb', 'baseg', 'basewbig', 'basebbig', 'diew', 'dieb'):
        pk.figure(n.replace('die', 'small'), pic('is_%sa' % n), pic('is_%sm' % n))
    pk.figure('bank', pic('is_banka'), pic('is_bankm'))
    for kind in range(4):
        for shape in range(16):
            a, m = pic('is%d%02da' % (kind, shape)), pic('is%d%02dm' % (kind, shape))
            pk.figure('g%d%02d' % (kind, shape), a, m)


def boards(pk, shapes=()):
    """buildings (w<which neighbors are building too>), and boards with squares left out: plain, by day and after dark"""
    for n in range(16):
        pk.figure('w%02d' % n, pic('is_w%02da' % n), pic('is_w%02dm' % n))
    for s in shapes:
        pk.picture('slab' + s, pic('isboard_' + s))
        for h in 'dn':
            pk.picture(h + 'slab' + s, pic('lk_%sslab_%s' % (h, s)))


STRIPS = ('head hea0 hea1 hea2 slab who skl pty pty1 pty2 ptop stop mid foot1 foot2 foot3 talk wide wbot rtop0 rtop1 rmid rbot0 rbot1 deep').split()


def look_art(pk, faces=(), small=None):
    """the bone look, by day (d) and after dark (n): strips as wide as the page, and small pieces to stamp on them.
    faces: who can be talked to; small: whose masks stand under a fight (the same people, unless it says otherwise)"""
    for h in 'dn':
        for s in STRIPS:
            a = pic('lk_%s%s' % (h, s))
            assert a.shape[1] == 480, s
            pk.picture(h + s, a)
    def piece(name, src):
        a, m = pic(src + 'a'), pic(src + 'm')
        if a.shape[1] <= 96:
            return pk.figure(name, a, m)
        for i in range(0, a.shape[1], 96):          # the reader stamps four groups at a time
            pk.figure(name + str(i // 96), a[:, i:i + 96], m[:, i:i + 96])
    for p in sorted((shop() / 'img').glob('lk_i_*a.png')):
        n = p.name[5:-5]
        piece('i' + n, 'lk_i_' + n)
    for i in range(1, 7):
        for g in ('', 'g'):
            if i < 6:
                piece('tw%d%s' % (i, g), 'lk_t_%d%s' % (i, g))
            pk.figure('sw%d%s' % (i, g), pic('lk_s_%d%sa' % (i, g)), pic('lk_s_%d%sm' % (i, g)))
    a = m = None                                        # tn2 to tn5: that many strokes in one piece, which is quicker
    for i in range(1, 6):
        x, y = pic('lk_t_%da' % i), pic('lk_t_%dm' % i)
        a, m = (x, y) if a is None else (np.where(y, x, a), m | y)
        if i > 1:
            pk.figure('tn%d' % i, a, m)
    for f in faces if small is None else small:
        piece('mk' + f, 'lk_m_' + f)
    for f in faces:
        piece('fc' + f, 'lk_f_' + f)


def mask_props(pk):
    """the mouths the player can cut, and what they can fix to their mask. pr1l0, pr1l1: the first of them, on the mask held level, in pieces of 96"""
    for n in range(1, 6):
        for v in 'ludfsi' if n > 1 else 'i':               # mo2l0: the second mouth, on the mask held level. The first is in the pictures
            pk.figure('mo%d%s%s' % (n, v, '' if v in 'si' else '0'), pic('mo%d%sa' % (n, v)), pic('mo%d%sm' % (n, v)))
    for n in range(1, 7):
        for v in 'ludf':
            a, m = pic('pr%d%sa' % (n, v)), pic('pr%d%sm' % (n, v))
            xs = np.where(m.any(0))[0]
            for i, x in enumerate(range(xs[0], xs[-1] + 1, 96)):
                part = np.zeros_like(m)
                part[:, x:x + 96] = m[:, x:x + 96]
                pk.figure('pr%d%s%d' % (n, v, i), a, part)
        for v in 'si':
            pk.figure('pr%d%s' % (n, v), pic('pr%d%sa' % (n, v)), pic('pr%d%sm' % (n, v)))


def you(pk, build):
    """the player on the board: y03 is the first people with the fourth trade, looking left, and y03r the same looking right. wn1, wn1r:
    what is fixed to the mask. heads.lua says where a head is, two letters a figure, and how far from there each of the six begins"""
    at, w = {}, []
    for l in (shop() / 'img/heads.txt').read_text().split('\n'):
        if l:
            n, x, y = l.split()
            at[n[4:] + n[3]] = chr(int(x) + 32) + chr(int(y) + 32)
    for p in range(6):
        for t in range(10):
            for s, r in (('l', ''), ('r', 'r')):
                n = 'iu_%s%d%d' % (s, p, t)
                pk.figure('y%d%d%s' % (p, t, r), pic(n + 'a'), pic(n + 'm'))
    for p in sorted((shop() / 'img').glob('iu_l[a-f]?a.png')):         # ya3: Hedra with the fourth trade (mates.h). With her own she is f01
        for s, r in (('l', ''), ('r', 'r')):
            n = 'iu_%s%s' % (s, p.name[4:6])
            pk.figure('y%s%s' % (p.name[4:6], r), pic(n + 'a'), pic(n + 'm'))
    for l in (shop() / 'img/worn.txt').read_text().split('\n'):
        if l:
            n, x, y = l.split()
            pk.figure(n[:-1] + ('r' if n[-1] == 'r' else ''), pic(n + 'a'), pic(n + 'm'))
            w += [x, y]
    heads = ''.join(at['%d%d%s' % (p, t, s)] for p in range(6) for t in range(10) for s in 'lr')
    assert len(heads) == 240 and ']==]' not in heads
    (Path(build) / 'src/heads.lua').write_text('return { at = [==[%s]==], worn = { %s } }\n' % (heads, ', '.join(w)))


def words(build, path, name='words.txt'):
    """what is said in fights: key, tab, text. Lines that could not be read on the page are refused"""
    out, bad = [], []
    for n, l in enumerate(Path(path).read_text().split('\n'), 1):
        if not l or l.startswith('#'):
            continue
        k, _, t = l.partition('\t')
        if not t or len(l.encode()) > 480 or re.search('[\u2013\u2014!"]| - ', t) or re.search(r"(?<=\w)[-'](?=\w)", t):
            bad.append(n)
        for v in re.findall(r'\{(\w+)\}', t):
            if v not in ('T', 'Ts', 'U', 'F', 'A', 'B', 'n'):
                bad.append(n)
        out.append(l)
    if bad:
        sys.exit('words: lines %s' % ' '.join(map(str, bad)))
    body = '\n'.join(out) + '\n'
    assert len(body.encode()) <= 30720
    (Path(build) / 'data' / name).write_text(body)
    return len(out)


def fate(build, more=None):
    """what a 20 or a 1 looks like in the story: a page or a skill, tab, text"""
    a = table(build, ROOT / 'engine/fate.txt', 2)
    b = table(build, more, 2) if more else []
    (Path(build) / 'data/fate.txt').write_text('\n'.join('\t'.join(c) for c in b + a) + '\n')
    return {c[0] for c in a + b}


def terms(build, more=None):
    """what everything in a fight is called: key, name, the terms explained beneath it, text"""
    out, keys, wants = [], set(), []
    src = (ROOT / 'engine/terms.txt').read_text() + (Path(more).read_text() if more else '')      # more: what only this app has
    for n, l in enumerate(src.split('\n'), 1):
        if not l or l.startswith('#'):
            continue
        c = l.split('\t')
        if len(c) != 4 or len(l.encode()) > 480 or c[0] in keys or re.search('[\u2013\u2014!"]| - ', l) or re.search(r"(?<=\w)[-'](?=\w)", l):
            sys.exit('terms line %d' % n)
        keys.add(c[0]); wants += [(n, 't.' + x) for x in c[2].split(',') if x]
        out.append(l)
    lost = [n for n, k in wants if k not in keys]
    if lost:
        sys.exit('terms: not explained, lines %s' % lost)
    (Path(build) / 'data/terms.txt').write_text('\n'.join(out) + '\n')


def table(build, path, columns):
    """lines of text cut by tabs, checked like everything else that is read on the page"""
    out = []
    for n, l in enumerate(Path(path).read_text().split('\n'), 1):
        if not l or l.startswith('#'):
            continue
        c = l.split('\t')
        if len(c) != columns or len(l.encode()) > 480 or re.search('[\u2013\u2014!"]| - ', c[-1]) or re.search(r"(?<=\w)[-'](?=\w)", c[-1]):
            sys.exit('%s line %d' % (Path(path).name, n))
        out.append(c)
    parts = {Path(path).name: out}
    if Path(path).name == 'asks.txt':                    # by who is asked, in as many files as engine/land.lua says, so that none is too long to be read
        n = int(re.search(r'local ASKS = (\d+)', (ROOT / 'engine/land.lua').read_text())[1])
        parts = {'asks%d.txt' % i: [c for c in out if c[0] == 'all' or sum(c[0].encode()) % n == i] for i in range(n)}
    for name, l in parts.items():
        body = '\n'.join('\t'.join(c) for c in l) + '\n'
        assert len(body.encode()) <= 30720, (name, len(body.encode()))
        (Path(build) / 'data' / name).write_text(body)
    return out
