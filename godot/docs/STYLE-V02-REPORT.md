# STYLE — v0.2 delivery report

## Outcome

A playable, exported **v0.2 style candidate** is available. The native executable completes the slice, and its optional wall-walk is traversable through the actual input actions. This is **not full visual acceptance of the brief**: the comparison sheet still shows a substantial craft/density gap against Belmont's Curse. Do not mark every visual issue fixed.

- ZIP: `godot/builds/MERCY-windows-v0.2.zip`
- ZIP size: **589,211,057 bytes**
- ZIP SHA-256: `1310a68fcd76b7b98aef320953e65143ca898f513529d3eb038d8c391f21047f`
- Expanded build: `godot/builds/windows-v0.2/MERCY.exe` and `MERCY.pck`
- No commit or push. Unrelated pre-existing `game/` and `.gitignore` edits were not reverted or incorporated by this task.

## Four style shots and comparisons

Under `godot/docs/shots/`:
1. `style_gate_final.png` — low side-on gate approach, running pose.
2. `style_piazza_final.png` — dusk piazza, running pose.
3. `style_wallwalk_final.png` — raised optional route with actual distant terrain layers.
4. `style_combat_final.png` — actual input-driven encounter, not a posed fight.

All four are 1600×900 native Windows renders. `style_four_shots.png` is their contact sheet. `style_vs_bc.png` compares the method honestly against official publicity references; `style_before_after.png` compares the prior release/lookdev with this candidate. The sheets resize and label screenshots; they do not retouch gameplay imagery. Reference images are not distributed as game assets.

The native menu, Tomas dialogue, sword card, shrine, demon manifestation/break/banishment, Remnant fights, Corrado and ending are captured in `shots/release-v02/`.

## What changed

- Low FOV38 side-on rail-following camera with bend-safe tangent framing and character-scale tests.
- Painted world material families, matte character light bands, depth ink, warmer dusk sky, violet ambient/horizon haze, deterministic silhouette foliage and foreground batches.
- Opaque ground exclusions and smooth per-material occluder fades; faster anticipatory fade entry rather than a raised camera.
- An optional timber access / wall-walk route with real collision and entry/return prompts; wall/tower collision now respects actual mesh surfaces rather than blocking whole bounding boxes.
- Period-oriented modular cast replaces UAL mannequins. Repaired the corrupt coif, helmet proportions, Tomas garment fit and its incompatible old texture atlas. Added real character portraits, Grenze Gotisch title/name font and a Gothic menu frame.
- Corrected redundant material-override lifetime errors during demon banishment. The visual launcher now rejects fresh renderer/script errors even if the program exits 0.
- Added style camera/cast/coif/environment/fade/fork regressions, native capture and lifecycle/fork harnesses, report assembly and archive verification scripts. Asset credits and font license are included.

Main implementation paths: `scripts/camera/side_on_frame.gd`, `scripts/world/style_{world,dressing}.gd`, `scripts/level/style_fork.gd`, `shaders/style/`, `scripts/actors/style_cast.gd`, character shaders/assets, `slice_level.gd`, `occluder_fade.gd`, environment kit, menu/dialogue, capture/test tools. See `style-guide-belmont.md` for decisions, iterations and file-level guidance.

## Verification actually performed

| Check | Result / evidence |
|---|---|
| Final source suite | **61 tests, 0 failures, 460 assertions**; `style-tests-verified.log` |
| Final packaged EXE menu-to-ending | **COMPLETE=true, boss=true**; `style-v02-verified.log` |
| Capsule-overlap sampling | **584 checks, 0 penetrations** |
| Persistent occlusion sampling | **616 checks, 0 failures** |
| Native fork entry/climb/descent/return | Both input actions true, both walks true, continuous entry true; `style-fork-input-release.log` |
| Fresh script/shader/renderer errors | None in final native walkthrough, fork, capture or export logs |
| Archive | Exactly five expected members; CRC pass; every extracted file hash equals the distribution file |
| Extracted ZIP executable | Launched off-screen and repeated input-driven fork traversal successfully; `style-package-smoke.log` |

