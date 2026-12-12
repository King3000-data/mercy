# MERCY — session handoff (updated 2026-12-11, Fri evening CST)

## 11 Dec 2026 update (supersedes the Elias sections below)
- **v0.5 demo shipped**: GitHub release `v0.5` (zip `MERCY-windows-v0.5.zip`), built from this commit. Previous stale v0.5 build kept locally as `godot/builds/*v0.5-stale-2026-12-08*`.
- **In-game Elias is now the Meshy model** (Pro plan, image-to-3D t2.5, smart topology ~15k tris) bound to the unchanged 81-bone `Elias` rig, repainted to the MERCY palette, 1.763 m / 5'9". Old cloak (`elias_bc_cape`, woad, hood) kept because the Meshy cloak tore in motion; hair back reweighted onto `hair_back_*` spring chain. Old procedural Elias archived in `godot/blender/_archive/elias_bc_pre_meshy_2026-12-11/` (.gdignore). Bind work: `godot/blender/meshy/` (.gdignore).
- Known: eyes read smudged in close-ups; no joint-limit guard yet (standing rule: rig + hair/cape physics + no unnatural bending for every character — see skill).
- **Character bible fix pass** done: `docs/character-bible/FIX-STATUS-2026-12-11.md` (originals in `_archive/`). Decisions adopted 11 Dec: Corrado scar right; Ruggero plain mourning wool 183 cm; Gaoler/Asmodeus 3.5 m, Hound 0.9 m; Mira 118/142 cm; proposed heights + Gemma/Lena/widow looks + Berta 155 cm. wrong_bird redesigned as a gaunt crow (all four sheets match). "Proposed" removed from adopted-height captions. Sheet runner stopped (`charts/STOP`, `fix1211/wb/STOP`).
- **Music pass v0.6 (11 Dec, evening)**: `scripts/autoload/music.gd` rewritten — data tables `CUES` / `BEATS` (church_drama `_mark` ids) / `SCENE_BEATS` (dialogue scene ids), scene-scoped `hold()`, `beat()`, `beat_for_scene()`; old `request/cue/clear_requests/is_fight` kept (requests now live 150 ms so physics-rate callers don't flicker; `combat` maps to the `fight` layer, which had never played). Dialogue duck floor 0.55; Ambience bus ducked up to -10 dB under the score (dialogue no longer ducks the Music bus); `turn` +3 dB, `lament` +2 dB trims; wall-walk route plays `ridge`. Cue log `[MUSIC]` + bus peaks → stdout and `user://music_cues.log`. Hooks: `DialogueBox.play_scene` → `Music.beat_for_scene`, `ChurchDrama._mark` → `Music.beat`, church one-shot requests → `hold`, slice: chase zone `chase_town`, manifestation `demons`, gate boss `boss_captain` (*Stoneworld Battle*), end card `Music.beat("endcard")`. New tracks + `ave` chant (CC BY-SA 3.0, trimmed to 33.8 s: "Ave Maria ... fructus ventris tui" only) and fire loops credited in `godot/CREDITS.md`. Fire: `scripts/audio/fire_ambience.gd` auto-attached by `FireFX.make` (3D, 8-voice cap). Probe: `tests/music_probe.gd` (every beat, bus peaks). Work files: `mercy-workfiles/music_v06/`. Verification status: `docs/MUSIC-V06-STATUS.md`.
- **Next**: environment assets via Meshy from concept sheets (piazza test piece ~150 credits first: church portal, well, stall, cart, wall pieces + road/grass materials). Meshy MCP configured (`meshy` server; key in HKCU registry, never in chat/config).

# (older) MERCY — session handoff (2026-12-10, Thu 11:35 PM CST)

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
