#!/usr/bin/env bash
# Run the lookdev scene offscreen (window parked at 10000,10000). Usage: run_godot.sh <res WxH> <timeout s> -- user args...
GODOT="C:/Users/Jared King/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe"
RES="$1"; shift
TO="$1"; shift
timeout "$TO" "$GODOT" --path C:/Projects/Personal/Games/mercy/godot --position 10000,10000 --resolution "$RES" res://scenes/lookdev/lookdev_shot.tscn "$@" 2>&1
