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

## Round 3 (v0.2c) — work log (checkpointed)

Lead review of r2: replace the stepped orange lip; smooth cypress / non-white canopies; layered valley + distant towns; coursed-stone towers/walls; building depth; dark frame edges; lower highlights / less sky; stronger characters + demon; perf avg <= 16.6 ms, p95 < 18 ms.

Checkpoint 1 (code in place, editor captures in `docs/shots/r3/`):
- Camera (`side_on_frame.gd`, TDD): DIST 11 -> 9.6 (Elias ~24-25 % of frame height), SHIFT 0.1027 -> 0.0785 (horizon lower, less sky). `test_style_camera` now asserts 24.5-28 % projected height (RED at DIST 11, GREEN at 9.6).
- Lip (`style_r3.gd lip()` + `silhouette_mass.gdshader`): one continuous strip mesh per 24 m following the rail's height profile every 0.2 m (no boxes, no steps): rounded kerb-stone humps alternating with low dry-stone wall runs, banked earth down to the lens, dark grass-blade tufts, tree roots outside the walls. Deep shadow value with a faint warm catch-light on tops.
- Frame edges (`frame_edges()`): dark stone loggia piers with arches springing out of frame inside the town, trunks with hanging holm-oak boughs outside; they dissolve while crossing the centre 40 % of the frame so actors are never hidden. Eave runs lowered into the top ~10 %.
- Vista (`vista()` + `vista_layer.gdshader`): DEM horizon ring and the old landmark set hidden; 5 ridge layers (0.4-14 km) whose crest shapes come from the SRTM horizon bands, each lighter/hazier, rising from the valley floor so fields foreshorten along contours (bands parallel to the ridge, no hex/cell tiling), hedges, cypress lines, holm-oak woods. Full 360 deg ring (wall-walk sees north). Towns: San Gimignano tower cluster, Siena with cathedral and dome (no Torre del Mangia: 1338+), Castel Pietraio tower-house; directions true, distances compressed onto the far layers so they appear in the SSW-facing view (documented compromise).
- Trees: cypress is a lathed smooth flame with clump swells (no faceted cones); olive silver-green, holm oak dark green; foliage shader gets leaf dabs and dark gaps, green-shifted shadow tint, light wrap reduced (no white tops).
- Masonry (`painted_core`): new `coursed()` stone — lifts of 3-5 courses of differing height, block lengths 0.35-1.5 m (some head joints merged), rounded dressed arrises, pinning stones, recessed mortar, ochre/grey block variation; town wall adds macro weathering, repairs, iron stains, lichen, string course, dark damp base. Brick facade style replaced by stone (Monteriggioni is stone).
- Buildings (`style_dressing.gd`): 0.95 m eaves with planking, coppi bed and alternating coppi row ends, rafters, slight sag; windows and doors get proud stone jambs + dark inner reveals; door arches are 11 wedge voussoirs with keystone.
- Light/grade: key energy ~-15 %, warmer plum shadows (`colour_script.gd`), exposure 0.84 -> 0.76, plaster pigments lowered.
- Characters (`style_figure.gd`): ink hull outline on large surfaces (Elias + Remnant), Elias's cloak/hood dyed dark undyed-wool brown, run lean; demon: opaque ink-black body 1.3x tall, hunched, long horns, 4 long claws per hand, ragged shroud flaring like torn wings, ember eyes, soft round smoke puffs.
- Suite after these edits: 61 tests, 0 failed, 472 asserts (`docs/r3-suite.log`).
- Perf note: captures between gate_g and demon_f ran on battery (BatteryStatus=1); those frame times (~34 ms) are invalid. All perf numbers below are on AC power only.

Checkpoint 2 (AC power, BatteryStatus=2): iterations gate g-j (bough canopy over the top-left, arching grass blades instead of spiky rosettes, narrower cypress, greyer wall stone), street a-c (eave height tested low at 2.3 m — too heavy, reverted to 2.75-2.95), piazza a-c, wall-walk a-c (full 360 deg vista ring, smaller-scale wall coursing), combat a-c, demon a-f (opaque ink-black, hunched, shroud kept behind the body, ember eyes, soft smoke). Plaster albedo lowered again (lit peak ~237/164/122 sRGB in piazza_c). Editor captures on AC: gate 13.1 ms p50, street 14.0, piazza 14.4, wall 14.4, combat 14.2 (p99 20.6).

