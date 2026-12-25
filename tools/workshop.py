#!/usr/bin/env python3
"""The art and mockup sources, kept as one archive so that no file name gives a late scene away.

    python3 tools/workshop.py open     unpack sealed/workshop.zip into sealed/workshop (ignored by git)
    python3 tools/workshop.py pack     write sealed/workshop back into the archive
"""
import sys, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / 'sealed'
FOLDER, ARCHIVE = ROOT / 'workshop', ROOT / 'workshop.zip'
SKIP_DIRS = {'shots', '__pycache__'}


def keep(p):
    rel = p.relative_to(FOLDER)
    if not p.is_file() or SKIP_DIRS & set(rel.parts):
        return False
    if rel.parts[0] == 'out':
        return p.suffix == '.json'
    if rel.parts[0] == 'art':
        return p.suffix in ('.c', '.h', '.py')
    return True


if sys.argv[1:] == ['open']:
    if FOLDER.exists():
        sys.exit('sealed/workshop is already there: pack it or move it first')
    with zipfile.ZipFile(ARCHIVE) as z:
        z.extractall(FOLDER)
    (FOLDER / 'out/d').mkdir(parents=True, exist_ok=True)
elif sys.argv[1:] == ['pack']:
    files = sorted(p for p in FOLDER.rglob('*') if keep(p))
    with zipfile.ZipFile(ARCHIVE, 'w', zipfile.ZIP_DEFLATED) as z:
        for p in files:
            info = zipfile.ZipInfo(str(p.relative_to(FOLDER)), (2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, p.read_bytes())
    print(len(files), 'files,', ARCHIVE.stat().st_size, 'bytes')
else:
    sys.exit(__doc__)
