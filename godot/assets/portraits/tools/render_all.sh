#!/usr/bin/env bash
# Render raw half-body portraits for every cast member with an MPFB portrait source (one Blender at a time).
cd C:/Projects/Personal/Games/mercy/godot/blender
S="C:/Users/Jared King/AppData/Local/hermes/cache/scratch"
for C in elias tomas mira anselm; do
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b portrait_src/${C}_portrait_src.blend --python ../assets/portraits/tools/render_portraits_blender.py -- $C "$S/portraits_raw/$C" > "$S/bl_$C.log" 2>&1
  echo "$C done $(grep -c PORTRAIT "$S/bl_$C.log") $(grep -c Traceback "$S/bl_$C.log")"
done
