#!/usr/bin/env bash
# Character QA: copy current GLBs into the scratch Godot project, import, and render
# rest + 7 extreme poses x front/side/back/3-4 for every character and every Elias outfit.
# Usage: bash godot/blender/tools/qa_all.sh [rt_project_dir]
set -u
HERE="$(cygpath -m "$(cd "$(dirname "$0")" && pwd)")"
GD="$(cygpath -m "$(cd "$HERE/../.." && pwd)")"
RT="$(cygpath -m "${1:-$LOCALAPPDATA/hermes/cache/scratch/artist/rt}")"
G="${GODOT:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe}"
A="$GD/assets/characters"; R="$GD/blender/renders/qa"; mkdir -p "$R" "$RT/assets/characters/elias" "$RT/assets/characters/shaders" "$RT/assets/characters/anims"
cp "$A"/anims/ual_humanoid.res "$RT/assets/characters/anims/"; cp "$A"/shaders/*.gdshader "$RT/assets/characters/shaders/"
cp "$A"/elias/*.gd "$A"/elias/elias_sockets.json "$A"/elias/elias_modular.glb "$RT/assets/characters/elias/" 2>/dev/null
for c in elias tomas mira anselm; do
  N="$(echo ${c:0:1} | tr a-z A-Z)${c:1}"
  cp "$A/$c/$c.glb" "$RT/$c.glb"; python "$HERE/godot_bonemap.py" "$RT/$c.glb" "$N/Skeleton3D" >/dev/null
done
python "$HERE/godot_bonemap.py" "$RT/assets/characters/elias/elias_modular.glb" "Elias/Skeleton3D" >/dev/null
cp "$HERE/qa_poses.gd" "$RT/"
cd "$RT" && "$G" --headless --path . --import > qa_import.log 2>&1
run() { # name glb [look_json]
  timeout 300 "$G" --path . --script qa_poses.gd -- "$2" "$R/$1_qa.png" ${3:+"$3"} > "qa_$1.log" 2>&1
  grep -hE "QA_SHEET|SCRIPT ERROR|Parse Error" "qa_$1.log" | head -2
  python - "$R/$1_qa.png" <<'EOF'
import sys
from PIL import Image
p = sys.argv[1]; im = Image.open(p); w, h = im.size
im.crop((0, 0, w, h // 2)).save(p[:-4] + "_a.png"); im.crop((0, h // 2, w, h)).save(p[:-4] + "_b.png")
EOF
}
for c in tomas mira anselm elias; do run "$c" "res://$c.glb"; done
M="res://assets/characters/elias/elias_modular.glb"
run elias_mail_surcoat "$M" '{"armour":2,"over":2,"sword_belt":true,"boots":true,"gloves":true,"coif":true}'
run elias_gambeson_cloak "$M" '{"armour":1,"over":1,"sword_belt":true,"boots":true}'
run elias_mail_cloak_dark "$M" '{"armour":2,"over":1,"sword_belt":true,"boots":true,"morality":-0.8}'
run elias_tunic_surcoat "$M" '{"armour":0,"over":2,"sword_belt":true}'
run elias_penitent "$M" '{"penitent":true,"scars":1.0}'
