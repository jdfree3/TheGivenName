"""Bots in the drill hall: every trade, both ways it can turn, every school, at four levels, straight on the rules.

    python3 tests/halls.py [games] [style] [trade ...]
"""
import sys, collections
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights
STYLES = ('good', 'plain', 'novice', 'talker', 'random')


def main():
    a = sys.argv[1:]
    n = int(a[0]) if a and a[0].isdigit() else 12
    style = next((x for x in a if x in STYLES), 'good')
    L = fights.load()
    trades = [x for x in a if not x.isdigit() and x not in STYLES] or list(L.eval('C.TRADES').values())
    go = L.eval('''function(o, f, d, s, st) local q = { trade = o.trade, way = o.way, school = o.school, level = o.level, friends = o.friends, all = o.all }
      C.drill(q) local F = require('fight') if F.rebase then F.rebase() end return B.play(C.hall_fight(f, q), d, s, st) end''')
    ways = L.eval('function(t) return table.unpack(F.TRADES[t].ways) end')
    names = list(L.eval('C.HALLS').values()) if L.eval('C.HALLS') else ['low', 'light', 'slip']
    used, tot = collections.Counter(), collections.Counter()
    for t in trades:
        for level in (1, 3, 6, 10):
            for w in ways(t)[:1 if level < 3 else 2]:
                c, rounds, fell = collections.Counter(), [], 0
                for i in range(n):
                    o = L.table(trade=t, way=w, school=('lamp', 'bell', 'brine', 'bone')[i % 4], level=level, friends=i % 5 + 1, all=i % 3 == 2)
                    over, r, taps, dead, left, f, _ = go(o, names[i % len(names)], 2, 700 + i * 977, style)
                    c[over] += 1; rounds.append(r); fell += f
                    used.update({k: v for k, v in L.eval('B.used').items()})
                tot.update(c)
                print('%-8s level %-2d %-10s won %3d%%  long %d  rounds %d to %d, usual %d  fell %.1f' % (t, level, w if level > 2 else '', 100 * c['won'] / n, c['long'], min(rounds), max(rounds), sorted(rounds)[n // 2], fell / n), flush=True)
    print(dict(tot))
    all_ = set(L.eval('F.SKILL').keys())
    print('never used:', ' '.join(sorted(all_ - set(used) - {'whack', 'hew', 'trip', 'cut'})))
    print('used most:', ' '.join('%s %d' % x for x in used.most_common(30)))


if __name__ == '__main__':
    main()
