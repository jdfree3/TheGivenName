"""Bots play the Lab's fights by the thousand, straight on the rules. python3 tests/fights.py [games]"""
import sys, collections
from pathlib import Path
from lupa import lua55
ROOT = Path(__file__).resolve().parent.parent


FIGHTS = ['low', 'light', 'butts', 'hole', 'rent']           # the last three are met on the way


def load():
    L = lua55.LuaRuntime(unpack_returned_tuples=True, encoding='latin-1')
    L.execute('collectgarbage=nil utf8=nil local got={} local where=... ')
    L.globals().src = lambda n: next(p.read_bytes().decode('latin-1') for p in (ROOT / 'engine' / (n + '.lua'), ROOT / 'apps/lab/app/src' / (n + '.lua'), ROOT / 'apps/lab/build/src' / (n + '.lua')) if p.exists())
    L.execute('GOT={} function require(n) if GOT[n]==nil then local f=assert(load(src(n),"="..n)) local v=f() GOT[n]=v==nil and true or v end return GOT[n] end')
    L.globals().bot = (ROOT / 'tests/bot.lua').read_text()
    L.execute('kit={} ctx={} F=require("fight") C=require("cast") for k,f in pairs(require("day").fights) do C.fights[k]=f f.bag={bandage=2,pitch=1,oil=1} end B=assert(load(bot,"=bot"))(F)')
    return L


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    only = sys.argv[2:]
    L = load()
    play = L.eval('function(f,d,s,st) return B.play(C.fights[f],d,s,st) end')
    for fight in FIGHTS:
        for depth in (1, 2, 3):
            for style in ('good', 'plain', 'novice', 'talker', 'random'):
                if only and not (({fight} & set(only) or not set(FIGHTS) & set(only)) and ({str(depth)} & set(only) or not {'1', '2', '3'} & set(only)) and ({style} & set(only) or not {'good', 'plain', 'novice', 'talker', 'random'} & set(only))):
                    continue
                if depth != 2 and style in ('talker', 'random'):
                    continue
                c, rounds, taps, dead, left, fell = collections.Counter(), [], [], 0, 0, 0
                used = collections.Counter()
                m = n if style != 'random' else n
                for s in range(m):
                    over, r, t, d, l, f, _ = play(fight, depth, 1000 + s * 7919, style)
                    c[over] += 1; rounds.append(r); taps.append(t); dead += d; left += l; fell += f
                    used.update({k: v for k, v in L.eval('B.used').items()})
                rounds.sort()
                print(flush=True, end='') or print('%-5s depth %d %-7s won %3d%%  long %2d  rounds %d/%d/%d  taps %3d  fell %.1f  killed %.1f left %.1f' % (
                    fight, depth, style, 100 * c['won'] / m, c['long'], rounds[m // 10], rounds[m // 2], rounds[m * 9 // 10], sum(taps) / m, fell / m, dead / m, left / m),
                    ' '.join('%s %.1f' % (k, v / m) for k, v in used.most_common(9)) if style == 'good' else '')


if __name__ == '__main__':
    main()
