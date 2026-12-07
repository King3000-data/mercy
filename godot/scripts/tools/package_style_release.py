"""Package only the verified binaries and notices; verify CRC and extracted hashes."""
from pathlib import Path
import shutil,zipfile,hashlib,json
root=Path(__file__).resolve().parents[2]
dist=root/'builds/windows-v0.2'; dest=root/'builds/MERCY-windows-v0.2.zip'
shutil.copy2(root/'CREDITS.md',dist/'CREDITS.md')
shutil.copy2(root/'assets/fonts/OFL-GrenzeGotisch.txt',dist/'OFL-GrenzeGotisch.txt')
names=['MERCY.exe','MERCY.pck','README.txt','CREDITS.md','OFL-GrenzeGotisch.txt']
expected=['MERCY-v0.2/'+n for n in names]
verified=json.loads((root/'docs/style-v02-evidence.json').read_text())['binaries']
for n in ['MERCY.exe','MERCY.pck']:
 assert hashlib.sha256((dist/n).read_bytes()).hexdigest()==verified[n]['sha256'],'Runtime changed since verification'
with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for n in names:z.write(dist/n,'MERCY-v0.2/'+n)
unpack=Path('C:/Users/Jared King/AppData/Local/hermes/cache/scratch/style-belmont/package-verify')
with zipfile.ZipFile(dest) as z:
 assert sorted(z.namelist())==sorted(expected)
 assert z.testzip() is None
 z.extractall(unpack)
for n in names:
 assert hashlib.sha256((dist/n).read_bytes()).digest()==hashlib.sha256((unpack/'MERCY-v0.2'/n).read_bytes()).digest(),n
result={'archive':str(dest),'bytes':dest.stat().st_size,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'members':expected,'crc':'PASS','extracted_bytes_match':True,'extracted_executable':str(unpack/'MERCY-v0.2/MERCY.exe')}
(root/'docs/style-package-evidence.json').write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
