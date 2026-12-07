#!/usr/bin/env bash
# Build + render + contact-sheet one MERCY character.  Usage: tools/run_char.sh elias
set -e
cd "$(dirname "$0")/.."
B="C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
C="$1"
mkdir -p logs
S="scripts/build_$C.py"; [ -f "$S" ] || S="scripts/build_cast.py"
"$B" -b --factory-startup --python "$S" -- "$C" --no-render > "logs/$C.build.log" 2>&1
grep -E "Traceback|Error:|CTX|HEIGHT|REPORT|EXPORTED" "logs/$C.build.log" | grep -v "^\[" || true
"$B" -b "$C.blend" --python scripts/render_char.py -- "$C" > "logs/$C.render.log" 2>&1
grep -E "Traceback|Error" "logs/$C.render.log" || true
python scripts/contact_sheet.py "$C"
"$B" -b "portrait_src/${C}_portrait_src.blend" --python scripts/portraits.py -- "$C" > "logs/$C.portraits.log" 2>&1
grep -E "Traceback|Error|MISSING|PORTRAIT|refit failed|UNITS" "logs/$C.portraits.log" | grep -v "^\[" || true
