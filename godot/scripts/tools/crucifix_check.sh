#!/usr/bin/env bash
# Render the wayside-crucifix check views off-screen and tile them into sheet.png.
# usage: bash scripts/tools/crucifix_check.sh <out_dir>
set -u
cd "$(dirname "$0")/../.."
G="C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe"
O="$1"
timeout 200 "$G" --path . --position 10000,10000 --resolution 1000x1000 -s res://scripts/debug/crucifix_preview.gd -- "out=$O" 2>&1 | grep -E "ERROR|SAVED|SCRIPT" | head -12
cd "$O" && py -c "
from PIL import Image
ims=[Image.open(f'crucifix_{n}.png').convert('RGB').resize((500,500)) for n in ['full','corpus','three_q','side']]
s=Image.new('RGB',(1000,1000));[s.paste(im,((i%2)*500,(i//2)*500)) for i,im in enumerate(ims)];s.save('sheet.png')"
