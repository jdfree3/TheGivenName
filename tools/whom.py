"""Speech in which a “he” or a “she” has nobody to point to. Prints codes and never a line of the text.

    python3 tools/whom.py            the pages that nobody has looked at yet (exit 1 if there are any)
    python3 tools/whom.py show       the same, with the words: for whoever is writing, never for Josh
    python3 tools/whom.py seen       write down that all of them have been read, and are clear

He asked on 31 December 2026 who was meant by “her” on RB42. The page named one person, and it was not her: she was twenty pages back.
A page is listed when nobody of that kind stands on it before the word, by a name, by what they are to somebody, or by the mask at its head.
Most of those are clear, because the page before is about nobody else. Read them, mend what is not, and then say `seen`.
The names, and what has been read, are in sealed/whom.txt. What was read is kept by its words, so a line that is changed is asked about again.
"""
import re, sys, hashlib
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent; LIST = ROOT / 'sealed/whom.txt'
HER = 'Mrs|Miss|mother|sister|wife|widow|woman|girl|daughter|lady|aunt|gran|grandmother|bride|cow|hens?|ship|boat|lifeboat|mule'
HIM = 'Mr|man|father|brother|husband|boy|uncle|captain|Captain|bosun|lad|son|king|grandfather|baby|cat|dog|donkey|stranger|bass'


def main():
    row = dict(l.split(' ', 1) for l in LIST.read_text().split('\n') if re.match(r'(she|he) ', l)); seen = set(re.findall(r'(?m)^seen \S+ (\w+)$', LIST.read_text()))
    kinds = ((r'\b(?:[Ss]he|[Hh]er|hers)\b', r'\b(?:%s|%s)\b' % (HER, row['she'].replace(' ', '|'))), (r'\b(?:[Hh]e|[Hh]im|[Hh]is)\b', r'\b(?:%s|%s)\b' % (HIM, row['he'].replace(' ', '|'))))
    out = []
    for f in sorted((ROOT / 'sealed/scenes').glob('*.txt')):
        pages = re.split(r'(?m)^\.page ', f.read_text()); face = ''
        for i, pg in enumerate(pages[1:]):
            m = re.findall(r'(?m)^\.(face|plate) (.*)$', pages[i])
            if m: face = m[-1][1] if m[-1][0] == 'face' else ''
            told = face + ' '
            for l in [re.sub(r'^\?\S+ ', '', l) for l in pg.split('\n')[1:] if l and l[0] not in '.*#+']:
                for q in re.finditer(r'“([^”]*)”?', l):
                    for word, who in kinds:
                        k = re.search(word, q[1])
                        if not k: continue
                        before = told + l[:q.start()] + ' ' + q[1][:k.start()]; says = re.search(r'says (?:the )?((?:Mrs?|Miss|Captain) \w+|\w+)', l)
                        if says: before = before.replace(says[1], '')          # nobody calls themselves he
                        if not re.search(who, before): out.append((f.stem + pg.split()[0], hashlib.md5(q[1].encode()).hexdigest()[:8], q[1]))
                told += l + ' '
    new = [o for o in out if o[1] not in seen]
    if 'seen' in sys.argv:
        t = re.sub(r'(?m)^seen .*\n', '', LIST.read_text()); LIST.write_text(t + ''.join('seen %s %s\n' % o for o in sorted({o[:2] for o in out}))); print('%d written down' % len(out)); return
    if 'show' in sys.argv:
        for o in new: print(o[0], '|', o[2][:160])
    print('he and she: %d to look at%s' % (len(new), ': ' + ' '.join(sorted({o[0] for o in new})) if new else '')); sys.exit(bool(new))


main()
