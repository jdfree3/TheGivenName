"""How the pages sound: long and short sentences, and who shortens their words. Prints codes and numbers, never a line of the text.

    python3 tools/rhythm.py            the numbers, and the pages to look at again (exit 1 if there are any)
    python3 tools/rhythm.py show       the same, with the words that were found: for whoever is writing, never for Josh

He asked on 27 December 2026 whether the writing felt short and stunted, and it did: nine words to a sentence, and one page in five with
four short ones in a row. What is counted here is the telling, without what is said aloud, because people do speak in short sentences.
"""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
SHOW = 'show' in sys.argv
LONG = r"(?:do|does|did|could|would|should|was|were|have|has|had|need) not\b|\bcannot\b|\bwill not\b|\bI am (?=\w)|\b(?:[Ii]t|[Tt]hat|[Tt]here|[Hh]e|[Ss]he) is (?=\w)(?!that\b)|\b(?:[Yy]ou|[Ww]e|[Tt]hey) are (?=\w)|\b(?:I|[Yy]ou|[Ww]e|[Tt]hey) have (?:got|been|never)\b|\b(?:I|[Yy]ou|[Hh]e|[Ss]he|[Ww]e|[Tt]hey) will (?=\w)"
SHORT = r"\w’(?:ll|ve|re|d|m)\b|n’t\b|\b(?:[Ii]t|[Tt]hat|[Tt]here|[Hh]e|[Ss]he|[Ww]hat|[Ww]ho)’s (?=(?:a|an|the|not|been|got|only|it|all|no|very|just|in|on|to|\w+ing|\w+ed)\b)"


def pages():
    for f in sorted((ROOT / 'sealed/scenes').glob('*.txt')):
        t = f.read_text()
        code = re.search(r'(?m)^\.scene (\S+)', t)[1]
        for pg in re.split(r'(?m)^\.page ', t)[1:]:
            head, *ls = pg.split('\n')
            say = [l.strip() for l in ls if l.strip() and not re.match(r'^[.#+]', l)]
            yield code + head.split()[0], 'kind=' in head and 'kind=hub' not in head, [re.sub(r'^\?\S+ ', '', l) for l in say if l[0] != '*'], [l[2:].split(' | ')[0] for l in say if l[0] == '*']


def beats(p):
    """the lengths of the sentences that are told; a line that is only spoken breaks a run"""
    t = re.sub(r'“[^”]*”', '“ ”', p)
    for s in re.split(r'(?<=[.?])\s+|(?<=”)\s+(?=[A-Z])', t):
        w = s.replace('“', ' ').replace('”', ' ').split()
        if '“' in s: yield 0 if len(w) <= 6 else len(w) + 5
        elif w: yield len(w)


def who(p, names):
    """the one person who speaks in this paragraph, when it says so"""
    # “...” says somebody, by name or by what they are
    got = re.findall(r'”[^“”]{0,3}\b(?:says|asks|calls|reads|whispers|writes|say|said) (?:the |old |a )?((?:[A-Z]\w+ ?){1,4}(?:of the \w+)?|\w+)', re.sub(r'[,.]”', '”', p))
    got = [g.strip().replace(' ', '_') for g in got]
    return [g for g in got if g in names]


# words that explain what the page has already shown (house style, rule 20). Some of them are needed: many of them never are
NOSE = r'\b(you can tell|you could tell|that is why|that is because|does not want (?:you|anybody|to)|(?:it|he|she) means|it means|you understand|(?:is|was) (?:ashamed|afraid|frightened|relieved|jealous|proud) (?:of|that|because)|because (?:he|she|it|they) (?:is|are|was|were) (?:afraid|ashamed|sorry|kind|proud|that sort)|he knows (?:it|that)|she knows (?:it|that)|as if to)\b'


def main():
    say = {'plain': set(), 'full': set(), 'let': set()}
    for l in (ROOT / 'sealed/voices.txt').read_text().split('\n'):
        k, *v = l.split() or ['']
        if k in say: say[k] |= set(v)
    names, n, run, strung, wrong, nose = say['plain'] | say['full'], [], [], [], [], []
    for code, drawn, paras, picks in pages():
        r = worst = 0
        for p in paras:
            for b in beats(p):
                if b: n.append(b)
                r = r + 1 if 0 < b <= 8 else 0; worst = max(worst, r)
            t = re.sub(r'“[^”]*”', '“ ”', p)
            for s in re.split(r'(?<=[.?])\s+', t):
                if len(re.findall(r'\band\b', s)) >= 5: strung.append(code)
            for m in re.finditer(NOSE, t): nose.append((code, 'explains', m[0]))
            if code not in say['let'] and re.search(SHORT, t): wrong.append((code, 'the telling', re.search(SHORT, t)[0]))
            for w in set(who(p, names)) if code not in say['let'] else ():
                spoken = ' '.join(re.findall(r'“([^”]*)”', re.sub(r'‘[^’]*’(?!\w)', '', p)))
                m = re.search(SHORT if w in say['full'] else LONG, spoken)
                if m: wrong.append((code, w, m[0]))
        for q in picks:
            m = re.search(LONG, q) if q.startswith('“') else None
            if m: wrong.append((code, 'an answer', m[0]))
        if worst >= 4 and not drawn: run.append(code)
    print('the telling: %.1f words to a sentence (it was 10.3 before 0.8.0), %d in 100 of them under 6, %d over 19' % (sum(n) / len(n), 100 * sum(k < 6 for k in n) / len(n), 100 * sum(k > 19 for k in n) / len(n)))
    print('four or more short ones in a row: %d pages: %s' % (len(run), ' '.join(run)))
    print('strung together with five ands: %s' % (' '.join(strung) or 'none'))
    print('out of their own voice: %d: %s' % (len(wrong), ' '.join(sorted({c for c, _w, _t in wrong}))))
    print('explains itself, perhaps: %d places: %s' % (len(nose), ' '.join(dict.fromkeys(c for c, _w, _t in nose))))
    if SHOW:
        for x in wrong + nose: print('  %s  %s: %s' % x)
    return sum(n) / len(n) < 11.5 or len(run) > 12 or len(strung) > 2 or bool(wrong) or len(nose) > 20


if __name__ == '__main__': sys.exit(main())
