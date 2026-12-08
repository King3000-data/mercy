# FIX v0.3 report — glitches, perf, drawn world (uncommitted)

Agent FIX, 2026-12-07. Nothing committed by FIX. Note: Jared's commit `f27d2e7` (15:45, "Drawn round 2")
picked up part of FIX's in-progress v0.3 work (enemy.gd, foot_ik.gd, gpu_bench.gd, slice_level.gd at
that moment). Everything after that is still uncommitted.

## 1. Glitches
| Shot | What it was | Fix |
|---|---|---|
| slice_05 giant pike shaft from the top edge (x≈1000–1100) | Not a weapon or bough. It was the **laundry line**: `_laundry_line` strung a rope from the far facades (lat −4.6) to lat +5.6, about 5 m from the lens. Perspective stretched the rope and its sunlit cloths into a giant pole with pennants. The same line was visible in slice_02, 04 and 07. | The line now runs *along* the far facades (lat −4.35) between two iron brackets. Cloths are small, separate and alternate in colour. `style_dressing.gd` |
| slice_02 left-edge doorway "floating dark stacks of stone blocks" | Each doorway arch was 11 square boxes of alternating length (0.34/0.40/0.42 m), placed on an *ellipse*. They read as stepped dark stacks standing off the wall. | Arches are now a true ring of trapezoid wedge stones (`_wedge_mesh`), all the same depth, set flush with the jamb, with the keystone only slightly proud. Window arches got the same fix. |
| slice_05 / 13-shot scan: dark plank floating at the top when the fight camera pulls back | Near-side `_eave_run` roof boards with nothing above them | The near house's upper storey now continues up past the frame top, so the eave reads as a building cut off by the frame. |
| Dropped weapons (preventive) | They used a free RigidBody, which could tumble toward the camera and prop against the foreground lip | Scripted fall that lands flat along the lane, then frees itself after 14 s. |

All 13 release shots were scanned (`release-v02c` vs the new `docs/shots/v03/slice_*.png`). No other
edge-hanging, floating or broken geometry was found. The Tomas NPC is fine.
Sheet: `docs/shots/v03/glitch_before_after.png` (v0.2c on the left, v0.3 on the right).

## 2. Perf (locked-60 target: avg ≤ 16.6 ms, p95 < 18 ms, 1600×900)
### What the profiling found (PERFTICK measures render CPU/GPU ms; HITCH lines log node adds and pipeline compiles)
- **GPU-bound on the Iris Xe.** Render CPU time is 1–3 ms. GPU time was 13–19 ms at scale 1.0.
- **Sky radiance re-baked every frame (~3 ms).** The game clock called `apply()` every frame, which changes sun and sky parameters. It now re-applies only when the sun has moved one game minute or the dim level has changed. Radiance size is 64.
- **Volumetric fog cost 1.3–1.6 ms for nothing visible.** The Medium preset re-enabled it on top of a density of 0.00015. It is now forced off in the slice.
- **First-appearance hitches of 180–300 ms per enemy kind** came from FootIK's GDScript sole scan over every skinned vertex. That scan is now cached by mesh/skin resource. Encounters are pre-built hidden and inert during the load prewarm (`_stage_all`, `_unstage`). FX and weapon materials are drawn once at 1/50 scale under the fade-in.
- **Pipeline compiles during play: 0.** The HITCH log counts `RENDERING_INFO_PIPELINE_COMPILATIONS_*` and found none. The old 355–403 ms "first-load hitch" was spawn and shader work, not driver pipelines. What remains is one load-frame hitch of about 250–380 ms at t = 0.1 s, under the black fade.
- **Dialogue lines loaded voice and portrait files synchronously** (40–50 ms each). A scene now prefetches all of them on worker threads.
- **Shadows.** The key light's shadow range went from 60 m to 40 m. Trees more than 13 m from the lane no longer cast shadows.
- **Dynamic resolution** (FSR presets only). If the 1 s GPU average exceeds 13.6 ms, the internal scale steps down by up to 0.12 below the preset. It climbs back when GPU time drops below 11.4 ms.

