import hashlib, os, shutil, sys, zipfile
# usage: package_v04.py  (run from godot/)
root = os.getcwd()
src = os.path.join(root, "builds", "windows")
stage = os.path.join(root, "builds", "windows-v0.4")
readme = sys.argv[1]
os.makedirs(stage, exist_ok=True)
for f in ("MERCY.exe", "MERCY.pck"):
    shutil.copy2(os.path.join(src, f), os.path.join(stage, f))
shutil.copy2(readme, os.path.join(stage, "README.txt"))
shutil.copy2(os.path.join(root, "CREDITS.md"), os.path.join(stage, "CREDITS.md"))
out = os.path.join(root, "builds", "MERCY-windows-v0.4.zip")
if os.path.exists(out):
    os.remove(out)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for f in ("MERCY.exe", "MERCY.pck", "README.txt", "CREDITS.md"):
        z.write(os.path.join(stage, f), "MERCY-v0.4/" + f)
with zipfile.ZipFile(out) as z:
    bad = z.testzip()
    print("ZIP_TEST", "OK" if bad is None else "BAD " + bad)
    for i in z.infolist():
        print("MEMBER", i.filename, i.file_size, "%08x" % i.CRC)
h = hashlib.sha256()
with open(out, "rb") as fh:
    for chunk in iter(lambda: fh.read(1 << 20), b""):
        h.update(chunk)
print("ZIP", out, os.path.getsize(out), "SHA256", h.hexdigest())
for f in ("MERCY.exe", "MERCY.pck"):
    hh = hashlib.sha256(open(os.path.join(stage, f), "rb").read()).hexdigest()
    print("SHA256", f, hh)
