"""Bots in the drill hall: every trade, both ways it can turn, every school, at four levels, straight on the rules.

    python3 tests/halls.py [games] [style] [trade ...] [place ...] [depth4]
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
    every = list(L.eval('C.HALLS').values()); L.execute("B.aloud = require('aloud')")
    names = [x for x in a if x in every] or every
    deep = next((int(x[5:]) for x in a if x.startswith('depth')), 2)
    trades = [x for x in a if not x.isdigit() and x not in STYLES and x not in every and not x.startswith('depth')] or list(L.eval('C.TRADES').values())
    go = L.eval('''function(o, f, d, s, st) local q = { trade = o.trade, way = o.way, school = o.school, level = o.level, friends = o.friends, all = o.all }
      C.drill(q) local F = require('fight') if F.rebase then F.rebase() end return B.play(C.hall_fight(f, q), d, s, st) end''')
    ways = L.eval('function(t) return table.unpack(F.TRADES[t].ways) end')
    tale = {}; by, used, tot = {}, collections.Counter(), collections.Counter()
    for t in trades:
        for level in (1, 3, 6, 10):
            for w in ways(t)[:1 if level < 3 else 2]:
                c, rounds, fell = collections.Counter(), [], 0
                for i in range(n):
                    o = L.table(trade=t, way=w, school=('lamp', 'bell', 'brine', 'bone')[i % 4], level=level, friends=i % 5 + 1, all=i % 3 == 2)
                    over, r, taps, dead, left, f, _ = go(o, names[i % len(names)], deep, 700 + i * 977, style)
                    by.setdefault(names[i % len(names)], collections.Counter())[over] += 1; c[over] += 1; q = tale.setdefault(names[i % len(names)], [0] * 6); s = _; q[0] += 1; q[1] += r; q[2] += f; q[3] += s['left'] or 0; q[4] += dead; q[5] += left; rounds.append(r); fell += f
                    used.update({k: v for k, v in L.eval('B.used').items()})
                tot.update(c)
                print('%-8s level %-2d %-10s won %3d%%  long %d  rounds %d to %d, usual %d  fell %.1f' % (t, level, w if level > 2 else '', 100 * c['won'] / n, c['long'], min(rounds), max(rounds), sorted(rounds)[n // 2], fell / n), flush=True)
    print(dict(tot))
    print('\n'.join('%-6s %s  rounds %.1f, went under %.1f, left behind %.1f, killed %.1f, went home %.1f' % ((k, dict(v)) + tuple(x / tale[k][0] for x in tale[k][1:])) for k, v in by.items()))
    all_ = set(L.eval('F.SKILL').keys())
    print('never used:', ' '.join(sorted(all_ - set(used) - {'whack', 'hew', 'trip', 'cut'})))
    print('used most:', ' '.join('%s %d' % x for x in used.most_common(30)))


if __name__ == '__main__':
    main()
