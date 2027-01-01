"""A pretend X4 Pro for both apps: screen, clock, timers, data files, storage, keyboard, pictures.

    h = PC('apps/given/build')          options: native=('hex','base64','zlib'), quotes=False, fail_images=True
    h.shot('x.png'); h.tap(240, 740); h.stroke([(x, y), ..]); h.answer('Wyn'); h.cost(fn)

Fonts are DejaVu Serif at 19, 23 and 28 px, the sizes that matched photos of the reader (XteinkStuff device notes).
"""
import itertools, re
from pathlib import Path
import base64, os, sys, zlib
from io import BytesIO
from lupa import lua55
from PIL import Image, ImageDraw, ImageFont, ImageStat

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'tools'))
import packer
PACKED = {}
SERIF = '/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'
PX = {20: 19, 24: 23, 30: 28}
# the reader's own letters are Bitter with whole pixels between them. On the average a line is as long as ours, and one line may be up to 4 in 100 longer:
# that hid a word under the mask on 0B02 (29 December 2026). WIDER=1.04 in front of a test makes every line that much longer
WIDER = float(os.environ.get('WIDER', 1))
CTX = r'''
gg = setmetatable({}, { __index = function(_, k) return function(_, ...) rec(k, ...) return true end end })
local function font(lh) return { line_height = lh, measure = function(_, s) return pymeasure(s, lh) end } end
timers = {}
ctx = {
  invalidate = function(_, ...) assert(select('#', ...) == 0, 'invalidate takes nothing') pyinv() end,
  after = function(_, ms, fn) pyafter(ms, fn) return true end,
  storage = { write = function(_, n, d) pystore(n, d) return true end, read = function(_, n) local v = pyload(n) if v then return v end return nil, 'not_found' end },
  fonts = { small = font(20), medium = font(24), large = font(30) },
  clock = { millis = function() return math.floor(pynow()) end },
  image = { decode = function(_, b) return pydecode(b) end },
  input = { text = function(_, o, fn) pykeyboard(o.title, o.text, fn) end },
  budget = { extend = function() end },
  perf = { info = function() return { heap_used = 412345, heap_free = 611000, fps = 2 } end },
  package = {}, gc = { count = function() return pycount() end, collect = function() pycollect() end },
}
collectgarbage = nil
utf8 = nil
require = function(n) return pyrequire(n) end
__TEST = {}
'''


# 'You has it' was on the reader in 0.3.5: every page a test looks at is read for that
YOU = re.compile(r'\bYou (has|is|was|does|goes|gets|takes|adds|gives|puts|keeps|carries|needs|wears|stands|falls|comes|says|misses|holds|throws)\b.{0,30}')

