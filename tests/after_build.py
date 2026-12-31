"""Everything a script can look for after a build, one thing after another (docs/checks.md). Prints codes and numbers only.

    python3 tests/after_build.py [lab|given] [quick]

Both apps have to be built already. The long tests take about a quarter of an hour, one at a time: two of them together run out of memory.
"""
import collections, json, re, shutil, subprocess, sys, tempfile, time
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / 'tests'), str(ROOT / 'tools')]
APPS = [a for a in ('lab', 'given') if a in sys.argv] or ['lab', 'given']
QUICK = 'quick' in sys.argv
KIT = next((p for p in (ROOT.parent / 'xteinkstuff', ROOT.parent / 'jdfree3/xteinkstuff') if p.exists()), None)
bad = []


def say(ok, what, more=''):
    print('%-5s %s%s' % ('ok' if ok else 'FAULT', what, ': ' + more if more else ''), flush=True)
    if not ok: bad.append(what)


def run(name, *cmd):
    t = time.time(); r = subprocess.run([sys.executable, *cmd], cwd=ROOT, capture_output=True, text=True)
    last = (r.stdout.strip().split('\n') or [''])[-1] if r.returncode == 0 else (r.stderr.strip().split('\n') or [''])[-1]
    say(r.returncode == 0, name, '%s (%d s)' % (last[:110], time.time() - t))


def twice():
    """two functions with one name in the same module: the second takes the place of the first, and nothing says so"""
    said = []
    for f in sorted((ROOT / 'engine').glob('*.lua')) + sorted((ROOT / 'apps').glob('*/app/src/*.lua')) + sorted((ROOT / 'sealed/data').glob('*.lua')):
        t = f.read_text()
        names = re.findall(r'^(?:local )?function ([\w.:]+)\(', t, re.M) + re.findall(r'^(\w\.\w+) = (?:\{|function)', t, re.M)
        said += ['%s in %s' % (n, f.name if 'sealed' not in str(f) else 'a sealed file') for n, k in collections.Counter(names).items() if k > 1 and not re.match(r'[GLDC]\.', n)]
    everywhere = collections.Counter(n for f in (ROOT / 'engine').glob('*.lua') for n in set(re.findall(r'^function (F\.\w+)\(', f.read_text(), re.M)))
    said += ['%s in two modules' % n for n, k in everywhere.items() if k > 1]
    say(not said, 'no two functions with one name', ', '.join(said))


def packed(app):
    """what is about to be sent: its version, its names, and what a package may hold"""
    home = ROOT / 'apps' / app; m = json.loads((home / 'app/manifest.json').read_text()); name = '%s %s' % (m['display_name'], m['version'])
    files = sorted(p.name for p in home.glob('*.xtapp')) + sorted(p.name for p in home.glob('*.png'))
    say(files == [name + '.xtapp', name + ' preview.png'], name + ', package and preview and nothing older', '' if files == [name + '.xtapp', name + ' preview.png'] else ', '.join(files))
    code = sum(p.stat().st_size for p in (home / 'build').glob('*.lua')); data = [p for p in (home / 'build/data').rglob('*') if p.is_file()]
    size = (home / (name + '.xtapp')).stat().st_size if (home / (name + '.xtapp')).exists() else 0
    say(code <= 505 * 1024 and len(data) <= 124 and 0 < size <= 10.4e6, name + ', room', '%d of 512 KB of code, %d of 128 files, %.1f of 10.3 MB' % (code // 1024, len(data), size / 1e6))
    say(m['app_id'] == {'lab': 'givenlab', 'given': 'givenname'}[app], name + ', app_id')
    return m['version']


def before(version):
    """the commit of the last game he was sent that is not this one"""
    for c in subprocess.run(['git', 'log', '--format=%H', '--', 'apps/given/app/manifest.json'], cwd=ROOT, capture_output=True, text=True).stdout.split():
        v = json.loads(subprocess.run(['git', 'show', c + ':apps/given/app/manifest.json'], cwd=ROOT, capture_output=True, text=True).stdout)['version']
        if v != version: return c, v
    return None, None


def old_saves(version):
    """a telling begun in the version he has goes on in this one: on a page, on the road, and in the middle of a fight"""
    c, v = before(version)
    if not c or not KIT: say(False, 'saves of the last version', 'no last version, or no XteinkStuff beside this folder'); return
    old = Path(tempfile.mkdtemp(prefix='given_old_'))
    try:
        t = subprocess.run(['git', 'archive', c], cwd=ROOT, capture_output=True).stdout
        subprocess.run(['tar', 'x', '-C', str(old)], input=t, check=True)
        subprocess.run([sys.executable, 'tools/workshop.py', 'open'], cwd=old, capture_output=True)
        r = subprocess.run([sys.executable, str(KIT / 'tools/build_app.py'), 'apps/given', '--no-pack'], cwd=old, capture_output=True, text=True)
        if r.returncode: say(False, 'saves of ' + v, 'it could not be built again'); return
        import shelf_test as s
        n = 0
        for mode in ('page', 'road', 'fight'):
            for t in ('harpoon', 'bone', 'pilot', 'tide', 'lead'):
                h = s.PC(str(old / 'apps/given/build'), native=s.ALL); s.born(h, 2, 'selk', t); A = h.api; A.T.join(s.JOIN[0])
                if mode == 'fight': s.brink(h); s.press(h, -1); s.press(h, -1); h.run(1500); assert A.screen() == 'fight'
                if mode == 'road': s.show(h, s.KNOW['last'][0]) if 'last' in s.KNOW else s.show(h, 'HO01')
                at = A.B.S.at; h.G.on_leave()
                g = s.PC(s.BUILD, native=s.ALL, store=h.store, start=h.now); B = g.api
                assert B.B.S and B.B.S.at == at and B.T.S.me.trade == t, (mode, t)
                s.press(g, 1); g.shot()
                if B.L.screen == 'recap': s.press(g, -1); g.shot()
                assert mode != 'fight' or B.screen() == 'fight', (mode, t, B.screen())
                if mode == 'fight': g.tap(90, 610); g.shot()
                else: s.press(g, -1); g.shot()
                g.trouble(); n += 1
        say(True, 'saves of ' + v, '%d opened and played on' % n)
    except Exception as e: say(False, 'saves of ' + v, repr(e)[:160])
    finally: shutil.rmtree(old, ignore_errors=True)


run('the pages', 'tools/scenes.py', 'check'); run('choices that change nothing', 'tools/choices.py'); run('the rhythm, and who shortens their words', 'tools/rhythm.py'); run('he and she have somebody to point to', 'tools/whom.py'); run('the seal', 'tools/check_seal.py'); twice()
versions = {a: packed(a) for a in APPS}
if 'given' in APPS: old_saves(versions['given'])
if not QUICK:
    if 'lab' in APPS: run('lab_test', 'tests/lab_test.py'); run('day_test', 'tests/day_test.py')
    if 'given' in APPS: run('given_test', 'tests/given_test.py'); run('shelf_test', 'tests/shelf_test.py')
print('\n%s. Now go down the second table of docs/checks.md by eye%s' % ('Nothing found' if not bad else '%d faults: %s' % (len(bad), '; '.join(bad)), '' if not QUICK else ', and run the long tests'))
sys.exit(bool(bad))
