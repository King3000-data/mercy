# MERCY — session handoff (updated 2026-12-10, Thu 11:35 PM CST)

Read this first in a new chat, then load the `mercy-game-direction` skill.

## Project
- Godot 4.7.2 project: `C:/Projects/Personal/Games/mercy/godot` (repo King3000-data/mercy, branch main).
- v0.5 demo = 1295 prologue: church → chase to gate → Corrado boss (outmatched / turn / mercy choice) → end card.
- Last shipped build: v0.4 at `godot/builds/windows/MERCY.exe`. v0.5 export is stale.
- Old browser build (three.js, reference only) is what https://king3000-data.github.io/mercy/ serves.
- `godot/assets/characters/elias/elias_modular.glb` is local-only — never commit it.

## Where work files live
- `C:/Projects/Personal/Games/mercy-workfiles/` — verified copy of all former Hermes scratch (sheet queue `charts/`, lookdev, HUD faces, FIX/DRAW evidence, SFX). The Hermes scratch copy was auto-pruned; use this folder.
- Character-sheet generator stopped (`charts/STOP`). Restart only ONE: `cd mercy-workfiles/charts && rm -f STOP && bash runner2.sh >> runner.log 2>&1`.
- `mercy-workfiles/RESUME-THURSDAY.md` — short resume list.

## Current focus: Elias (16) model
- Hand-scripted Blender build (`godot/blender/scripts/build_elias_bc.py`, `elias_bc.glb`) plateaued ~5.5–6/10: mask-like face, stiff cloak panels, blocky fists, solid hair, staff crossing the cheek in side view. Rig, cloak motion and animation in-game are fine.
- Full numeric target spec: `docs/pipeline/meshy-elias-spec.md` (proportions, topology, albedo colours, skeleton, skin-weight math, MercyCloth physics params, motion, 7 acceptance tests).
- Meshy input image: `docs/pipeline/elias16_front_input.png`. Jared may generate in Meshy himself; output goes to `godot/assets/characters/elias_meshy/` (not there yet). Free plan = CC BY 4.0 → credit in CREDITS.md if used.
- **Blender is now live-connected via MCP** (server `blender`, add-on "MCP for Blender" 2.3 on localhost:9876; keep all paid AI-generation toggles and keys off). Blender also has **MPFB v2.0.18** (MakeHuman) — candidate base body + rig for Elias.
- Next step agreed: in Blender with Jared watching, either import current Elias for review, or build Elias from an MPFB base body, guided by the spec and bible sheets.

## Open items
Mira m1 (~3/10); cloth left/right asymmetry (0.677 m worst, 86.5% within 3 cm); foot-contact test failures (Elias, Mira, Anselm); Medium perf 16.74 ms avg / 20.51 p95 (re-measure on AC); warm-up barriers; boss polish; church beauty pass; fresh v0.5 export; bible outliers. Details: `docs/FIX-V05-RECOVERY.md`, `docs/FIX-V05-STATUS.md`, `docs/character-bible/RECOVERY-2026-12-08.md`, `docs/draw-to-fix-handoff.md`.

## Rules that matter most
No purchases/credits/trials ever. No posting on X. Don't touch "Data Workbench". Catholic orthodoxy and accurate crucifixes everywhere. Children have child proportions. Faithful to drawings in BC style; no BC game files in repo, no "Castlevania" in prompts. One heavy Blender/Godot process at a time; perf only on AC. Visible Godot windows fullscreen. Subagents never commit. Full list: `mercy-game-direction` skill.