class PC:
    def __init__(self, build, native=(), quotes=True, fail_images=False, refuse=(), store=None, start=100000, lose=False, busy=0, room=0):
        self.build, self.fail_images, self.refuse = build, fail_images, set(refuse)
        self.now, self.timers, self.store = start, [], store if store is not None else {}
        self.want, self.until, self.lose, self.busy = False, 0, lose, busy
        self.frames, self.lost, self.writes, self.kb, self.quotes = 0, 0, 0, None, quotes
        self.ops, self.imgs, self.alive, self.most, self.readers, self.kbd_answer = [], {}, set(), 0, 0, None
        self.most_ops = 0
        # room: KB the app may have before it is told there is not enough. The reader's own ceiling is near 4 MB (26 December 2026)
        self.L = L = lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1', max_memory=room * 1024 or 1 << 30)
        self.collects, self.peak = 0, 0
        g = self.G = L.globals()
        self.fonts = {k: ImageFont.truetype(SERIF, v) for k, v in PX.items()}
        self.fonts2 = {k: ImageFont.truetype(SERIF, v * 2) for k, v in PX.items()}
        self.wcache = {}
        g.rec = lambda *a: self.ops.append(a)
        g.pymeasure, g.pyinv, g.pyafter, g.pynow = self._measure, self._inv, self._after, lambda: self.now
        g.pyrequire, g.pystore, g.pyload, g.pydecode, g.pykeyboard = self._require, self._write, lambda n: self.store.get(n), self._decode, self._keyboard
        def collect(): self.collects += 1; L.gccollect()
        g.pycount, g.pycollect = L.get_memory_used, collect
        L.execute(CTX)
        c = L.eval('ctx')
        c.package.open_text, c.package.read_text, c.package.read = self._open, self._read_text, self._read
        self.wholes = []                                 # files that were asked for whole
        if 'hex' in native:
            c.hex = L.table(decode=lambda _s, s: bytes.fromhex(s).decode('latin-1'))
        if 'base64' in native:
            c.base64 = L.table(decode=lambda _s, s: base64.b64decode(s).decode('latin-1'))
        if 'zlib' in native:
            c.zlib = L.table(decompress=lambda _s, s: zlib.decompress(s.encode('latin-1')).decode('latin-1'))
        L.execute("dofile('%s/index.lua')" % os.path.abspath(build))
        g.on_load(c)
        self.api = L.eval('__TEST.api')
        self.panel = self.seen = None
        self.want = True
        self.run(50)

    # ---- what the host does
    def _measure(self, s, lh):
        k = (s, int(lh))
        if k not in self.wcache:
            t = s.encode('latin-1').decode('utf-8', 'replace')
            if not self.quotes:
                t = ''.join(c for c in t if c not in '\u2018\u2019\u201c\u201d')
            self.wcache[k] = int(round(self.fonts[int(lh)].getlength(t) * WIDER))
        return self.wcache[k]

    def _inv(self):
        if self.now < self.until and self.lose:
            self.lost += 1
            return
        self.want = True

    def _after(self, ms, fn): self.timers.append((self.now + ms, fn))

    def _require(self, n):
        return self.L.execute((Path(self.build) / (n + '.lua')).read_bytes().decode('latin-1'))

    def _write(self, n, d): self.store[n] = d; self.writes += 1

    def _keyboard(self, title, text, fn):
        self.kb = (title, text)
        if self.kbd_answer is not None:
            a, self.kbd_answer = self.kbd_answer, None
            fn(self.G.ctx, a.encode().decode('latin-1'))

    def _decode(self, b):
        if self.fail_images:
            return None
        raw = b.encode('latin-1')
        im = Image.open(BytesIO(raw)); im.load()
        n = len(self.imgs) + 1
        self.imgs[n] = im.convert('L')
        self.alive.add(n)
        self.most = max(self.most, len(self.alive))
        assert len(self.alive) <= 8, 'more than 8 pictures open'
        def release(*a):
            assert n in self.alive, 'released twice'
            self.alive.discard(n)
        return self.L.table(width=im.width, height=im.height, id=n, release=release)

    def _path(self, name): return os.path.join(self.build, 'data', name)

    def _packed(self, name):                             # as the packer leaves it, which is not always as we wrote it (Given Lab 0.6.1)
        p = self._path(name); k = (p, os.path.getmtime(p))
        if k not in PACKED: PACKED[k] = packer.kept(open(p, 'rb').read())
        return PACKED[k]

    def _open(self, _self, name, opts=None):
        if 'open' in self.refuse or not os.path.exists(self._path(name)):
            return None
        self.readers += 1
        assert self.readers <= 1, 'two readers open'
        data = self._packed(name)
        lim = opts['max_line_bytes'] if opts is not None else 512
        st = {'p': 0, 'open': True}
        def read_line(*a):
            if st['p'] >= len(data):
                return None
            e = data.index(b'\n', st['p'])
            l = data[st['p']:e]; st['p'] = e + 1
            assert len(l) <= lim, 'line of %d bytes in %s' % (len(l), name)
            return l.decode('latin-1')
        def seek(_s, n): st['p'] = int(n)
        def close(*a):
            if st['open']:
                st['open'] = False; self.readers -= 1
        t = self.L.table(read_line=read_line, close=close)
        t['seek'] = (lambda _s, n: None) if 'seek' in self.refuse else seek
        return t

    def _read_text(self, _self, name):
        return None if 'text' in self.refuse else self._packed(name).decode('latin-1')

    def _read(self, _self, name, *more):                 # all of a file, whatever else it is asked (Given Lab 0.6.5)
        if 'read' in self.refuse or not os.path.exists(self._path(name)): return None
        self.wholes.append(name)
        return self._packed(name).decode('latin-1')

    # ---- time passing
    def frame(self):
        del self.ops[:]
        self.G.on_draw(self.G.ctx, self.G.gg)
        self.peak = max(self.peak, self.L.get_memory_used() // 1024)
        for op in self.ops:
            if op[0] == 'image':
                assert int(op[1]['id']) in self.alive, 'a released picture was drawn'
        # opaque pictures go down first: nothing written may lie under one that is drawn later
        written = []
        for op in self.ops:
            if op[0] == 'text' and str(op[3]).strip():
                x, y = float(op[1]), float(op[2])
                written.append((x, y + 4, x + self._measure(op[3], op[4]['font']['line_height']), y + 16, op[3]))
            elif op[0] == 'image':
                x, y, w, h = int(op[2]), int(op[3]), op[1]['width'], op[1]['height']
                for a, b, c, d, t in written:
                    assert c <= x or a >= x + w or d <= y or b >= y + h, 'covered by a picture: %s' % t
        # and neither may a circle or a line
        marks = []
        for op in self.ops:
            if op[0] == 'circle': marks.append((float(op[1]), float(op[2])))
            elif op[0] == 'rect' and float(op[3]) < 480: marks.append((float(op[1]) + float(op[3]) / 2, float(op[2]) + float(op[4]) / 2))
            elif op[0] == 'image':
                x, y, w, h = int(op[2]), int(op[3]), op[1]['width'], op[1]['height']
                for a, b in marks: assert not (x < a < x + w and y < b < y + h), 'a mark at %d, %d is covered by a picture' % (a, b)
        L_ = getattr(self.api, 'Lk', None)
        if L_ and L_.long: t, L_.long = L_.long, None; S_ = getattr(self.api.B, 'S', None); raise AssertionError('too long for its piece of bone: %s, %s at %s, %s letters' % (t, self.api.screen(), S_ and S_.at, self.api.U.size() if callable(self.api.U.size) else self.api.U.size))
        for i, (a, b, c, d, t) in enumerate(written):
            assert d <= 798, 'below the paper: %s' % t
            for a2, b2, c2, d2, t2 in written[:i]:
                assert c - 2 <= a2 or a + 2 >= c2 or d <= b2 or b >= d2, 'one on the other: %s / %s' % (t, t2)
        self.most_ops = max(self.most_ops, len(self.ops))
        assert len(self.ops) < 400, '%d commands' % len(self.ops)
        self.frames += 1
        self.panel = list(self.ops)
        self.seen = self.where()
        self.until = self.now + self.busy

    def run(self, ms):
        end = self.now + ms
        while self.now < end:
            self.now += 5
            due = [t for t in self.timers if t[0] <= self.now]
            self.timers = [t for t in self.timers if t[0] > self.now]
            for _, f in due:
                f()
            if self.want and self.now >= self.until:
                self.want = False
                self.frame()

    # ---- what a person does
    def ev(self, phase, x, y, gesture=None):
        return self.G.on_input(self.G.ctx, self.L.table(type='pointer', phase=phase, x=x, y=y, gesture=gesture))

    def tap(self, x, y, wait=1500):
        assert self.ev('down', x, y) is True
        self.run(40)
        assert self.ev('up', x, y, 'tap') is True
        self.run(wait)
        self.trouble()

    def hold(self, x, y, wait=1500, says=True):
        """a finger that stays down. says: the reader tells us while it is still there, and not only when it lifts"""
        self.ev('down', x, y); self.run(700)
        if says: self.ev('hold', x, y); self.run(200); self.ev('hold', x, y); self.run(100)
        self.ev('up', x, y, 'long'); self.run(wait)
        self.trouble()

    def swipe(self, d, wait=1500):
        self.ev('down', 300, 400); self.ev('up', 300 - 100 * d, 400, 'swipe_left' if d > 0 else 'swipe_right'); self.run(wait)

    def stroke(self, pts, step=20, wait=900):
        self.ev('down', *pts[0])
        for p in pts[1:]:
            self.run(step); self.ev('move', *p)
        self.run(step); self.ev('up', *pts[-1], 'swipe_left'); self.run(wait)
        self.trouble()

    def key(self, k, wait=1500):
        r = self.G.on_input(self.G.ctx, self.L.table(type='key', key=k, phase='down'))
        self.G.on_input(self.G.ctx, self.L.table(type='key', key=k, phase='up'))
        self.run(wait)
        return r

    def answer(self, s): self.kbd_answer = s

    def trouble(self):
        H = self.api.H
        assert not H.err, H.err
        assert not H.drawerr, H.drawerr
        G = self.api.G
        assert not (G and G.long), 'too wide for its bone: %s' % G.long
        assert not self.api.U.long, 'too wide for its button: %s' % self.api.U.long
        wrong = YOU.search(self.words())
        assert not wrong, 'the player with somebody else\'s verb: ' + wrong.group(0)

    def cost(self, act):
        """Lua steps of an action and the frame after it"""
        self.L.execute('COST = 0 debug.sethook(function() COST = COST + 100 end, "", 100)')
        act()
        self.L.execute('debug.sethook()')
        return int(self.G.COST)

    def where(self):
        a = self.api
        s = a.B.S if a.B else None
        return (a.screen(), s.at, s.leaf) if s else (a.screen(), a.step() if a.step else 0)

    def words(self): return ' '.join(op[3].encode('latin-1').decode('utf-8') for op in self.panel if op[0] == 'text')

    def shot(self, path=None, ss=2, frame=True):
        im = Image.new('L', (480 * ss, 800 * ss), 255); d = ImageDraw.Draw(im)
        def og(o, k):
            try: return o[k] if o is not None else None
            except Exception: return None
        for op in self.panel:
            k, a = op[0], op[1:]
            if k == 'rect':
                x, y, w, h = [int(q) * ss for q in a[:4]]; o = a[4] if len(a) > 4 else None
                if og(o, 'fill'): d.rectangle((x, y, x + w - 1, y + h - 1), fill=255 if og(o, 'color') == 0 else 0)
                else:
                    for i in range(int(og(o, 'line_width') or 1) * ss): d.rectangle((x + i, y + i, x + w - 1 - i, y + h - 1 - i), outline=0)
            elif k == 'circle':
                x, y, r = [float(q) * ss for q in a[:3]]; o = a[3] if len(a) > 3 else None
                if og(o, 'fill'): d.ellipse((x - r, y - r, x + r, y + r), fill=255 if og(o, 'color') == 0 else 0)
                else: d.ellipse((x - r, y - r, x + r, y + r), outline=0, width=int(og(o, 'line_width') or 1) * ss)
            elif k in ('polyline', 'polygon'):
                p = [float(q) * ss for q in a[0].values()]; o = a[1] if len(a) > 1 else None
                xy = list(zip(p[0::2], p[1::2]))
                if k == 'polygon' and og(o, 'fill'): d.polygon(xy, fill=0)
                else: d.line(xy + ([xy[0]] if k == 'polygon' else []), fill=0, width=int(og(o, 'line_width') or 1) * ss)
            elif k == 'line':
                x1, y1, x2, y2 = [int(q) * ss for q in a[:4]]; o = a[4] if len(a) > 4 else None
                d.line((x1, y1, x2, y2), fill=0, width=int(og(o, 'line_width') or 1) * ss)
            elif k == 'image':
                p = self.imgs[int(a[0]['id'])]
                im.paste(p.resize((p.width * ss, p.height * ss), Image.NEAREST), (int(a[1]) * ss, int(a[2]) * ss))
            elif k == 'text':
                x, y, s = a[:3]; f = og(a[3] if len(a) > 3 else None, 'font'); lh = int(f['line_height']) if f is not None else 24
                assert float(x) >= 0 and float(x) + self._measure(s, lh) <= 481, 'text off the paper: %s at %s' % (s, x)
                if s.strip():                        # what lies under a line of words is white: on bone they may not run over its edge
                    b = im.crop((int(float(x) * ss), int((float(y) + lh * .2) * ss), int((float(x) + self._measure(s, lh)) * ss), int((float(y) + lh * .8) * ss)))
                    dark = 1 - ImageStat.Stat(b).mean[0] / 255
                    assert dark < .09, 'words on the dark, or off the bone: %s, %d in 100' % (s, dark * 100)
                d.text((float(x) * ss, float(y) * ss - 2 * ss), s.encode('latin-1').decode('utf-8'), fill=0, font=self.fonts2[lh] if ss == 2 else self.fonts[lh])
        im = im.resize((480, 800), Image.LANCZOS)
        if frame:
            f = Image.new('L', (484, 804), 0); f.paste(im, (2, 2)); im = f
        if path: im.save(path)
        return im


def alike(h, S):
    """no two people or creatures on a board may be drawn from the same picture, whichever way they face and whoever has gone under"""
    A = h.api; units = [u for u in S.units.values() if u.kind not in ('rock', 'barrel', 'hull', 'post', 'wall', 'weed', 'skin', 'jar', 'corner', 'umbrella')]; was = [u.under for u in units]
    def look():
        names = [A.G.shape(S, u, False) for u in units]; assert len(set(names)) == len(names), names
        for u, n in zip(units, names):
            assert A.P.entry(n), n
            if not u.under: assert A.G.shape(S, u, True) == n + 'r' and A.P.entry(n + 'r'), n
    look()
    ours = [u for u in units if u.side == 1]
    for k in range(1, len(ours) + 1):
        for some in itertools.combinations(ours, k):
            for u in ours: u.under = 2 if u in some else None
            look()
    for u, w in zip(units, was): u.under = w
    return len(units)


def sheet(ims, path, cols=5, zoom=0.6):
    w, h = ims[0].size
    r = (len(ims) + cols - 1) // cols
    s = Image.new('L', (cols * (w + 10), r * (h + 10)), 170)
    for i, im in enumerate(ims):
        s.paste(im, (i % cols * (w + 10), i // cols * (h + 10)))
    s.resize((int(s.width * zoom), int(s.height * zoom)), Image.LANCZOS).save(path)


def press(h, i, wait=1500):
    """tap the middle of the i-th place that can be tapped on this screen (from 1, or from the end if negative)"""
    l = list(h.api.U.hits.values())
    r = l[i - 1 if i > 0 else i]
    h.tap(int(r[1] + r[3] / 2), int(r[2] + r[4] / 2), wait)


def all_is_said(h):
    """in the fight that is on: every line there is, with the longest names in it, with a die and without, said to the end. His photo
    of 26 December 2026 had one that was cut off in the middle, because nothing here had ever said it"""
    A = h.api; G, F, W, U = A.G, A.F, A.W, A.U
    L = h.L; fill = L.eval('function(W, s, S, u, t) return W.fill(s, S, { T = t, U = u, F = t, A = u, n = 19, s = "" }) end')
    finish = L.eval('function(G, l, r) G.finish(l, r) end')
    clean = lambda s: re.sub(r'\s+', ' ', s).strip()
    up = [u for u in G.S.units.values() if u.side and u.side > 0 and not u.gone]
    mine = max([u for u in up if u.side == 1 and u.kind != 'you'], key=lambda u: len(W.name(u)))
    foe = max([u for u in up if u.side == 2] or up, key=lambda u: len(W.name(u)))
    texts = sorted({fill(W, t, G.S, mine, foe) for k, q in W.bank.items() for t in q.values() if k.split('.')[0] in ('say', 'aloud', 'truth', 'crit', 'slip')})
    long, most, look = 0, 1, G.S.look
    for size in ('small', 'medium', 'large'):
        U.set_size(size)
        for k, t in enumerate(texts):              # only its number is ever printed: the game's lines are sealed
            for roll in (None, L.table(d=11, a=7, need=14, hit=True, talk=True)):
                l = L.table(*(['11 and 7 is 18, and it needed 14.'] if roll else []), t); G.S.roll = roll
                G.sel = mine.id if F.up(mine) else G.sel
                finish(G, l, roll); G.lost = None
                want = clean(((W.roll(roll) + ' ' if roll else '') + t).encode('latin-1').decode('utf-8'))
                if G.mode != 'told': A.H.refresh(True); h.run(1500); h.trouble(); assert not G.lost, ('cut off', size, k); assert want in clean(h.words()) or roll and want.replace('11 and 7 is ', '') in clean(h.words()), ('not all there', size, k); continue
                long += 1; got = []
                for part in range(1, 9):
                    A.H.refresh(True); h.run(1500); h.shot(); h.trouble()
                    got.append(' '.join(op[3] for op in h.panel if op[0] == 'text' and 454 <= op[2] < 708).encode('latin-1').decode('utf-8'))
                    b = list(U.hits.values())[-1]; h.tap(240, 600)
                    if G.mode == 'act': break
                most = max(most, part); assert clean(' '.join(got)).endswith(want), ('not all there', size, k)
    U.set_size('medium'); G.S.roll = None
    G.finish(L.table(), None)
    print('all that can be said in a fight: %d lines, %d times the bone was needed for it, on %d leaves at most, and nothing cut off' % (len(texts), long, most))


def theirs(h, go, press, at):
    """the page of the yard where the others have their turn: all at once and one by one, as the player has set it, and changed on the page"""
    A = h.api; SAID = ('steps nearer', 'leaks', 'biscuit')
    def look(): A.H.refresh(True); h.run(1500); h.trouble(); h.shot(); w = h.words(); return [k for k in SAID if k in w]
    A.G.steps = False; go(); assert look() == list(SAID), look()
    press(h, -2); assert A.G.steps and look() == [SAID[0]], look()
    for k in SAID[1:]: press(h, -1); assert look() == [k], (k, look())
    press(h, -1); assert at().endswith('7'), at()
    go(); assert look() == [SAID[0]]; press(h, -1); press(h, -2); assert not A.G.steps and look() == list(SAID)
    press(h, -1); assert at().endswith('7'), at()
