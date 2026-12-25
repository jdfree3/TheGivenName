"""Fills build/ with the engine, the test pictures and the letters. Run by build_app.py."""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import packer

build = Path(sys.argv[1])
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
for p in ('book.lua', 'maker.lua'):              # the Lab has no pages
    (build / 'src' / p).unlink()
pk = packer.Pack(build)
for n in ('ribs', 'camp', 'ground0', 'mf3', 'ml3', 'mu3', 'md3'):
    pk.picture(n, packer.pic(n))
for k, flips in ((0, 0), (1, 0), (2, 0), (3, 0), (4, 1), (5, 0), (6, 0), (16, 0), (17, 0), (17, 1)):
    a, m = packer.pic('sp%02da' % k), packer.pic('sp%02dm' % k)
    if flips:
        a, m = a[:, ::-1], m[:, ::-1]
    pk.figure('f%02d%s' % (k, 'r' if flips else ''), a, m)
# the same picture kept other ways, and at the end of a file of 240 KB
raw = packer.bmp(packer.pic('ribs'))


def extra(prefix, text, per=120):
    recs = [text[i:i + 240].ljust(240, '0') for i in range(0, len(text), 240)]
    for f in range(0, len(recs), per):
        (build / 'data' / ('%s%02d.txt' % (prefix, f // per))).write_text(''.join('%05x%s\n' % (f + i, r) for i, r in enumerate(recs[f:f + per])))
    return len(recs), len(text)


b, z = extra('b', packer.b64(raw)), extra('z', packer.b64(packer.deflate(raw)))
h = raw.hex()
hx = [h[i:i + 240].ljust(240, '0') for i in range(0, len(h), 240)]
fill = 1000 - len(hx)
(build / 'data/big.txt').write_text(''.join('%05x%s\n' % (i, r) for i, r in enumerate((hx * 8)[:fill] + hx)))
(build / 'src/extra.lua').write_text('return { b_n = %d, b_len = %d, z_n = %d, z_len = %d, big_at = %d }\n' % (*b, *z, fill))
for size in (26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)
packer.bends(build, ['you'], packer.ready_marks())
n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
print('%d pictures in %d records' % (len(pk.idx), n))
