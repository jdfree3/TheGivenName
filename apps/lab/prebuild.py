"""Fills build/ with the engine, the board pictures, the words and the letters. Run by build_app.py."""
import json, os, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import packer, scenes, shrink

HERE = Path(__file__).resolve().parent
build = Path(sys.argv[1])
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
for p in ('maker.lua', 'ink.lua'):                   # no drawing on masks in this stage
    (build / 'src' / p).unlink()
pk = packer.Pack(build, ours=(1, 2, 3, 20, 23, 24, 25, 26))
packer.fight_art(pk, both=(1, 2, 3, 4, 5, 6, 12, 13, 14, 17, 20, 23, 24, 25, 26, 27, 28, 29, 43, 44, 45, 46, 54), one=(16, 19, 21, 22, 41, 47, 48))
packer.boards(pk, ('jetty', 'cross'))
pk.figure('gnext', packer.pic('isnexta'), packer.pic('isnextm'))
a, m = packer.pic('isstaira'), packer.pic('isstairm')
for i in range(2):
    pk.figure('stair%d' % i, a[:, i * 96:i * 96 + 96], m[:, i * 96:i * 96 + 96])
PEOPLE = ('you', 'tam', 'tallow', 'copy', 'loosely', 'spill', 'tuck', 'purl')
packer.look_art(pk, ('you', 'tam', 'tallow', 'copy') + tuple(n + 'x' for n in PEOPLE), ('you', 'tam', 'tallow', 'copy', 'loosely', 'spill', 'tuck', 'purl'))
packer.words(build, HERE / 'words.txt')
packer.words(build, HERE / 'words2.txt', 'words2.txt')
packer.terms(build, HERE / 'terms.txt')
packer.fate(build)
# the day: its pages, its places, its people, and what they carry
scenes.SHOW = True
sc = scenes.load(HERE / 'scenes')
day = (HERE / 'app/src/day.lua').read_text()
want = {'dieb', 'lchart', 'lflood', 'lsalt0', 'lsalt4', 'lsalt8', 'lbig'} | set(re.findall(r"pic = '(\w+)'", day)) | set(re.findall(r"'(l\w+)'", re.search(r'D\.faces = (.*)', day)[1]))
for s in sc.values():
    for p in s['pages'].values():
        want |= {p['plate']} - {''} | ({'l' + p['face'][0]} if p['face'] else set()) | {'init' + c for c in scenes.firsts(p)}
        if p['face']:
            p['face'] = ('l' + p['face'][0], p['face'][1])
special = {'lharpoon': 'harpoon'}
for n in packer.met(want, sc):
    pk.picture(n, packer.pic(special.get(n) or (n.replace('init', 'init_') if n.startswith('init') else 'l_' + n[1:] if n[0] == 'l' else n)))
asked = packer.table(build, HERE / 'asks.txt', 4)
packer.table(build, HERE / 'journal.txt', 3)
known = {x.split(':')[0] for l in asked for x in l[2].split(',')}
bad = scenes.check(sc, want, ['GA01'] + re.findall(r"'([A-Z]{2}\d\d)'", day), known)
if bad:
    sys.exit('scenes: ' + ', '.join(' '.join(b) for b in bad))
if os.environ.get('FULL'):                           # as big as the finished game will be: see full.py
    sys.path.insert(0, str(HERE))
    import full
    sc = full.add(build, pk, sc)
scenes.pack(build, sc)
packer.letters(build, 50, '0123456789A')
for size in (21, 25):                                # sounds and the names of ships
    packer.letters(build, size, packer.LATIN, 'bitter-italic.ttf')
for size in (24, 26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)


n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
shrink.files(sorted((build / 'src').glob('*.lua')))      # a package holds 512 KB of code at most
packer.whole(build)
print('%d pictures in %d records' % (len(pk.idx), n))
