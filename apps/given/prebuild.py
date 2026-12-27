"""Fills build/ with the engine, the pages, the pictures and the letters. Run by build_app.py.

Everything that would give the plot away is in sealed/: the pages in scenes/, and in data/ who goes, the places and
what is sold there (1.lua and 2.lua), what is said in the yard (3.lua), what people know (asks.txt), the journal
(journal.txt) and which picture is which (pics.txt).
"""
import json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
import packer, scenes, shrink

build, SEALED = Path(sys.argv[1]), ROOT / 'sealed/data'
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
for p in ('people.lua', 'boss.lua'):                 # the later rules, still in the Lab. They come in with Stage 5
    (build / 'src' / p).unlink()
for src, name in (('1', 'cast'), ('2', 'day'), ('3', 'yard')):
    (build / 'src' / (name + '.lua')).write_text((SEALED / (src + '.lua')).read_text())
cast, day = (SEALED / '1.lua').read_text(), (SEALED / '2.lua').read_text()
pk = packer.Pack(build, ours=(1, 2, 8, 20))
packer.fight_art(pk, both=(0, 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 13, 14, 17, 20), one=(16, 19, 21, 22))
called = dict(l.split() for l in (SEALED / 'pics.txt').read_text().split('\n') if l and l[0] != '#')
packer.look_art(pk, sorted(n[1:] for n in called), sorted(set(re.findall(r"(\w+) = 'f", re.search(r'D\.faces = (.*)', day)[1]))) + ['you%d' % i for i in range(4)])
packer.mask_props(pk)
packer.words(build, ROOT / 'apps/lab/words.txt')
packer.terms(build)
fated = packer.fate(build, SEALED / 'fate.txt')
sc = scenes.load()
want = {'title', 'dieb'} | {k + str(i) for k in ('mf', 'ml', 'mu', 'md') for i in range(4)}
want |= set(re.findall(r"(?:pic =|return) '([a-z]\w+)'", day)) | set(re.findall(r"'(f\w+)'", re.search(r'D\.faces = (.*)', day)[1])) | set(re.findall(r"D\.chart.* = '(\w+)', '(\w+)'", day)[0])
for s in sc.values():
    for p in s['pages'].values():
        if p['plate']:
            want.add(p['plate'])
        if p['cap']:
            want.add('init' + p['cap'])
        if p['face']:
            p['face'] = ('f' + p['face'][0], p['face'][1])
            want.add(p['face'][0])
        want |= {t.split('\t')[1] for k, t in p['lines'] if k == '=' and t.startswith('art\t')}
for n in packer.met(want, sc):
    a = packer.pic(called.get(n) or ('harpoon' if n == 'lharpoon' else 'l_' + n[1:] if n[0] == 'l' and (packer.shop() / 'img' / ('l_%s.png' % n[1:])).exists() else n.replace('init', 'init_')))
    if n == 'title':
        assert a[544:].all()
        a = a[:544]
    if n == 'card1':                                     # so narrow that it fits on bone
        a = a[:, 40:440]
    if n in ('lantern', 'sow') and a.shape[0] > 300:              # drawn taller for the design: the top of it is only sky
        a = a[60:]
    if n[0] != 'f' and n not in ('title', 'dieb', 'chart') and n[:2] not in ('mf', 'ml', 'mu', 'md') and a.shape[1] == 480:
        assert a.shape[0] in (300, 478) or n == 'card1', (n, a.shape)
    pk.picture(n, a)
asked = packer.table(build, SEALED / 'asks.txt', 4)
packer.table(build, SEALED / 'journal.txt', 3)
known = {x.split(':')[0] for l in asked for x in l[2].split(',')} | {'jory_mask', 'button'}
bad = scenes.check(sc, want, scenes.starts(), known)
if bad:
    sys.exit('scenes: ' + ', '.join(' '.join(b) for b in bad))
scenes.pack(build, sc)
for size in (24, 26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)
packer.letters(build, 50, '0123456789A')
packer.bends(build, ['you'], packer.ready_marks())
n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
shrink.files(sorted((build / 'src').glob('*.lua')))      # a package holds 512 KB of code at most
packer.whole(build)
print('%d pictures in %d records, %d scenes, %d words' % (len(pk.idx), n, len(sc), scenes.count(sc)))
