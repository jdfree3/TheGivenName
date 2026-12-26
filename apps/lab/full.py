"""Makes the Lab as big as the finished game: words that mean nothing, pictures that are the Lab's own turned about, more code, and a
long list of answers. FULL=1 when the Lab is built. Nothing here is from the story: the words are shuffled out of the Lab's own scenes."""
import random, re
from pathlib import Path
import numpy as np
import packer, scenes, shrink

WORDS, WIDE, MASKS, FIGURES, CODE = 210000, 150, 220, 900, 180    # the whole of the game's text, and the pictures and code it is planned to have
HERE = Path(__file__).resolve().parent
CODES = [a + b for a in 'QZKJ' for b in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789']


def talk(src, rnd):
    """sentences by what usually follows what"""
    after, starts = {}, []
    for s in src.values():
        for p in s['pages'].values():
            for k, t in p['lines']:
                if k == 'p' and '{' not in t:
                    w = t.replace('\u201c', '').replace('\u201d', '').split()
                    if len(w) > 4:
                        starts.append((w[0], w[1]))
                        for a, b, c in zip(w, w[1:], w[2:]):
                            after.setdefault((a, b), []).append(c)
    def sentence():
        a, b = rnd.choice(starts)
        out = [a, b]
        while len(out) < 40:
            n = after.get((a, b))
            if not n:
                break
            a, b = b, rnd.choice(n)
            out.append(b)
            if b[-1] in '.?' and len(out) > 5:
                break
        return ' '.join(out).rstrip('.,?;:') + '.'
    return sentence


def words(sc, rnd):
    say, have, codes, made = talk(sc, rnd), scenes.count(sc), iter(CODES), {}
    while have < WORDS:
        code, pages = next(codes), {}
        for n in range(1, rnd.randint(18, 32)):
            lines, w = [], 0
            while w < 78:
                p = say() + ' ' + say()
                lines.append(('p', p)); w += len(p.split())
            pages['%02d' % n] = {'code': code + '%02d' % n, 'plate': '', 'cap': '', 'kind': '', 'face': None, 'lines': lines, 'choices': [], 'turn': None, 'where': 'made up'}
            have += w
        made[code] = {'code': code, 'title': 'Made up', 'note': '', 'pages': pages, 'where': 'made up'}
    return made


def pictures(pk, rnd):
    wide = [packer.pic('l_' + n) for n in ('butts', 'camp', 'drop', 'gate', 'out', 'village', 'wreck')]
    heads = [(packer.pic('lk_f_%sa' % n), packer.pic('lk_f_%sm' % n)) for n in ('tam', 'tallow', 'copy', 'you')]
    small = [(packer.pic('is_%s%02da' % q), packer.pic('is_%s%02dm' % q)) for q in (('l', 1), ('r', 2), ('l', 3), ('r', 23), ('l', 24))]
    def turn(a, i): return np.roll(a[:, ::-1] if i % 2 else a, i * 37 % a.shape[1], axis=1)
    for i in range(WIDE):
        pk.picture('zw%03d' % i, turn(wide[i % len(wide)], i))
    for i in range(MASKS):
        a, m = heads[i % len(heads)]
        x = i // 4 % 2 * 96
        pk.figure('zm%03d' % i, a[:, x:x + 96], m[:, x:x + 96])
    for i in range(FIGURES):
        a, m = small[i % len(small)]
        pk.figure('zf%03d' % i, a[:, ::-1] if i % 2 else a, m[:, ::-1] if i % 2 else m)


def code(build):
    """as much again of real code, in a second file, which is asked for only by the page that measures it"""
    out, n = ['local T = {}'], 0
    for i in range(99):
        for p in sorted((packer.ROOT / 'engine').glob('*.lua')):
            t = shrink.shrink(p.read_text())
            if n + len(t) > CODE * 1024:
                continue
            out.append('T[#T + 1] = function() %s end' % t.rstrip()); n += len(t)
        if n > (CODE - 8) * 1024:
            break
    out.append('T.n = %d' % n); out.append('return T')
    (Path(build) / 'ballast.lua').write_text('\n'.join(out) + '\n')


def add(build, pk, sc):
    rnd = random.Random(26)
    made = words(sc, rnd)
    pictures(pk, rnd)
    code(build)
    say = talk(sc, rnd)
    asks = ['who%d\tword%d,other%d\t\t%s' % (i % 60, i, i, say()) for i in range(1300)]
    (Path(build) / 'data/zasks.txt').write_text('\n'.join(asks) + '\n')
    # what the page that measures it will open: from all over, in no order
    pages = [p['code'] for s in made.values() for p in s['pages'].values()]
    pick = [(pages[len(pages) * i // 48], 'zw%03d' % (WIDE * i // 48)) for i in range(48)]
    rnd.shuffle(pick)
    # (the numbers have a file to themselves: among lines all of one length the packer drops the one that is not)
    (Path(build) / 'data/full.txt').write_text('\n'.join('%s %s' % q for q in pick) + '\n')
    (Path(build) / 'data/fullby.txt').write_text('%d %d %d\n' % (scenes.count(sc) + scenes.count(made), len(pages) + sum(len(s['pages']) for s in sc.values()), len(pk.idx)))
    # the same 24 KB in longer lines, to see whether it is the lines or the letters that take the time (app/src/card.lua)
    letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    for n, wide, rows in ((2, 2000, 12), (8, 8000, 3)):
        (Path(build) / ('data/zl%d.txt' % n)).write_text(''.join(''.join(rnd.choices(letters, k=wide)) + '\n' for _ in range(rows)))
    return {**sc, **made}
