# MERCY — session handoff (updated 2026-12-12, Sat 01:15 CST)

## 12 Dec 2026 ~04:40: church repair (v0.6c, see docs/CHURCH-V06-STATUS.md "v0.6c")
- The church builds and plays again: `church_ends.gd` parse errors fixed; `test_church_prologue` PASS; `full13` whole prologue 50 beats, 0 script errors. Full runner `RESULT 113 tests, 4 failed, 3767 asserts, 804.4 s`: none of the failures is church code (3 dialogue-portrait files for vieri/shepherd emotions, 1 demon foot-contact 0.019 m vs 0.015).
- Done: Romanesque portal with oak plank leaves on both faces + strap hinges; doors swing on hinges, the bar is flung; piazza view cleaned (no wall stub, cooler, no z-fight); INRI unlit; painted croce on one chain, candle-lit; villagers dyed per figure (`StyleCast.dress(..., variant)`); Fra Ugolino tonsure + beard (`church_drama._tonsure`, character bible updated).
- OPEN: Cecco still reads behind the beam (p12); beads too small to see; truss falls as a black silhouette; no sky through the door from the gameplay camera; croce apron needs a real PD Commons texture.
- Captures: `mercy-workfiles/caps/church_v06/c7_a4/church_cu_*.png`, `full13/`.

## 12 Dec 2026: canonical town + church (Phase 1, awaiting Jared's approval)
- The 61 level sheets in `docs/design/level-sheets/` are **SUPERSEDED** (inconsistent; banner in their MANIFEST.md/index.html; `_tools/STOP` set). The one canon is `docs/design/canon/`: `CANON.md` (spec, numbered buildings, house types, palette, calm/fire lighting, route mapping), `canon_town_1295.json`, `index.html` (review page), `town_plan_labelled.png`, `blockout/` (23 views).
- Generators (no git): `mercy-workfiles/canon/` — `canon_data.py` → JSON; `run_blender.sh` (build_town.py, HEAVY.lock) → .blend + renders; `plan_labels.py`; `make_canon_md.py` (CANON.md is generated, edit the script); `make_index.py`.
- Paint-over proof NOT done: ChatGPT image quota hit; resets Sat 12 Dec 16:09 CST. Run `mercy-workfiles/canon/paint_proof.sh`, then drift-check vs blockouts. `run_npr.sh` = rough NPR Blender prototype (not for approval).
- Hold all mass generation / Meshy / new level geometry until Jared approves the canon.

## 12 Dec 2026 ~03:30: dialogue speakers without portraits (silhouette bug)
- The black silhouette showed for ugolino, shepherd, vieri and cecco: they had no `assets/portraits/<who>/`. narrator ("Five years later.") now shows an empty slot.
- Code done: `dialogue_box.gd` has `NO_PORTRAIT` + `PORTRAIT_ALIAS` (riders→rider, shepherds→shepherd, masked/gate captain→captain, …) and warns on the silhouette fallback. The new `tests/test_dialogue_portraits.gd` is RED until the busts exist; it scans every `data/dialogue/*/*.json` speaker.
- Busts NOT generated (image quota). Everything is ready in `mercy-workfiles/portraits_speakers/` (README.md). After 16:09 and after paint_proof finishes: `bash run_all.sh` → review → eyes.json → `speakers_build.py set all` → `install.sh` → import + tests + capture. Captain/rider stay helmed (no face, Ruffo reveal later).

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


## Church helper, 12 Dec 2026 ~01:00 (see docs/CHURCH-V06-STATUS.md)

### Ends
- West front and apse are now raked box-set walls in `church_ends.gd`, with an analytic camera clamp.
- `set5/`: 15 stations from u=0 to u=35 at 1920x1080. No voids.
- Best shots: `mercy-workfiles/caps/church_v06/set5/church_paint_u00.0.png` (west) and `set5/church_paint_u35.0.png` (east).

### Set dressing
- Bell rope runs to a ceiling hole and has a wool sally.
- Rood beam removed; the croce hangs on chains.
- Crypt gate no longer reads as a black slot.
- Mira kneels in 3/4 profile. Elias and Mira no longer overlap.
- Elias holds a 3/4-front stance (`actor.gd`). `walk_lat`/`walk_to` no longer turn backs to the camera (`stage_actor.gd`).

### Drama
- Figures enter and exit through the west portal (`StageActor.enter_west`/`exit_west`).
- Legion's crowd mesh is now hanging human figures.
- The camera tilts while dialogue is up.
- Autotest `shot()` forces 1920x1080.

### Verification
- full8: `CHURCHTEST done`, 50/50 beats including p3_song.
- No P4 walk timeout and no P5 bell stall.
- Music covers P6-P13: dread, ambush, demons, boss_legion, lament, memory, dawn, lullaby.
- `requiem` and `fields` are not church cues.

### Not run
- (superseded by the v0.6b section below)

### Open
- (see v0.6b below)

## Church helper v0.6b, 12 Dec 2026 ~03:00 (see docs/CHURCH-V06-STATUS.md, "v0.6b" table)
- Ends fixed per the coordinator's set5 review:
  - Elias 3/4-front at idle (`actor.gd` `rw *= 0.5`).
  - Sanctuary as one unit in the chancel-arch mouth (`ChurchEnds.altar_xform()` drives the altar, dossal 1.95 m, candlesticks and prickets; two-step footpace).
  - Madonna fresco moved into the conch.
  - Stray slab-joint strip removed.
  - Sacristy door with a swinging leaf in the right pier; Anselm now walks through it.
- `ALTAR_U` is 37.4 and `PRAY_U` is 32.6. LEN is still 36.
- Best after shots: `mercy-workfiles/caps/church_v06/set9/church_paint_u00.0.png` (west) and `set9/church_paint_u35.0.png` (east). Before shots are in `before/`.
- Drama:
  - p3_ave and p6_riders framing fixed (full10/full11).
  - Crowd was HEADLESS: the UAL peasant/ranger GLBs have no head or hands. Now `_spawn_human` uses `elias_modular.glb` + `StyleCast.dress` ("villager"; riders "captain" with great helm).
  - Cecco re-staged with a floor candle; the truss is pinned on his shins by `_pin_truss_on`.
  - Bead arcs are ballistic; the truss gets an impact kick and a camera swing.
  - Autotest arg `seq` frame-steps the beads and truss.
- Tests: `test_church_prologue` PASS (1 test, 0 failed, 1374 asserts). For the full runner, see the status doc.
- Open:
  - Villagers have no StyleCast dye entry, so they look uniform in pale grey with kettle hats. Add a "villager" dye in `style_cast.gd` (not church-owned).
  - Cecco's dialogue portrait is a blank silhouette.
  - The bead scatter happens off-camera during gameplay, so frame-steps can't show it.
  - Truss frame-step inconclusive (see status).