### Numbers (native autotest, off-screen 1600×900, vsync off, 7-minute scripted playthrough)
| Run | Config | avg | p50 | p95 | p99 |
|---|---|---|---|---|---|
| v0.2c final (reference) | scale 1.0 | 18.11 | 16.58 | 21.76 | 30.09 |
| prof3 (glitch fixes + perf, painted world) | scale 1.0 | 15.41 | 14.97 | 18.01 | 23.32 |
| prof7 (drawn world + shadow cuts) | scale 1.0, no dynres | 15.90 | 15.36 | 19.29 | 25.45 |
| prof9 | **shipping Medium 0.77 + dynres** | 13.95 | 13.11 | 19.02 | 29.77 |
| prof10 | same as prof9 | 15.11 | 14.39 | 20.70 | 31.05 |
| final (prof11) | same as prof9 | **12.52** | **12.14** | **15.46** | 19.05 |

The autotest always forced scale 1.0, so every earlier perf figure, including v0.2c's, was taken at full internal resolution. The game ships on Intel at Medium, which renders at 0.77. In the final run dynres never had to step down: the scale held at 0.77 and the average GPU time was 11.1 ms.

**Verdict.** At the shipping config the final run meets the target (avg 12.5 ms, p95 15.5 ms). But the two previous runs of the identical build and config came in at p95 19.0 and 20.7.
- So the target is met in 1 of 3 runs. Run-to-run spread on this laptop is about ±1.5 ms on the average and ±3 ms on p95, and DRAW's jobs were running concurrently during some runs.
- The slow seconds in the bad runs (FTSEC log) cluster at the Piazza encounter (u 77–93, 3 enemies), with physics catch-up bursts (phys 20–50 ms) at fights.
- They are not pipeline compiles and not node spawns.
- The remaining HITCH lines (>40 ms) are about 18 per 7-minute run, mostly 40–130 ms, plus the 311 ms load frame under the fade.

**Power.** This session could not run the PowerShell battery query: the approval channel was closed, so the command was blocked. The last *verified* reading was AC (BatteryStatus 2, PowerLineStatus Online) at the v0.2c final run. These v0.3 numbers are therefore **not verified as on-AC**.

### Next for p95
- Cap physics catch-up (`max_physics_steps_per_frame` 2).
- Profile the Piazza with the drawn Elias and 3 enemies through Godot's visual profiler (draw order, character outline passes).
- Consider vsync + 60 fps cap in shipping so headroom absorbs jitter.

## 3. Drawn / cel world (Belmont's Curse method, DRAW's `drawn-style-bible.md`)
- **Global switch.** `mercy_drawn_world` is ON by default. Launch arg `world=painted` brings back the v0.2 look for A/B. One material serves both looks, so draw calls are unchanged.
- **Textures.** `assets/environment/drawn/tools/paint_world.py` (free tools: numpy, OpenCV, Pillow) now paints 7 tileable textures: pietra wall, town wall, earth, cobble, plus new **plaster** (wash patches, spalls with ink on the shadow lip, hairline cracks), **wood** (planks, grain strokes, inked gaps, knots) and **roof coppi** (convex tiles, lit crown, shadow flank, inked course lips, lichen). The textures were critiqued and repainted once (round 1: plaster looked like camouflage and the roof like corrugated sheet).
- **Shader** (`painted_core.gdshaderinc`):
  - Every world family gets the bible's 3-band ramp (lit / mid / shadow; foliage uses shadow_hue 0.7), roughness 1 and no specular.
  - Families 0/1/2/3/4/7/8/9 sample the painted texture triplanar-style. Each building gets its own offset, a painted dirt/damp base band, and a pigment tint so houses still differ in colour.
  - Painted marks fade to the flat colour beyond 14–48 m, following the BC refs: graphic shapes far away, detail only up close.
  - Openings, lip and bank keep the dark v0.2 path.
- **Binding** (`style_world.gd::_drawn`). It skips cloth, bark, leaf, lip, hole and iron materials, caches the textures, and is re-run when `style_dressing._mat` overrides a family.
- **Iterations** (A/B captures at 7 stations: Porta Franca gate, porta, street, Tomas, Piazza, lane, wall-walk):
  - r1: washed out. The shadow band took 42% of the key light and the textures were a stop too bright.
  - r2: shadow band takes no key light. Openings and bank are excluded.
  - r3: albedo matched to the v0.2 value key. The fresnel rim was disabled because it lit every window reveal and grass card pale blue; depth-ink carries the silhouettes.
  - r4: distance detail fade, ground value lifted to 0.74.