Checkpoint 3 (perf root cause): first v0.2c native walkthrough (AC, BatteryStatus=2) gave avg 18.62 / p95 34.12 ms. Per-second PERFTICK logging (u, fps, nodes, draws, prims; added to the autotest) showed node count flat (no accumulation) and the slowdown pinned to u 215-219, the Porta Romea: the gate occluder faded with alpha blending covered ~60 % of the screen (28 ms editor capture, plus a ghosted double image of the vista through the stone). Fix: `painted_world_fade.gdshader` is now opaque with a 4x4 Bayer screen-door discard, and `occluder_fade.gd` fades to 0 (BC-style cut-away) — 28.0 -> 13.6 ms at that spot, image clean (`docs/shots/r3/gate2_a..c`).

### Checkpoint 4 — trees, living backdrop, ambient motion (Jared's new BC refs; refs kept in scratch, never in repo)
- **Painted trees** (`scripts/world/painted_trees.gd`, `shaders/style/foliage_card.gdshader`): trunks/limbs are smooth swept,
  wandering, tapering tubes with dark bark; canopies are many camera-facing leaf-clump cards cut procedurally into
  lobed, jagged-toothed silhouettes with painted holes, 3 flat value bands (dark underside / mid / lit top) and an ink rim;
  clumps cluster at branch tips so limbs and sky show through. Species for March 1300: holm oak (hero), olive (silver,
  split twisted trunk), cypress (near-black flame of narrow clumps), almond in white blossom, bare chestnut (twig
  silhouette). Half-density `_far` LOD beyond 58 m. One **hero oak per outdoor area** (u 9/31/97/146/188) framing the
  shot; dark **foreground silhouette trees** at the frame edges dissolve while crossing frame centre; top-edge boughs
  rebuilt from the same clumps. Shots `docs/shots/r3/trees_a..c`, `bd_a..b`.
- **Living backdrop** (`style_r3.gd: living_backdrop`, `sky_ribbon.gdshader`, `birds.gdshader`): 3 depths of painted
  wind-streaked cloud ribbons (crisp edges, lit belly toward the sun, drifting 9/14/20 m/s), 2 drifting valley-haze
  bands, 14 farm casa-torri on the ridges with 9 rising, wind-leaning hearth smoke columns, 3 wheeling flocks
  (36 birds), San Gimignano now ~44 towers incl. the Torre Grossa stump, Staggia stream with flowing water.
- **Ambient motion** (`scripts/world/ambient_life.gd`, `shaders/style/wind.gdshaderinc`, globals `mercy_wind`/`mercy_wet`):
  travelling gust fronts drive trunk lean + per-clump flutter (all trees incl. distant), lip grass whip, laundry flutter,
  canopy family-5 sway; wet weather raises wind. Drifting petals/motes + tumbling leaves (GPU particles near the lane),
  10 perched rooks that take off when Elias comes within 6 m, well water ripple/glint, torch flames (`flame.gdshader`)
  lick and lean with the wind and their lights flicker.
- **Proof**: `amb_a` 8-frame sequence (0.25 s): 6.7–7.9 % of pixels change per step; the motion mask shows canopy,
  cypress, groves, grass, clouds, smoke and birds all moving. Editor p50 15.2 ms — **measured on BATTERY
  (BatteryStatus=1)**, so not valid perf evidence; re-measure on AC.
- Blocker noted: the UI agent's in-progress `scripts/ui/button_glyph.gd:45` currently fails to parse (type inference),
  which logs SCRIPT ERRORs at boot; not my file (see `docs/ui-handoff.md`).

