#!/bin/bash
# Subscription generation: accept only this session's PNG. Never edit during a run.
set -u
cd "$(dirname "$0")" || exit 1
[ ! -f HOLD ] || { echo 'HOLD: generation disabled'; exit 4; }
mkdir -p out logs
name="$1"; pf="$2"; shift 2
while tasklist 2>/dev/null | grep -qi 'codex.exe'; do
  [ ! -f HOLD ] || exit 4
  echo "waiting for other codex"; sleep 15
done
[ ! -f HOLD ] || exit 4
prompt="$(tr -d '\r' < "$pf")"
args=(); for r in "$@"; do args+=(-i "$r"); done
echo "== $name $(date +%T)"
timeout 900 codex exec --skip-git-repo-check "Use your image generation tool to create exactly one square (1:1) image. Do not write code to draw it. Prompt: ${prompt}" "${args[@]}" > "logs/${name}.txt" 2>&1 < /dev/null
if grep -qi 'usage limit\|quota exceeded\|rate limit\|limit reached\|too many requests' "logs/$name.txt"; then echo "STOP quota $name"; exit 3; fi
py -3.12 - "$name" <<'PY'
import pathlib,re,sys,shutil
name=sys.argv[1]
s=pathlib.Path('logs',name+'.txt').read_text(errors='replace')
m=re.search(r'session id:\s*([\w-]+)',s)
files=list((pathlib.Path.home()/'.codex/generated_images'/m[1]).glob('*.png')) if m else []
if len(files)!=1:
 print('FAIL',name,'session images',len(files));sys.exit(2)
shutil.copy2(files[0],pathlib.Path('out',name+'.png'))
print('ok',name,'<-',files[0])
PY
exit $?