- **Sheets.** `docs/shots/v03/drawn_world_before_after.png` has columns painted v0.2 | drawn r1 | r3 | final. BC refs were viewed from `scratch/bc_refs_user` only and **not copied**.
- **Perf cost** of the drawn look: about +0.5–1 ms GPU at scale 1.0 (prof3 → prof6 before the shadow cuts, which won it back).
- **Not done yet:**
  - doors and shutters get the generic wood texture, with no per-door painting;
  - no plant-card band/outline pass, because `foliage_card.gdshader` is unchanged;
  - no backdrop card repaint;
  - no inverted-hull outlines on buildings. The bible asks for 2.2 px hulls; FIX kept the screen-space depth ink for perf.

## 4. Tools added (dev only)
- `scripts/debug/gpu_bench.gd`: A/B GPU bench. It is very noisy on this iGPU, so treat it as indicative only.
- `scripts/debug/look_shots.gd`, `scripts/tools/look_ab.sh`, `look_sheet.py`, `v03_sheets.py`: one-launch-per-station captures (`warp=`) and sheets.
- `scripts/debug/spawn_probe.gd`: arg `spawnprobe`.
- Autotest now logs `HITCH` (with node adds and pipeline compiles) and `FTSEC` (slow frames per second). PERFTICK now includes rcpu, rgpu and scale.
- Level args: `noprewarm`, `nostage`, `nodynres`, `world=painted`.

## 5. Gate
- Compile: `COMPILE_CHECK scripts=99 failed=0` (`docs/fix-v03-compile.log`).
- Suite: `RESULT 70 tests, 0 failed, 1240 asserts, 524.5 s` (`docs/fix-v03-suite.log`). This includes `test_foot_contact.gd::test_feet_never_sink_or_float` (672 asserts), which passes with the FootIK sole cache.
- Final native run: `docs/fix-v03-native.log`.
- Known leftover: in slice_05 a short stretch of the new facade laundry line hangs across a gap between buildings, so one end has no wall behind it. It is minor, but the line should be restricted to spans that have facades.
- DRAW's files (portraits, elias_drawn, actors/drawn) were not edited by FIX.

## 6. Lead review round (pre-export) — checkpoint
Power: `PowerLineStatus Online` (System.Windows.Forms PowerStatus, checked before every heavy run).
1. **slice_05/06 floating dark roof slab — root cause found.** `OccluderFade` faded far-side house meshes to 12 % whenever their coarse AABB crossed the camera→target line (player, enemies, *interactables such as the shrine*). Their eave, beam ends and putlog holes live in PaintedDressing, which never fades, so they hung in the sky. Fix: dressed houses get meta `style_dressed` and are never fade candidates (they stand beyond the lane and cannot occlude it); test `test_style_fade::test_dressed_houses_never_fade`. Also: eaves now run only over bins where the front wall actually reaches eave height (triangle sampling of the merged house mesh; 16 full / 23 trimmed / 2 none of 41), upper-floor openings and galleries only over that span; town overhead eaves + laundry lines removed; loggia arches springing from the frame-edge piers removed (bare piers run out of the frame top). Laundry: removed (no line can float over a gap).
   Red "laser" lines: the crossbowman's aim line (a child of the level) stayed visible when the shooter was interrupted, yielded or freed. Now hidden whenever the state is not windup, freed with the enemy, restyled as a thin ochre streak whose alpha ramps with the wind-up.