The suite intentionally exercises malformed JSON save recovery and an invalid story expression; those expected diagnostics are present in the source test log. They are not native-runtime errors. Earlier rejected runs are retained: banishment produced material errors before the override fix; the first native walkthrough reported one persistent-occlusion failure before anticipatory fading and stale-position timer cleanup. Neither rejected run is presented as the final verification.

All render windows were launched without activation and their owned HWND rectangles verified off-screen at (10000,10000). Only one renderer ran at a time. No user-visible program window was intentionally opened.

## Performance

Machine actually reported by Godot: Intel Iris Xe, Vulkan Forward+, Godot 4.7.2. Final walkthrough: **1600×900, 100% 3D scale, VSync disabled**, 6,465 sampled frames.

| Measure | Final native walkthrough |
|---|---:|
| Mean frame time / FPS equivalent | 14.84 ms / **67.4 fps** |
| Median | 12.99 ms |
| p95 | **21.35 ms** |
| p99 | 31.63 ms |
| Maximum, including capture/loading hitch | 604.01 ms |

This is **not a locked 60 fps result**. Static warmed shots are faster: gate p50/p99 10.356/13.073 ms; piazza 10.252/12.665 ms; wall-walk 11.268/13.795 ms. Do not use static timings to certify combat or conceal tail latency. The scripted walkthrough replenishes player health and is coverage, not balance proof. Dummy audio was used for render QA; this task does not newly certify listening quality.

## Remaining acceptance failures

- Repetitive box-like facades, procedural masonry grids, bare paving and round foliage still look like a method prototype rather than an authored illustrated game.
- The broad street ground plane remains too visible in some frames. Foreground framing and local contrast need stronger, location-specific composition.
- Wall-access supports/parapets and physical visual storytelling need an authored pass; transparency can make the deck appear unsupported.
- Cast individuality, costume fit, demon silhouette, animation/impact feedback, HUD treatment and truly illustrated portraits remain below target.
- A fresh full day/night/burn-state visual acceptance matrix and steady 60 fps performance target remain outstanding.

Phase 1 has usable playable evidence, but its requested beauty/reference-quality gate remains **open**. Phase 2 integration and native packaging are complete as a **candidate**, not a claim that the art brief is fully satisfied.


# Round 2 (v0.2b) — response to the lead's review

v0.2 above was rejected ("NOT close to Belmont's Curse"). Round 2 addresses the nine listed items. All evidence is real renderer output from the **exported** build `builds/windows-v0.2b/MERCY.exe`, off-screen.

