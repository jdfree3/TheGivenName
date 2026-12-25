"""Fills build/ with the engine, the board pictures, the words and the letters. Run by build_app.py."""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools'))
import packer

HERE = Path(__file__).resolve().parent
build = Path(sys.argv[1])
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)
for p in ('book.lua', 'maker.lua', 'ink.lua'):       # no pages and no drawing in this stage
    (build / 'src' / p).unlink()
pk = packer.Pack(build)
packer.fight_art(pk, figs=(1, 2, 3, 6, 5, 12, 13, 14, 16, 17, 19, 20, 21, 22), flips=(1, 4, 17))
packer.words(build, HERE / 'words.txt')
for size in (26, 32):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)


n = pk.write(build)
m = build / 'src/main.lua'
m.write_text(m.read_text().replace('@VERSION@', json.loads((build / 'manifest.json').read_text())['version']))
print('%d pictures in %d records' % (len(pk.idx), n))
