#!/bin/bash
# run all tests headless; extra args forwarded (e.g. -- --only=story)
cd "$(dirname "$0")/.."
"/c/Users/Jared King/AppData/Local/hermes/cache/scratch/godot" --headless --path . --import >/dev/null 2>&1
exec "/c/Users/Jared King/AppData/Local/hermes/cache/scratch/godot" --headless --path . res://tests/runner.tscn "$@"