### Checkpoint 5 — character animation layer
- `scripts/actors/anim_layer.gd` (SkeletonModifier3D under every CharacterModel skeleton, after the UAL clips):
  breathing (chest/clavicles/head; faster after exertion), run weight (pelvis drop/roll, spine counter-twist, head
  stabilised), attack arc (70/110 ms coil-back anticipation -> snap overshoot -> held follow-through settle), damped hit
  springs (spine/neck kicked away from the blow), secondary lag (head/hood/sleeves trail body acceleration), demon
  "menace" profile (slow heaving breath, raised shoulders, sudden head twitches). Wired in player (attack, hurt, motion)
  and enemy (windup->attack, stagger, parry, approach motion); enemy deaths now hold a beat then sink and darken
  instead of popping. Evidence: `docs/shots/r3/anim_combat_sheet.png` (8 frames, 0.25 s).
- Suite: RESULT 61 tests, 0 failed, 472 asserts — but `tests/test_dialogue.gd` cannot load because of the UI agent's
  `button_glyph.gd:45` parse error (logged in `docs/ui-handoff.md`); the release gate (no SCRIPT ERROR lines) cannot pass
  until UI fixes it.
- Power: BatteryStatus=1 (battery) since ~08:45 — all perf numbers after Checkpoint 3 are battery numbers; export +
  native autotest postponed until AC.
- Ambient proof (Jared's acceptance item): `docs/shots/r3/anim_ambient_frames.png` (gate, gameplay camera, 8 frames
  0.25 s apart; 6.1–7.4 % of pixels change per step; motion mask `anim_ambient_frames_motionmask.png`). Petals/leaves
  are now small oval cut-outs at lane depth (square-quad bug fixed). Editor timing on BATTERY: p50 15.3 / p99 17.8 ms.
- Still TODO for v0.2c: AC-power native perf (avg ≤16.6 / p95 <18), re-export, README (Siena + trees/ambient),
  native r3 shots, trees panel in `build_style_report_r3.py`, zip + sha256, `docs/style-v02c-evidence.json`;
  remaining ambient items not yet built: laundry/banner placement audit, rain runoff in gutters, piazza well capture.

### Checkpoint 6 — lead review fixes (anim_ambient_frames) + v0.2c re-export (2026-12-07 09:32)
1. Hero oak: new painted-bark family 13 (wandering fissure ridges, warm plates, knots with healed ring + dark eye,
   moss on the low shaded side, ink contour on turning edges); trunk sweeps flare into a sunk base with 3-5 buttress
   roots and knotted limb stubs; clumps vary 0.35-1.3x in size and aspect, lit tops gold-green, undersides near-black,
   more painted holes, per-clump hue drift.
2. Road: lower eye (EYE_H 1.12) foreshortens the band; painted earth with tonal patches, verge darkening, deep ruts
   with lit lips, stones with shadow crescents, grass creeping in from the verges; lip tufts get ink-dark roots,
   varied heights/tints and counts.
3. Town wall: wandering hand-laid courses, bigger blocks, rubble-infill patches, strong stone-to-stone value scatter,
   darker damp base (brick-wallpaper read gone).
4. Valley: white roads with cypress avenues, scattered olive/oak crowns in the fields, stronger crest light, layers
   less hazed (0.15/0.28/0.44), feet dissolving into valley haze.
5. Elias: woad-blue cloak/hood (flat colour, 6 materials), stronger rim (rim_scale 2.6 via painted_common uniforms),
   camera DIST 9.15 -> projected 0.273 of frame (test band 24.5-28 %).
6. Motion amplitude: trunk lean ~1.8x, clump flutter ~1.8x + clump rotation wobble, cloud decks drift 70/110/160 m/s
   at 9-16 km radius (visible arc motion) and slowly morph. Sheet `docs/shots/r3/anim_ambient_frames.png` (7.0-7.3 %
   px change per 0.25 s); frame-edge trees pushed out and lightened.
- Suite: RESULT 66 tests, 0 failed, 525 asserts. Log still has 1 UI `SCRIPT ERROR` (manuscript_menu.gd:301).
- Export: `builds/windows-v0.2c/MERCY.exe` + `.pck` re-exported 09:32, export log 0 errors. README fixed (no Siena).
- Native smoke (BATTERY, not valid perf): avg 17.36 / p95 19.11 ms; 14 shots `docs/shots/v02c-native/`; 14
  `canvas_item_add_polygon` triangulation errors from the UI dialogue box (reported in ui-handoff.md).
