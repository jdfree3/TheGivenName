"""Every trade and every people, by the thousand, on the rules alone. The same party, the same places and the same dice for each of
them, so that what is different is them.

    python3 tests/tourney.py trades|peoples [games a cell] [names ...]      in the Lab's places, levels 1 to 10
    python3 tests/tourney.py game [games a cell]                             in the game's own fights: trades, and then peoples

A cell is a trade (or a people) at one level, one depth, played one way. able: thinks. novice: presses the first button.
"""
import collections, multiprocessing, sys, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights
PLACES = ['slip', 'low', 'light', 'under', 'stair', 'shift', 'lend', 'guests']
LEVELS = (1, 3, 6, 10)
SETS = [('able', 3), ('novice', 3), ('novice', 2)]
HARD = {'able': 1.9}                               # somebody who thinks wins everything there is: for them the foes are this much stronger
L = None


def start():
    global L, GO
    L = fights.load()
    L.execute("B.aloud = require('aloud') B.tally = true")
    GO = L.eval('''function(o, f, d, s, st, hard)
      local q = { trade = o.trade, way = o.way, school = o.school, level = o.level, friends = o.friends, all = false }
      C.PEOPLE.you.people = o.people
      C.drill(q)
      local F = require('fight') if F.rebase then F.rebase() end
      local over, r, taps, dead, left, fell, S = (function() local def = C.hall_fight(f, q); def.soft = (def.soft or 1) * hard; return B.play(def, d, s, st) end)()
      local hp, max, me = 0, 0, nil
      for _, u in ipairs(S.units) do if u.side == 1 then max = max + u.max; if not u.under and (not u.gone or u.gone == 'out') then hp = hp + u.hp end if u.kind == 'you' then me = u end end end
      return over, r, fell, hp / max, S.tally[me.id] or 0, me.fell or 0
    end''')


