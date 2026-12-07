"""Package v0.2b: verified binaries + notices; check hashes against the native-verified build, CRC, extract-verify."""
from pathlib import Path
import shutil, zipfile, hashlib, json
root = Path(__file__).resolve().parents[2]
dist = root / 'builds/windows-v0.2b'
dest = root / 'builds/MERCY-windows-v0.2b.zip'
shutil.copy2(root / 'CREDITS.md', dist / 'CREDITS.md')
shutil.copy2(root / 'assets/fonts/OFL-GrenzeGotisch.txt', dist / 'OFL-GrenzeGotisch.txt')
names = ['MERCY.exe', 'MERCY.pck', 'README.txt', 'CREDITS.md', 'OFL-GrenzeGotisch.txt']
expected = ['MERCY-v0.2b/' + n for n in names]
ev_path = root / 'docs/style-v02b-evidence.json'
ev = json.loads(ev_path.read_text())
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
if 'binaries' not in ev:
    # first run right after native verification: record the verified runtime hashes
    ev['binaries'] = {n: {'sha256': sha(dist / n), 'bytes': (dist / n).stat().st_size} for n in ['MERCY.exe', 'MERCY.pck']}
    ev_path.write_text(json.dumps(ev, indent=2))
for n in ['MERCY.exe', 'MERCY.pck']:
    assert sha(dist / n) == ev['binaries'][n]['sha256'], 'Runtime changed since verification'
with zipfile.ZipFile(dest, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for n in names:
        z.write(dist / n, 'MERCY-v0.2b/' + n)
unpack = Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/package-verify-v02b')
if unpack.exists():
    shutil.rmtree(unpack)
with zipfile.ZipFile(dest) as z:
    assert sorted(z.namelist()) == sorted(expected)
    assert z.testzip() is None
    z.extractall(unpack)
for n in names:
    assert sha(dist / n) == sha(unpack / 'MERCY-v0.2b' / n), n
result = {'archive': str(dest), 'bytes': dest.stat().st_size, 'sha256': sha(dest), 'members': expected, 'crc': 'PASS',
          'extracted_bytes_match': True, 'extracted_executable': str(unpack / 'MERCY-v0.2b/MERCY.exe')}
(root / 'docs/style-package-evidence-v02b.json').write_text(json.dumps(result, indent=2))
print(json.dumps(result, indent=2))
