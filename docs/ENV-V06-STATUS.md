# ENV v0.6 status — environment-assets helper (resumed 11 Dec 2026)

Resumes deleg_f776ae69 (died on a provider rate limit). Integration note: `docs/agent-briefs/env-assets-integration.md`.
Meshy: 300 credits spent by the previous helper (3003 -> 2703). Cap for this pass: 1,500 more; keep balance >= 400.
This pass: one batch submitted (church_portal, church_candlestick, church_votive_stand, church_pricket, town_stall, town_barrel) = 6 image-to-3D x 30 = **~180 credits** (expected balance ~2523).

| # | Item | State | Evidence |
|---|---|---|---|
| 1 | White 1k props (stoup, bench, chair, lamp): diagnose + fix, re-capture, scale vs 1.76 m | DONE | `mercy-workfiles/envassets/caps/props2_sheet.png`, `caps/props2/` |
| 2 | Remove ENV_MAT debug print (env_props.gd) | DONE | replaced by a `push_warning` when a surface has no albedo |
| 3 | Fire/smoke in the real town + church from the gameplay camera; 60 fps on Iris Xe; explain 14 fps preview | IN PROGRESS — church PASS, town FAILS 60 fps + sky streaks | `caps/fire_level_slice.png`, `caps/fire_level_church.png`, `caps/fire_level/` |
| 4 | Lift QA hold, hand-off instructions | Props: hold lifted. Fire: still on hold (see 3) | integration note |
| 5 | Church set: west portal + doors, aumbry, pricket candlesticks, votive stand, Sienese dossal | IN PROGRESS — dossal built (3D panel, needs capture); Meshy batch running | `scripts/world/dossal.gd` |
| 6 | Town kit | NOT STARTED (stall + barrel in the Meshy batch) | — |

## Item 1 — white props (DONE)
- Cause: Godot 4.7's glTF importer rejected the JPEGs Blender re-encoded after `Image.scale()` in `process.py` (libjpeg-turbo `ERR_PARSE_ERROR`, "Couldn't load image index '0' with its given mimetype: image/jpeg"). Materials got a null albedo and `env_prop.gdshader` fell back to `hint_default_white`. The 2k props (altar, Madonna) were not resized, so they worked.
- Fix: `mercy-workfiles/envassets/fix_glb_images.py` re-encodes every embedded image as a PIL baseline JPEG (q90) and repacks the GLB in place (originals in `envassets/glb_bak/`, outside the Godot project; `.import` sidecars untouched, uids preserved). Reimport is clean; all six props have albedo.
- Pipeline: `process_props.sh <names>` now runs Blender `process.py` -> `fix_glb_images.py` -> Godot import, so this cannot recur.
- `env_props.gd` warns (`EnvProps: <prop> surface N has no albedo texture`) instead of silently rendering white.
- Scale against the 1.76 m capsule (prop_preview): altar 1.88 x 1.12 x 0.91, stoup 1.15 h, Madonna 1.45 h, bench 1.43 x 0.48, chair 1.0 h, lamp 0.55 h. All stand on y=0. The lamp now hangs from an iron chain: `EnvProps.hang("church_lamp", parent, pos, top_y)` builds a MultiMesh chain from the lamp's top to the fixing point, so it never floats.

## Item 3 — fire in the real levels (Iris Xe, 1920x1080, 3D scale 0.77, vsync off, 300-frame median after 120-frame warm-up)
Probe: `godot/scenes/env_test/fire_level_probe.tscn -- level=slice|church us=... out=... [dump=1] [hide=RaidFire*]` (instances the real level, warps Elias, uses the level's gameplay camera, then zooms on fires).
- Church (u 10.5 / 27 / 29): 16.4 / 16.7 / 16.1 ms median = 61 / 60 / 62 fps, p99 <= 20 ms. 9 omni lights (no shadows), 17 particle systems, 277 particles. Candle flames sit on the wicks; the lighting stays at night-vigil level, not blown-out orange. PASS.
- Town raid night (u 50 / 84 / 141): 18.7 / 19.2 / 18.2 ms = 54 / 52 / 55 fps. 22 omni lights, 23 particle systems, 501 particles, 5 raid fires placed (of 14 candidates). **FAILS 60 fps.** A no-fire baseline run is queued to split fire cost from level cost.
- Town visuals: roof fires sit on the roof tiles, with dark grey smoke columns (no blue). **However, long pale blue-white ribbon streaks still cross the sky in the gameplay view** (`caps/fire_level/slice_u84_game.png`). They are not from fire_fx.gd; the source is being traced with `dump=1`.
- The 14 fps preview reading: still unexplained. The preview measured with `get_image()` readbacks inside the timing window. The in-level probe excludes readback frames and reads 52-62 fps.

## Item 5 — church set
- Dossal: replaced the generated Trecento-style `assets/environment/church/dossal.png` (gothic pinnacles, too late for 1295) with an authentic **13th-c. Sienese** dossal: Vigoroso da Siena, *Dossale di Santa Giuliana*, 1291 (Perugia, GNU; photo Sailko, CC BY 3.0). It is cut from the photo (`envassets/dossal_cut.py`, silhouette overlay `caps/dossal_cut_dbg.png`) and built as a real extruded 4.5 cm poplar panel with its five-gable silhouette and a red base moulding: `scripts/world/dossal.gd` (`Dossal.make(parent, pos, yaw, width=1.8)`). Texture: `godot/assets/env/church/dossal_vigoroso_1291.jpg`. Needs a capture.
- Meshy batch submitted (see top). Process with `bash process_props.sh <names>` once downloaded.
- 21:44 Processed + imported (Blender -> fix_glb_images -> Godot, RC=0): church_portal 2.62 x 3.80 x 0.58 m (round arch, carved tympanum, iron-strapped plank doors), church_aumbry 0.69 x 1.25 x 0.18 (wall-set; mount with back flush to wall), church_votive_stand 1.10 x 1.10 (iron rack, 6 candles, tripod scroll feet), church_candlestick 0.30 x 0.62 (gilt altar pair). Also town_well 1.63 x 1.52 x 2.6, town_cart 1.98 x 1.24 x 1.3, town_crates 0.75 x 0.6 x 1.1, town_barrel 0.76 x 0.9. All textured; all stand on y=0. Capture: `caps/props3_churchset_sheet.png`.
- Dossal captured on the altar (`caps/props3_core_sheet.png`): 1.84 x 1.17 m panel, five gables, front face correct, standing on the mensa.
- Meshy run3: church_pricket (iron pricket, twisted shaft, 3 scrolled feet, 1 beeswax candle) + town_stall = 60 credits. **Pass total 180 credits; balance 2523.** Processing queued.

## Log
- Recovered state: 6 church props in `godot/assets/env/church/`; altar + Madonna import with extracted albedo JPGs, the 4 1k props have none extracted. All six GLBs have identical material/texture/image JSON (embedded JPEG, baseColorTexture index 0).
