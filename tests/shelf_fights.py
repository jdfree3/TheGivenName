"""Bots play the game's own fights on the rules alone, with whoever would be there by then. Prints codes and numbers only.

    python3 tests/shelf_fights.py [games] [people=oak] [trade=lamp] [only=4]
"""
import collections, os, sys
from pathlib import Path
from lupa import lua55
ROOT = Path(__file__).resolve().parent.parent


TRADES = ('bell', 'harpoon', 'lamp', 'lead', 'wreck', 'tide', 'bone', 'pilot', 'rain', 'fist')
PEOPLES = ('coast', 'selk', 'oak', 'drowned', 'benthe', 'hermit')


def load():
    L = lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
    L.execute('collectgarbage=nil utf8=nil')
    L.globals().src = lambda n: next(p.read_bytes().decode('latin-1') for p in (ROOT / 'engine' / (n + '.lua'), ROOT / 'apps/given/build/src' / (n + '.lua')) if p.exists())
    L.execute('GOT={} function require(n) if GOT[n]==nil then local f=assert(load(src(n),"="..n)) local v=f() GOT[n]=v==nil and true or v end return GOT[n] end')
    L.globals().bot = (ROOT / 'tests/bot.lua').read_text()
    L.execute('''kit={} ctx={} F=require("gear") C=require("cast") T=require("trip") D=require("day") BK=require("book") B=assert(load(bot,"=bot"))(F)
      function run(id, depth, seed, style, people, trade, with, level)
        BK.S = BK.fresh()
        T.begin(depth, true, { people = people, trade = trade, a = C.TRADE[trade].first, knacks = {} })
        for n in with:gmatch('%a+') do T.join(n) end
        for _ = 2, level do T.rise(1) end
        local f = C.fights[id]
        f.bag = { bandage = 2, pitch = people == 'oak' and 1 or 0, oil = 0 }
        return B.play(T.cast(f), depth, seed, style, T.fighters(f))
      end''')
    return L


def main():
    a = [x for x in sys.argv[1:] if '=' not in x]
    o = dict(x.split('=') for x in sys.argv[1:] if '=' in x)
    n = int(a[0]) if a else 200
    L = load()
    know = collections.defaultdict(list)
    for q in (ROOT / 'sealed/data/test.txt', *(ROOT / 'sealed/next/data').glob('test.txt' if os.environ.get('NEXT') else 'none')):
        for l in q.read_text().split('\n'):
            if l and l[0] != '#': know[l.split()[0]] += l.split()[1:]
    for i, row in enumerate(know['fights'], 1):
        if o.get('only') and int(o['only']) != i: continue
        fight, level, *who = row.split('/')
        for depth in (1, 2, 3):
            for style in ('good', 'plain', 'novice') + (('talker',) if depth == 2 else ()):
                c, rounds, taps, dead, left, fell = collections.Counter(), [], 0, 0, 0, 0
                for s in range(n):
                    p = o.get('people') or PEOPLES[s % 6]
                    t = o.get('trade') or TRADES[s // 6 % 10]
                    over, r, k, d, l, f, _ = L.globals().run(fight, depth, 1000 + s * 7919, style, p, t, ' '.join(who), int(level))
                    c[over] += 1; rounds.append(r); taps += k; dead += d; left += l; fell += f
                rounds.sort()
                print('F%d depth %d %-7s won %3d%%  long %2d  rounds %d/%d/%d  taps %3d  fell %.1f  killed %.1f left %.1f' % (
                    i, depth, style, 100 * c['won'] / n, c['long'], rounds[n // 10], rounds[n // 2], rounds[n * 9 // 10], taps / n, fell / n, dead / n, left / n), flush=True)


if __name__ == '__main__':
    main()