2. **slice_01 cross.** Hero oaks moved ≥4 m from every wayside cross (test). Every cross is now an accurate wayside crucifix (`scripts/world/crucifix.gd`, port of the CHURCH spec in `docs/church-accuracy.md`): carved polychrome corpus (Christus patiens, Tuscany c.1300), head fallen to His right, 3 nails with feet crossed right over left, linen perizoma, side wound, I·N·R·I titulus, **no crown of thorns**, chestnut cross under a gabled board roof on a stepped base. The corpus is the CC0 Quaternius base body (`assets/world/crucifix/`) posed bone by bone and baked once. The plain dressing cross at u 18 was removed. Check sheet: `scripts/tools/crucifix_check.sh`.
3. **Bottom band.** The lip crest moved to lat 5.4–5.7 m: crest ≤ 12 % of frame height (test), a painted verge rises to it, pigment lifted (0.125 → 0.2 value, catch 0.55).
4. **Grass vs legs.** Lip tufts ≤ 0.48 m (below the knee line, test); near-verge grass ≤ 0.31 m (below the feet line, test).
5. **Report leftovers.** Plant cards: drawn-world pass in `foliage_card.gdshader` (4 hard tones, bible §4 species quads, ink only on clump undersides, colour-script shadow hue). Doors/shutters: one painted board leaf per part (`drawn_door.png`, `paint_world.py --only door`, `drawn_local`). Backdrop: drawn-world branch in `vista_layer.gdshader` (3 hard value layers per hill, cypress silhouettes, atmospheric blue toward the horizon).
6. **Perf, 3 runs on AC** (`PowerLineStatus Online` before each; shipping Medium scale 0.77, 1600×900, full autotest; `docs/fix-v03-perf-run{1,2,3}.log`):

   | run | avg ms | p50 | p95 | p99 | max |
   |---|---|---|---|---|---|
   | 1 | 11.35 | 10.92 | 13.82 | 18.12 | 166.56 |
   | 2 | 11.76 | 11.25 | 14.91 | 18.81 | 183.57 |
   | 3 | 12.35 | 11.72 | 16.32 | 23.16 | 385.50 |

   p95 < 18 ms in all three. Run 3's 385 ms max is a single load/spawn hitch, and its p99 is above 20 ms. The first launch after a shader change recompiles pipelines (one 5.4 s frame in chk2), and the release build does the same once on a player's first launch.

## 7. v0.3 release (real runs)
- Compile gate: `COMPILE_CHECK scripts=102 failed=0`. Suite: `RESULT 73 tests, 0 failed, 1275 asserts, 551.6 s` (`docs/fix-v03-suite.log`). New tests: `test_crucifix` (corpus, 3 nails, titulus, trees clear), `test_style_fade::test_dressed_houses_never_fade`, lip/tuft/verge framing in `test_style_camera`.
- Export: Windows Desktop release, exit 0, 0 error lines (`docs/fix-v03-export.log`).
- Native exported walkthrough (`builds/windows/MERCY.exe`, off-screen, `docs/fix-v03-native.log`): `COMPLETE=true boss=true`, `PHYSICS checks=595 penetrations=0; OCCLUSION checks=585 opaque_failures=0`, 0 ERROR/SCRIPT/SHADER lines, 0 leaks, `PERF frames=7853 avg_ms=11.68 p50=11.23 p95=14.66 p99=19.31 max=211.32`.
- Package: `builds/MERCY-windows-v0.3.zip` (MERCY-v0.3/: MERCY.exe, MERCY.pck, README.txt, CREDITS.md), 697,789,616 bytes, SHA-256 `329f5a1bbdf527b67880039dc88ece167d236bb4f526f3ea02c38c0384946c83`, zip test OK. EXE SHA-256 `8f8ac7f3…eaa61`, PCK SHA-256 `4cb0dfe6…ac7ac`.
- Zip smoke: the extracted zip's own exe ran the full walkthrough (`docs/fix-v03-zipsmoke.log`): complete, boss, 0 errors, `PERF avg_ms=11.26 p95=13.79 p99=17.52 max=116.12`.
- Release shots: `docs/shots/release-v03/` holds slice_00..13 from the exported build, `lead_review_before_after.png` (v03 vs release for slice_01/05/06) and `wayside_crucifix_check.png`.
- Still open: no inverted-hull building outlines (screen-space ink kept for perf). The perf tail (p99 18–23 ms, rare 200–390 ms spawn/load hitches) is improved but not eliminated.
- DRAW's files (portraits, elias_drawn, actors/drawn) were not edited by FIX. Nothing committed.
