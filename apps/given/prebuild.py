"""Fills build/ with the engine, the pages, the pictures and the letters. Run by build_app.py."""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import packer, scenes

build = Path(sys.argv[1])
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
pk = packer.Pack(build)
sc = scenes.load()
want = {'title', 'dieb'} | {k + str(i) for k in ('mf', 'ml', 'mu', 'md') for i in range(4)}
for s in sc.values():
    for p in s['pages'].values():
        if p['plate'] not in ('', 'blank'):
            want.add(p['plate'])
        if p['cap']:
            want.add('init' + p['cap'])
        want |= {t.split('\t')[1] for k, t in p['lines'] if k == '=' and t.startswith('art\t')}
for n in sorted(want):
    a = packer.pic(n.replace('init', 'init_'))
    if n == 'title':
        assert a[544:].all()
        a = a[:544]
    pk.picture(n, a)
bad = scenes.check(sc, want)
if bad:
    sys.exit('scenes: ' + ', '.join(' '.join(b) for b in bad))
scenes.pack(build, sc)
for size in (26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)
packer.letters(build, 50, '0123456789A')
packer.bends(build, ['you'], packer.ready_marks())
n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
print('%d pictures in %d records, %d scenes, %d words' % (len(want), n, len(sc), scenes.count(sc)))
