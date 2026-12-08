#!/usr/bin/env bash
# Capture the standard look stations for one or more worlds off-screen and build A/B sheets.
#   bash scripts/tools/look_ab.sh <outdir> [worlds...]   (default worlds: painted drawn)
set -u
G="${GODOT:-C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe}"
OUT="$1"; shift
WORLDS="${*:-painted drawn}"
STATIONS="${STATIONS:-a_gate:8 b_porta:30 c_street:47 d_tomas:70 e_piazza:92 f_lane:165 g_wall:205}"
cd "$(dirname "$0")/../.."
for w in $WORLDS; do
  for s in $STATIONS; do
    n="${s%%:*}"; u="${s##*:}"
    timeout 120 "$G" --path . --position 10000,10000 --resolution 1600x900 --audio-driver Dummy \
      -s res://scripts/debug/look_shots.gd -- out="$OUT/$w" lookname="$n" warp="$u" world="$w" 2>&1 | grep -E "LOOKSHOT|SHADER ERROR|SCRIPT ERROR|STYLE_DRESSING"
  done
done
