#!/bin/bash
# render_set.sh <who> <outdir>  : full dialogue-portrait set for one character via the 3-D portrait studio
#   <outdir>/{neutral,anger,fear,grief,resolve,prayer}.png (+ _blink for all but prayer), hud.png, hud_hurt.png
# Renders run off-screen (--position 10000,10000), never --headless. 2-D finish = tools/finish.py.
who=$1; out=$2
G="C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe"
T="C:/Projects/Personal/Games/mercy/godot/assets/portraits/tools"
raw="$out/_raw"; mkdir -p "$raw"
cd C:/Projects/Personal/Games/mercy/godot
for e in neutral anger fear grief resolve prayer; do
  timeout 240 "$G" --path . --position 10000,10000 res://scenes/debug/portrait_studio.tscn -- who=$who expr=$e w=1600 h=2000 out="$raw/$e.png" 2>&1 | grep -E "SAVED|ERROR" | head -3
  py -3.12 "$T/finish.py" "$raw/$e.png" "$out/$e.png" --size 800x1000 --ink 5
  if [ "$e" != "prayer" ]; then py -3.12 "$T/finish.py" "$raw/$e.png" "$out/${e}_blink.png" --size 800x1000 --ink 5 --blink 2; fi
done
py -3.12 "$T/finish.py" "$raw/neutral.png" "$raw/_n.png" --ink 5 --hud "$out/hud.png"
py -3.12 "$T/finish.py" "$raw/grief.png" "$raw/_g.png" --ink 5 --hud "$out/hud_hurt.png"
ls "$out"
