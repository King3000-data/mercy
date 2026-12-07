#!/usr/bin/env bash
# Drawn-Elias iteration loop: paint textures -> install -> Godot import -> off-screen captures.
#   bash iterate.sh <tag> [--final] [--only body,cloak]
# Requires mesh npz from export_mesh_data.py in $SCR/mesh. Captures go to $SCR/<tag>_*.png.
set -e
TAG=${1:-r}; shift || true
HERE="$(cd "$(dirname "$0")" && pwd)"
GODOT_DIR="$HERE/../../../.."
SCR="${DRAW_SCRATCH:-C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw}"
G="${GODOT:-C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe}"
cd "$HERE"
py -3.12 paint_elias.py "$SCR/mesh" "$SCR/tex" "$@" > "$SCR/paint.log" 2>&1
cp "$SCR/tex/"*.png "$HERE/../textures/"
cd "$GODOT_DIR"
"$G" --headless --path . --import > "$SCR/import.log" 2>&1 || true
for spec in "compare:" "face:look=drawn yaw=10" "gameplay:"; do
  shot=${spec%%:*}; extra=${spec#*:}
  "$G" --path . --position 10000,10000 res://scenes/debug/drawn_compare.tscn -- shot=$shot $extra ol=${OL:-1} out="$SCR/${TAG}_$shot.png" 2>&1 | grep -E "SAVED|SCRIPT ERROR|SHADER ERROR|Parse Error" || true
done
