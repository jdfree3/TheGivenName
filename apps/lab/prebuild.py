"""Fills build/ with the engine, the board pictures, the words and the letters. Run by build_app.py.
LEAN=1 leaves the day out: that is the package, and it is what the reader has room for. Without it the tests have everything."""
import json, os, re, sys
LEAN = os.environ.get('LEAN')
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import packer, scenes

HERE = Path(__file__).resolve().parent
build = Path(sys.argv[1])
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
for p in ('maker.lua', 'ink.lua'):                   # no drawing on masks in this stage
    (build / 'src' / p).unlink()
pk = packer.Pack(build)
packer.fight_art(pk, both=(1, 2, 3, 4, 5, 6, 12, 13, 14, 17, 20, 23, 24, 25, 26, 27, 28, 29), one=(16, 19, 21, 22))
pk.figure('gnext', packer.pic('isnexta'), packer.pic('isnextm'))
a, m = packer.pic('isstaira'), packer.pic('isstairm')
for i in range(2):
    pk.figure('stair%d' % i, a[:, i * 96:i * 96 + 96], m[:, i * 96:i * 96 + 96])
PEOPLE = ('you', 'tam', 'tallow', 'copy', 'loosely', 'spill', 'tuck', 'purl')
packer.look_art(pk, ('you', 'tam', 'tallow', 'copy') + tuple(n + 'x' for n in PEOPLE), ('you', 'tam', 'tallow', 'copy', 'loosely', 'spill', 'tuck', 'purl'))
packer.words(build, HERE / 'words.txt')
packer.terms(build, HERE / 'terms.txt')
(build / 'probe.lua').write_text('return { n = 7 }\n')      # a second file of code: can the reader load one by itself?
# the day: its pages, its places, its people, and what they carry
scenes.SHOW = True
sc = scenes.load(HERE / 'scenes')
day = (HERE / 'app/src/day.lua').read_text()
want = {'dieb', 'lchart', 'lflood', 'lsalt0', 'lsalt4', 'lsalt8'} | set(re.findall(r"pic = '(\w+)'", day)) | set(re.findall(r"'(l\w+)'", re.search(r'D\.faces = (.*)', day)[1]))
for s in sc.values():
    for p in s['pages'].values():
        want |= {p['plate']} - {''} | ({'l' + p['face'][0]} if p['face'] else set()) | ({'init' + p['cap']} if p['cap'] else set())
        if p['face']:
            p['face'] = ('l' + p['face'][0], p['face'][1])
special = {'lharpoon': 'harpoon'}
for n in sorted({'dieb', 'lsalt0', 'lsalt4', 'lsalt8'} if LEAN else want):
    pk.picture(n, packer.pic(special.get(n) or (n.replace('init', 'init_') if n.startswith('init') else 'l_' + n[1:] if n[0] == 'l' else n)))
asked = packer.table(build, HERE / 'asks.txt', 4)
packer.table(build, HERE / 'journal.txt', 3)
known = {x.split(':')[0] for l in asked for x in l[2].split(',')}
bad = scenes.check(sc, want, ['GA01'] + re.findall(r"'([A-Z]{2}\d\d)'", day), known)
if bad:
    sys.exit('scenes: ' + ', '.join(' '.join(b) for b in bad))
scenes.pack(build, sc)
packer.letters(build, 50, '0123456789A')
for size in (26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)


if LEAN:
    src = build / 'src'
    for m, have in (('book', '{ set = {}, load = function() return false end, d20 = function() return math.random(20) end }'), ('trip', ''), ('land', ''), ('day', '{ fights = {}, depths = {}, places = {} }')):
        (src / (m + '.lua')).write_text("return require('noday')(%s)\n" % have)
    (src / 'noday.lua').write_text((HERE / 'noday.lua').read_text())
    for m in ('gear.lua', 'sceneidx.lua'):
        (src / m).unlink()
    for f in ('asks.txt', 'journal.txt', 's00.txt', 's01.txt'):
        (build / 'data' / f).unlink()
n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
print('%d pictures in %d records' % (len(pk.idx), n))