| # | Review item | Change | Evidence |
|---|---|---|---|
| 1 | Ground dominates | `side_on_frame.gd`: eye 1.3 m above lane, zero tilt, off-axis lens shift 0.1027 (vista raised by projection, verticals stay vertical); lane near edge projects into the bottom 12–18 %. `style_dressing._lip`: kerb stones + dark bank + dark grass/shrub silhouettes cover the bottom strip. TDD: `test_style_camera.gd` RED (`r2-camera-red.log`) then GREEN (`r2-camera-green.log`). | style_gate_r2 / style_combat_r2 |
| 2 | Dome blobs + stick debris | Cause: every painted material used `depth_prepass_alpha`, so the whole set was alpha-sorted and occluder-faded canopies/houses between lens and lane drew as translucent domes. Fix: opaque `painted_world.gdshader`; alpha variant `painted_world_fade.gdshader` only while an occluder is fading; camera-side houses in the view corridor are cut away (hidden, collision kept); no trees between lens and lane. Street: painted cobbled edges, packed earth with ruts, a slab gutter, damp and dirt banked at walls (family 7). Grass blades re-coloured/shortened. | all r2 shots |
| 3 | Empty composition | Facade life on 41 facades (doorways with voussoirs, sills, lintels, shutters, beam ends, putlog holes, eaves with rafters, ballatoi with brackets and laundry, outdoor stairs, barrels, baskets, woodpiles, iron lanterns with 14 real lights), carts, dry-stone field wall, wayside timber cross with cypresses, top-edge framing (projecting eaves / holm-oak boughs) and laundry lines; painted vista: field patchwork with furrows, hedgerow/cypress lines, olive terraces, ridge woods, aerial perspective; sky light shafts. | style_piazza_r2, style_gate_r2 |
| 4 | White boxes, blotch noise | `painted_core.gdshaderinc`: per-building ashlar / rubble / brick / plaster-over-stone, brush-stroke plaster, exposed-stone patches, rain streaks, damp band and dirt gradient at the base. | style_piazza_r2 |
| 5 | Lollipop trees | Procedural clumped canopies per species (olive silvery/irregular with split trunk, cypress dark flame, holm oak dense round), limbs, grass clumps and March flowers at bases. Gate foreground blobs removed. | style_gate_r2 |
| 6 | Floating red plank | `style_fork._wall_top`: wall body to the ground, flagstone walkway, low camera-side parapet with coping, crenellated outer parapet; timber stair has stringers and posts. Native fork test with real input passes (`style-v02b-fork.log`). | style_wallwalk_r2 |
| 7 | Ink/bands invisible | Depth ink: 1.6 px, hue-tinted (not black), stronger silhouettes. Characters and world: 3 light bands; warm rim (Elias 1.6). | crops of combat/piazza |
| 8 | Purple cast | `colour_script.gd`: per-area sun/ambient/sky; camera-relative key light (sun keeps drawing the sky only) so faces read warm gold and shadows blue-violet; exposure 0.84, glow 0.28. | all r2 shots |
| 9 | Dev HUD | `manuscript_vitals.gd`: vellum plate, gilded cross roundel on lapis, vermilion health band in gilded frame, ochre stamina rule, lead ampullae for holy water, "Aqua benedicta", red/blue penwork. | all r2 shots |

Iterations: gate a→f (6), piazza a→d, street b→c, combat a→b, wall a→b in the editor build; then the final native set. Sheet: `docs/shots/style_vs_bc_r2.png` (reference | v0.2 | v0.2b); grid `style_four_shots_r2.png`.

## v0.2b verification

- Tests: 61 tests, 0 failed, 472 asserts (`docs/r2-suite.log`; the one `Parse JSON` line is the intentional save-corruption test, also present in v0.2).
- Native walkthrough (`docs/style-v02b-verified.log`): COMPLETE=true boss=true; PHYSICS 602 checks / 0 penetrations; OCCLUSION 601 checks / 0 opaque failures; 0 ERROR lines.
- Performance: avg 16.63 ms (60.1 fps), p50 14.21, p95 20.50, p99 34.76 ms. Slower than v0.2 (14.84 ms avg) because of the added dressing and lights. Not a locked 60 fps.
- Package: `builds/MERCY-windows-v0.2b.zip`, 589,247,293 bytes, SHA-256 `0ea26636548e42a6116e8f596c50e250b0fd2d594228b16abea01852df3a1a59`; CRC pass, extracted bytes match; the extracted exe passed an off-screen smoke capture with 0 errors.
- `git diff --check -- godot` is clean (the old `mercy_skin_state.gdshader:84` whitespace is fixed). After export, only the line endings of `lookdev_sky.gdshader` were normalised; this changes no content.

## Still weak (honest)

- Still reads as a stylised 3D prototype rather than BC's hand-painted, densely ornamented sets. Building massing comes from the OSM kit, so facades are dressed boxes, and the box-built stairs and ballatoi are crude.
- The foreground lip steps visibly on slopes. Top-edge eaves are thin, and the side edges of the frame have no dark framing.
- Plaster still clips toward white in direct key light on some piazza facades. The sky is warm and bright over a large area.
- The vista has no far towns or towers, and the wall-walk shot is mostly a single sandstone value.
- Characters, the demon, animation impact and portraits are unchanged from v0.2.
- Frame time got worse, with a p99 of about 35 ms in combat.