- NOT DONE: AC-power perf run (BatteryStatus=1, 49 % at 09:32), zip + sha256, evidence JSON, report panels — stopped
  per lead instruction rather than report battery numbers.


## FIX v0.2c checkpoint (Agent FIX, 7 Dec 2026, AC power)
Full detail in `docs/FIX-V02C-REPORT.md`. State at this checkpoint:
- Feet: root cause = retarget pelvis-ratio bake sank MPFB/UE feet up to ~11 cm (worst on the planted foot),
  plus stair ramps the capsule rides being ~20 cm off the visible treads. Fixed in `retarget.gd` (ankle-clearance
  mapping) + new skeleton-generic `scripts/actors/foot_ik.gd` (sole sampling from skinned meshes, heel/toe rays,
  pelvis drop, analytic two-bone legs, slope tilt, stair-edge resolve) + exact tread collision (layer 32) vs
  capsule-only ramps (layer 64). Test `tests/test_foot_contact.gd`: 8 characters x 7 terrains x 4 states = 224
  cases PASS, worst penetration 1.0 mm, worst planted float 3.9 mm (limits 15 / 20 mm). Shots
  `docs/shots/release-v02c/feet_before_after.png`.
- Critiques: frame-edge tree thinner/translucent + silhouette edge band 14 %; wall courses warped/lift-seeded (less
  tiling); kettle hat = lathed cappello di ferro (pointed-round crown, comb, riveted band, 18 deg broad brim);
  Remnant wear SURCOAT (long sleeveless); mail ring lattice in `mercy_cloth_state`; demon hint now a glyph plaque.
- World area banners (Porta Franca / Santa Maria Assunta / Porta Fiorentina) from OSM positions on the rail.
- Leaks: Retarget off-tree source freed after bake; foot test orphan env fixed.
- Drawn conversion (Jared steer): queued AFTER v0.2c packaging; waits for DRAW's `drawn-style-bible.md`.
- v0.2c PACKAGED: `builds/MERCY-windows-v0.2c.zip` sha256 `15f9c352…3bd1b8`; 70/0/1240 tests;
  native AC (PowerLineStatus Online) p50 16.6 ms / avg 18.1 ms / p95 21.8 ms. Opening frame: the
  `lip_canopy` boughs were the black lid; they are now raised, smaller and sparser (style_dressing).
- Phase 2 started: `assets/environment/drawn/tools/paint_world.py` (3 rounds). Shader hook parked;
  see FIX-V02C-REPORT §6.

## FIX v0.3 checkpoint (in progress, uncommitted)
- Glitch: slice_05 "pike shaft" = the laundry line crossing the street to lat +5.6 (5 m from the
  lens). Now hangs along the far facades between iron brackets; small alternating cloths.
- Glitch: slice_02 doorway "dark stacks" = alternating-length square voussoir boxes on an ellipse.
  Now a true ring of trapezoid wedges (`_wedge_mesh`), flush; window arches too.
- Weapon drop: scripted fall flat in the lane plane (no RigidBody tumbling toward the camera).
- Perf: game clock re-baked sky radiance every frame (3 ms) -> apply on visible change only;
  radiance 64; volumetric fog was re-enabled by the Medium preset (1.3-1.6 ms, invisible) -> off;
  FootIK sole scan cached per mesh/skin (200-450 ms per spawn); encounters staged hidden at load;
  dialogue clips/portraits prefetched on threads; far trees (>13 m) no shadows; shadow 60->40 m.
- Drawn world: global `mercy_drawn_world` default ON (`world=painted` = v0.2 look); 7 painted
  textures (paint_world.py: + plaster, wood, roof); 3-band ramp for all world families; 4 rounds
  (r1 washed out, r2 shadows/openings, r3 value key + rim off, r4 distance detail fade).
- v0.3 gate: compile 99/0; suite 70/0/1240. Final native (Medium 0.77 + dynres): avg 12.52 / p50 12.14 /
  p95 15.46 / p99 19.05 ms, but two earlier identical runs were p95 19.0 and 20.7 (high variance;
  power not verifiable this session). Full report: docs/FIX-V03-REPORT.md; sheets in docs/shots/v03/.
