"""Fills build/ with the engine, the pages, the pictures and the letters. Run by build_app.py.

Everything that would give the plot away is in sealed/: the pages in scenes/, and in data/ who goes, the places and
what is sold there (1.lua and 2.lua, and 4.lua for Act One), what is said in the yard (3.lua), what people know (asks.txt),
the journal (journal.txt), what is said in the later fights (words.txt, terms.txt) and which picture is which (pics.txt).
"""
import json, os, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
import packer, scenes, shrink

build, SEALED = Path(sys.argv[1]), ROOT / 'sealed/data'
NEXT = scenes.NEXT and scenes.NEXT / 'data'          # NEXT=1: with the stage that is being written, which nobody is sent
(build / 'data').mkdir(exist_ok=True)
packer.engine(build)


def table(name, tail='.txt'):
    """one of the lists of the game, with what the next stage adds to it"""
    p = SEALED / (name + tail)
    if not (NEXT and (NEXT / (name + tail)).exists()):
        return p
    both = build / (name + tail)
    both.write_text(p.read_text().rstrip('\n') + '\n' + (NEXT / (name + tail)).read_text())
    return both


for src, name in (('1', 'cast'), ('2', 'day'), ('3', 'yard')):
    (build / 'src' / (name + '.lua')).write_text((SEALED / (src + '.lua')).read_text())
cast, day = (SEALED / '1.lua').read_text(), (SEALED / '2.lua').read_text()
act = (SEALED / '4.lua').read_text()                 # an act adds its places, people and fights to those before it
(build / 'src/act.lua').write_text(act)
road = (SEALED / '5.lua').read_text()                # short fights between one place and the next
(build / 'src/road.lua').write_text(road)
more = "require('act')(D, C)\nrequire('road')(D, C)\n"
if NEXT and (NEXT / 'act.lua').exists():
    (build / 'src/next.lua').write_text((NEXT / 'act.lua').read_text())
    act, more = act + (NEXT / 'act.lua').read_text(), more + "require('next')(D, C)\n"
assert day.rstrip().endswith('return D')
(build / 'src/day.lua').write_text(day.rstrip()[:-len('return D')] + more + 'return D\n')
faces = sorted(set(re.findall(r"^D\.faces\.(\w+) = 'f", act, re.M)))
day += act
pk = packer.Pack(build, ours=(1, 2, 8, 20))
packer.fight_art(pk, both=(0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 17, 20, 30, 32, 33, 34, 35, 36, 37, 38, 39, 40, 49, 51, 52, 53, 55, 56, 57, 58, 59), one=(16, 19, 21, 22, 41, 42, 47, 50, 62, 63))
packer.boards(pk, sorted(set(re.findall(r"slab = '(\w+)'", act))))
called = dict(l.split() for l in table('pics').read_text().split('\n') if l and l[0] != '#')
packer.look_art(pk, sorted(n[1:] for n in called if n[0] == 'f'), sorted(set(re.findall(r"(\w+) = 'f", re.search(r'D\.faces = (.*)', day)[1]))) + [f for f in faces if (ROOT / 'sealed/workshop/img' / ('lk_m_%sa.png' % f)).exists()] + ['you%d' % i for i in range(4)])
packer.mask_props(pk)
packer.you(pk, build)
# what is said in fights: the Lab's lines, but for its own people, and those of the later acts, which are read when one of their fights begins
lab = re.compile(r'(hall|porter|lend|treasurer|guest|understudy|clock|sheeted|lanternmouth)\.')
(build / 'said.txt').write_text('\n'.join(l for l in (ROOT / 'apps/lab/words.txt').read_text().split('\n') if l and not lab.match(l)))
packer.words(build, build / 'said.txt')
packer.words(build, table('words'), 'words2.txt')
packer.terms(build, table('terms'))
fated = packer.fate(build, table('fate'))
sc = scenes.load()
want = {'title', 'dieb'} | {k + str(i) for k in ('mf', 'ml', 'mu', 'md') for i in range(4)}
want |= set(re.findall(r"(?:pic =|return) '([a-z]\w+)'", day)) | set(re.findall(r"'(f\w+)'", re.search(r'D\.faces = (.*)', day)[1])) | {'f' + f for f in faces} | set(re.findall(r"D\.chart.* = '(\w+)', '(\w+)'", day)[0])
swaps = ''.join(re.findall(r'(?:B\.hook\.plate = function|function B\.hook\.plate)\(p\).*?\nend', day + act, re.S))      # a picture that takes the place of another
want |= {n for n in re.findall(r"'([a-z]\w*)'", re.sub(r"(?:with|value)\('\w+'\)|p == '\w+'|'camp' \.\.|\('abcdefg'\)", '', swaps))}
want |= {n for l in re.findall(r'-- also wanted: (.*)', day) for n in l.split()}
for s in sc.values():
    for p in s['pages'].values():
        if p['plate']:
            want.add(p['plate'])
        want |= {'init' + c for c in scenes.firsts(p)}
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
    if n in ('lantern', 'sow', 'sow0') and a.shape[0] > 300:              # drawn taller for the design: the top of it is only sky
        a = a[44:344] if n[:3] == 'sow' else a[60:]
    if n[0] != 'f' and n not in ('title', 'dieb', 'chart') and n[:2] not in ('mf', 'ml', 'mu', 'md') and a.shape[1] == 480:
        assert a.shape[0] in (300, 478) or n == 'card1', (n, a.shape)
    pk.picture(n, a)
asked = packer.table(build, table('asks'), 4)
packer.table(build, table('journal'), 3)
known = {x.split(':')[0] for l in asked for x in l[2].split(',')} | {'jory_mask', 'button'}
bad = scenes.check(sc, want, scenes.starts(), known)
if bad:
    sys.exit('scenes: ' + ', '.join(' '.join(b) for b in bad))
scenes.pack(build, sc)
for size in (24, 26, 32, 38):
    packer.letters(build, size, packer.LATIN + packer.ACCENTS)
packer.letters(build, 50, '0123456789A')
for size in (21, 25):                                # sounds and the names of ships
    packer.letters(build, size, packer.LATIN, 'bitter-italic.ttf')
packer.bends(build, ['you'], packer.ready_marks())
n = pk.write(build)
m = build / 'src/main.lua'
about = json.loads((build / 'manifest.json').read_text())
m.write_text(m.read_text().replace('@VERSION@', about['version']).replace('@TITLE@', about['display_name']))
shrink.files(sorted((build / 'src').glob('*.lua')))      # a package holds 512 KB of code at most
packer.whole(build)
print('%d pictures in %d records, %d scenes, %d words' % (len(pk.idx), n, len(sc), scenes.count(sc)))