def cell(job):
    o, style, depth, n, seed = job
    won = rounds = fell = hp = mine = down = 0
    for i in range(n):
        q = L.table(trade=o['trade'], way=o.get('way'), school=o.get('school'), level=o['level'], friends=i % 5 + 1, people=o.get('people'))
        over, r, f, h, m, d = GO(q, PLACES[(i // 5 + i) % len(PLACES)], depth, seed + i * 977, style, HARD.get(style, 1))
        won += over == 'won'; rounds += r; fell += f; hp += h; mine += m; down += d
    return job, (won / n, rounds / n, fell / n, hp / n, mine / n, down / n)


def run(jobs):
    with multiprocessing.Pool(2, start) as p:
        return dict((tuple(sorted(j[0].items())) + j[1:3], r) for j, r in p.imap_unordered(cell, jobs))


def game_start():
    global L
    import shelf_fights
    L = shelf_fights.load()
    L.globals().soft = L.eval('''(function() local was = {} return function(by) for k, f in pairs(C.fights) do was[k] = was[k] or f.soft or 1; f.soft = was[k] * by end end end)()''')


def game_cell(job):
    o, style, depth, n, seed = job
    won = rounds = fell = hp = 0
    L.globals().soft(HARD.get(style, 1))
    for i in range(n):
        over, r, _k, _d, _l, f, S = L.globals().run(o['fight'], depth, seed + i * 977, style, o['people'], o['trade'], o['who'], o['level'])
        a = b = 0
        for u in S.units.values():
            if u.side == 1:
                a += u.max; b += 0 if u.under or (u.gone and u.gone != 'out') else u.hp
        won += over == 'won'; rounds += r; fell += f; hp += b / a
    return job, (won / n, rounds / n, fell / n, hp / n, 0, 0)


def score(r):                                      # one number: winning is most of it, then how whole everybody is afterward
    return 100 * r[0] + 30 * r[3] - 4 * r[2]


def table(title, names, cells, sets):
    """names: rows. cells(name, set) -> list of results to be averaged"""
    print(title)
    print('%-22s' % '' + ''.join('%-31s' % ('%s, depth %d' % s) for s in sets) + '  all')
    rows = []
    for n in names:
        l, tot = '', 0
        for s in sets:
            rs = cells(n, s); r = [sum(x) / len(rs) for x in zip(*rs)]
            sc = score(r); tot += sc * (2 if s[0] == 'able' else 1) / (len(sets) + 1)
            l += '%3d%% fell %.1f life %2d%% mine %2d ' % (100 * r[0], r[2], 100 * r[3], r[4]) + '   '
        rows.append((tot, n, l))
    mid = sum(r[0] for r in rows) / len(rows)
    for tot, n, l in sorted(rows, reverse=True):
        print('%-22s%s %+5.1f' % (n, l, tot - mid))
    print('spread %.1f\n' % (max(r[0] for r in rows) - min(r[0] for r in rows)), flush=True)


def main():
    what, a = sys.argv[1], sys.argv[2:]
    n = int(a[0]) if a and a[0].isdigit() else 40
    names = [x for x in a if not x.isdigit()]
    t = time.time(); start()                       # the names, whichever it is
    trades = [x for x in L.eval('C.TRADES').values()]
    ways = {x: list(L.eval('function(t) return table.unpack(F.TRADES[t].ways) end')(x)) for x in trades}
    if what == 'trades':
        only = names or trades
        jobs = [(dict(trade=x, way=w, level=lv), st, d, n // (1 if lv < 3 else 2), 700) for x in only for lv in LEVELS for w in (ways[x][:1] if lv < 3 else ways[x]) for st, d in SETS]
        res = run(jobs)
        for lv in LEVELS:
            table('Level %d' % lv, only, lambda x, s: [r for k, r in res.items() if ('trade', x) in k and ('level', lv) in k and k[-2:] == s], SETS)
        table('All levels', only, lambda x, s: [r for k, r in res.items() if ('trade', x) in k and k[-2:] == s], SETS)
        table('Callings, levels 3 to 10', [w for x in only for w in ways[x]], lambda w, s: [r for k, r in res.items() if ('way', w) in k and ('level', 1) not in k and k[-2:] == s], SETS)
    if what == 'peoples':
        only = names or list(L.eval("require('people').PEOPLE").keys())
        jobs = [(dict(trade=x, level=lv, people=p), st, d, n, 700) for p in only for x in trades for lv in (1, 3, 6) for st, d in SETS]
        res = run(jobs)
        table('Peoples, every trade, levels 1, 3 and 6', only, lambda x, s: [r for k, r in res.items() if ('people', x) in k and k[-2:] == s], SETS)
    if what == 'game':
        import shelf_fights as sf
        rows = next(l.split()[1:] for l in (sf.ROOT / 'sealed/data/test.txt').read_text().split('\n') if l.startswith('fights '))
        jobs = []
        for row in rows:
            fight, level, *who = row.split('/')
            jobs += [(dict(trade=x, people=p, fight=fight, level=int(level), who=' '.join(who)), st, d, n, 900) for x in sf.TRADES for p in sf.PEOPLES for st, d in SETS]
        with multiprocessing.Pool(2, game_start) as pool:
            res = dict((tuple(sorted(j[0].items())) + j[1:3], r) for j, r in pool.imap_unordered(game_cell, jobs, 4))
        for i, row in enumerate(rows, 1):
            table('F%d' % i, sf.TRADES, lambda x, s: [r for k, r in res.items() if ('trade', x) in k and ('fight', row.split('/')[0]) in k and k[-2:] == s], SETS)
        table('Trades, all four', sf.TRADES, lambda x, s: [r for k, r in res.items() if ('trade', x) in k and k[-2:] == s], SETS)
        table('Peoples, all four', sf.PEOPLES, lambda x, s: [r for k, r in res.items() if ('people', x) in k and k[-2:] == s], SETS)
    print('%d seconds' % (time.time() - t))


if __name__ == '__main__':
    main()
