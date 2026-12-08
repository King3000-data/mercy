# FIX v0.5: status checklist (live; updated as work lands)

Shots root: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/` (abbreviated `S/`).
Lead checkpoint: `1f845c2`; additional uncommitted work remains (no commits by this recovery helper). Visible Godot runs use `--fullscreen`; headless stays headless. Recovery snapshot **2026-12-08 08:37:34 CST: AC Online, 80%, no Godot/Blender processes**. Another child owns the heavy slot: no engine, test, export or perf run this round. Historical power readings below are not current state.

**Recovery authority:** `docs/FIX-V05-RECOVERY.md` records inspected source hashes, prior transcript evidence, remaining diagnostic defects and the next exact verification command. Shader warm-up is PARTIAL; cloth symmetry OPEN; latest completed Medium walk **16.74 / 20.51 ms avg/p95** is not target verification; export/ZIP are STALE. All historical DONE/test entries below apply to their cited snapshots, not automatically to the current tree.

Legend: DONE (with evidence) · PARTIAL · NOT STARTED

## A. Ortho camera decision
- PARTIAL: ortho experiment exists but is **OFF by default**. Current code: `scripts/camera/side_on_frame.gd`, `ORTHO := false`; opt in with `proj=ortho`.
  - Experimental size is 9.0 (church metadata 7.5); intended hero framing was ~19%, but the r6 drawn-model result below failed that goal.
  - `proj=persp` reverts to perspective.
  - The eye is pulled back to 70 m along the same view line, so the parallel rays clear the ground.
- DONE (prototype): hybrid backdrop, `scripts/camera/ortho_backdrop.gd` (new).
  - The action band renders ortho.
  - The far layers (sky, painted curtains, vista) render through a matched perspective camera into a SubViewport, which becomes the live environment's canvas background. Painted layers keep their parallax and the town sky is kept.
  - Front dressing between the lane and the camera is dropped, including MultiMesh instances; 3298 instances were cut.
- Evidence:
  - perspective vs ortho rounds: `S/lookdev/ortho_vs_persp.png` (r3), `ortho_vs_persp_r5.png`, `ortho_vs_persp_r6.png`;
  - station logs: `S/lookdev/st7/`. Perspective: Elias at 9.37 m with fov 38, about 26 % of frame height. Ortho: size 9, about 19 %.
- **VERDICT (r6, harsh):** the perspective column reads better today, and ortho is **NOT the default**: `ORTHO := false`; ortho stays behind the `proj=ortho` flag.
  - Broken in ortho: DRAW's drawn Elias shrinks to about 8 % of frame height (his scale apparently depends on camera distance, and that code is DRAW-owned); a huge flat road slab fills the lower 40 % of the frame; the horizon sits high.
  - Working in ortho: the sky and painted backdrop plate (no seams or void), and cutting the foreground trees.
- CONFLICT with `bc-style-research.md` item 1 ("ortho ON by default"). To flip it, DRAW must make the drawn Elias's scale projection-aware, and the ortho framing must be re-pitched (lower eye, less ground).

## B. Corrado boss redesign (1295 gate)
- DONE: data-driven phases in `data/bosses/corrado.json`.
  - Phase 1 deflects 75 % of light and 20 % of heavy hits, has a 65 % HP floor, and has 4 attacks (telegraphed; the overhead is unblockable).
  - Phase 2 'Wounded' is slower, never deflects, and has a left-hand cut, a desperate lunge and a grapple.
- DONE: `enemy.gd` changes:
  - `boss_data()` and `attack_table` read the JSON;
  - `_boss_deflect` gives a spark, a shove and a hitstop;
  - `wound()` switches to phase 2;
  - the HP-based phase switch was removed (only THE TURN ends phase 1);
  - phase 2 yields at 0 HP, so spare / bind / execute still applies.
- DONE: the death guard (`player.gd` → `slice_level.death_guard`) and the ≤20 % HP after 40 s watcher.
- DONE: THE TURN (`slice_level._start_turn`):
  - knockdown with the weapon skidding away;
  - Nuccio placeholder (scaled modular model at 0.74) cries "Babbo!";
  - Corrado lunges to shield him; a burning beam falls with embers, an ember burst, an orange flash and the `gate_beam` mood;
  - the right arm hangs via `anim_layer._limp_ik` (generic IK).
  - Skippable after the first view.
- DONE: the mercy beat (3 s), `resolve_mercy_beat`:
  - strike → `corrado_struck_back` and `nuccio_hatred` flags, vice, a consequence log with Nuccio as witness, and HP at 30 %;
  - wait → `corrado_waited`, charity, karma mercy +1, and HP at 50 %;
  - no moralising UI.
- DONE: tests `tests/test_corrado_turn.gd`: **5 tests, 0 failed, 55 asserts** (fairness, HP floor and deflects, death guard both facings, strike/wait flags, phase 2 lands and yields). `test_buckler` was updated: 4 tests, 0 failed.
- DONE: docs updated: `06-enemies-bosses.md` §1a-bis, the `timeline.md` addendum, and the `15-demo-spec.md` addendum (the demo is the 1295 prologue only).
- DONE: a turn hard cap: if Elias never drops, THE TURN fires at 60 s (`turn.max_time`).
  - Before the cap, the exported walkthrough could never finish the boss: `walk5` had COMPLETE=false.
  - After it, the walkthrough runs the full arc: turn at 59 s, then phase 2, then spared. COMPLETE=true (`S/fix/v05/walk6/log.txt`, `walk7/log.txt`).
- DONE: the autotest now captures THE TURN: `slice_11b_turn_beam`, `11c_turn_nuccio`, `11d_phase2_wounded`.
  - New dev probe `scripts/debug/turn_probe.gd` (`turnprobe warp=214 shots=<dir>`).
- FIXED (glitch): a huge blocky white-yellow blob during and after the turn (`walk6/turn_sheet.png`, `walk7/turn_sheet7.png`).
  - Cause: the beam's ember CPUParticles used a 1 m billboard quad, and billboards ignore `scale_amount`, so 40 additive 1 m squares were drawn.
  - Fix: a 6 cm radial quad with keep_scale. The beam was also made a charred timber that falls from steep to resting near-flat on the ground. The fire light was made small and shadowed, and the `gate_beam` glow and bloom were reduced.
  - Verified with `S/fix/v05/tp_c/c.png`: blob gone. The beam rest height was still too high there, now fixed (ground + 0.24); not yet re-shot.
- OPEN:
  - Nuccio is a small placeholder, hard to read in the shots;
  - Nuccio model and portrait requested from DRAW and the bible agent (placeholder in use).

## C. Story text (1295, Option A)
- DONE: `data/story/story_dates.json`: Thursday 10 March 1295, the third week of Lent; ages Elias 16, Mira 6, Nuccio 10; the "Five years later." card. Driven via the `StoryDates` class.
- DONE: `data/dialogue/en/slice.json`:
  - prologue rewrite per the handoff: vespers, Mira (a child), Tomas, confession, the shepherd Vieri replacing the Remnant, Anselm consuming the Hosts, doors, the "Knock, Elias" last look, Tomas dying and handing over the sword, "Put it out", the oath;
  - Palestrina removed from the slice;
  - `act1.tomas_sword` is now the gate memory, Tomas not alive;
  - `act1.corrado_gate` lines are rewritten;
  - `act1.corrado_turn` is new.
- DONE: `church_level.gd`:
  - `_taken_beat` (hold guard to keep Mira's hand, which sets the `held_on`/`let_go` flag);
  - the sanctuary lamp goes out;
  - the sword is given by the dying Tomas.
- DONE: `slice_level.gd`:
  - Tomas is not built at the gate (`legacy_tomas` arg only);
  - boss subtitle "Sword for hire";
  - chapter "Prologue: The gate".
- DONE: `save_system.gd` and `manuscript_menu.gd` text.
- Tests: `test_dialogue` 3/0 failed; `test_church_prologue` 1/0 failed (473 asserts).
- DONE: end cards in `slice_level._end_slice`:
  - "The riders are gone into the dark with Mira." with a spared / bound / fallen line ("I owe you a son" now refers to the boy);
  - then "Five years later." (`StoryDates.time_skip`) and "End of the demo".
  - A `corrado_bound` flag was added.
- DONE: the 1300 comments in the church and menu were fixed to 1295. The remaining "1300" hits are asset names (`monteriggioni_1300*`), RNG seeds and style comments ("c.1300"), which are fine.
- OPEN: Mass propers wording check against the handoff (not re-read in this pass).

## D. HUD faces integration
- PARTIAL: the code is in the tree, uncommitted: `scripts/ui/elias_faces.gd`, `manuscript_vitals.gd`, `dialogue_box.gd`, `slice_hud.gd`, `tests/test_hud_faces.gd`, `CREDITS.md`.
- DONE: `test_hud_faces` 10 tests / 0 failed (205 asserts).
- DONE: `test_corrado_turn::test_hud_faces_escalate_in_phase1`: the live HUD `ManuscriptVitals.face_tier` reaches **distressed** and **critical** during phase 1, the death guard then keeps Elias alive, and the turn starts. `test_corrado_turn` now has 6 tests, 0 failed, 59 asserts (`S/fix/v05/t_turn3.txt`).

## E. Church beauty pass
- PARTIAL: stained glass, dossal, ceiling, cosmati floor, banners, lamps and the upright kneel spine are in (church1–4.py).
- Shots: `S/fix/v05/ch7_sheet.png`, `ch8_sheet.png` (ch8 has less haze, glow and fog).
- OPEN:
  - the before/after comparison against `jared_church_wip.png`;
  - cloak plank (DRAW-owned drape);
  - Mira model check;
  - Corrado materials.

## F. Mood and dynamic lighting
- DONE: `data/moods/moods.json`: church_dawn_mass, church_prayer, church_attack, town_peace, town_attack, combat, demon, boss_corrado, boss_corrado_wounded, gate_beam, grace, night.
- DONE: `scripts/world/mood_director.gd`, which blends layers base < combat < boss < beat plus hurt.
- DONE: `shaders/style/mood_grade.gdshader`, which gives coloured shadows.
- DONE in source: project AA setting is SMAA, but runtime `settings.gd:84` overrides by preset: **FXAA on Medium/Low; SMAA on High/Ultra**. The old “SMAA otherwise” statement was superseded by the perf pass.
- NOT STARTED:
  - additive light-shaft quads;
  - dithered cut-away circle;
  - half-resolution planar reflection;
- DONE in source / historical capture: thinner palette-tinted outline handoff applied; see PERF §1 evidence below.
- PARTIAL: shader warm-up and loading veil now implemented for town/church; prior probes completed, but cold-start hitch coverage, paint/input barriers and post-title gameplay are not verified. See recovery report; this is no longer NOT STARTED.

## PERF round (v0.5 perf pass, 2026-12-08, lead checkpoint cb3a4c0)
Power check: `S/fix/v05/power.py` (GetSystemPowerStatus; 2 = AC). PowerShell CIM calls are blocked in this context.
Tools (dev-only):
- `scripts/debug/gpu_bench.gd`: new variants fxaa, noaa, nomood, nograde, nohud, noparts, noomni, noomnish, nossao, noplayer, nobackdrop, scale60, scale50 and nopost; adds over18 counts and `--scale=` / `--quality=`.
- `scripts/debug/cpu_bench.gd`: per-script and per-class CPU toggles.
- `scripts/debug/gpu_passes.gd`: run with `--gpu-profile`; `S/fix/v05/gpuprof.py` takes medians.

Findings (Iris Xe, 1920×1080 fullscreen, vsync off, Medium, scale 0.77):
- Per-pass GPU (`S/fix/v05/passes2.txt`):

| Pass | GPU ms |
|---|---|
| Opaque | 3.3 |
| **SMAA** | **2.2–2.5** |
| Depth pre-pass | 2.0 |
| Shadows | 1.2 |
| Canvas | 0.9 |
| Glow | 0.6–0.7 |
| Tonemap | 0.5 |
| Transparent | 0.7 |

  Total 10–16 ms. It drifts upward over a run (thermal / power limit while charging).
- Scripts are **not** the cost: frame time with all `_process` off is ≈ frame time with it on (`cpu3.txt`).
- Lowering the render scale to 0.5 barely moves the frame (bench3), so the cost is mostly fixed per-frame work (post, pre-pass, shadows) rather than 3D fill.
- Change 1: `settings.gd` uses **SMAA only on High/Ultra and FXAA on Medium/Low**. Saves about 2 ms GPU on Iris Xe, which auto-detects Medium.

More findings (AC, Medium, 1080p fullscreen, scale 0.77):
- **Script/physics main-thread time is small.** Measured with `cpu_phase.gd` and the `PHASETICK` wall-clock probe in `slice_autotest.gd`: process ≈ 1.4–2.8 ms; physics ≈ 0.8 ms out of combat and ≈ 3.3 ms in combat.
- **The frame is GPU / render-bound.**
  - Out of combat: frame ≈ 15–18 ms against GPU 13–14 ms.
  - In combat: 25–30 ms frames (31–40 fps in `walk9`) against GPU ≈ 15.5 ms. Being investigated with `scripts/debug/combat_bench.gd`.
- Tonemap shows 2.4–2.8 ms. It includes the glow composite: glow off saves ≈ 2.3 ms total (`tm_*.txt`). Adjustments and AA barely matter. The FSR1 upscale costs about the same as bilinear (`tm2_*.txt`).
- Depth pre-pass disabled for Intel via the project setting: the A/B showed no clean win (the pre-pass remained ~2 ms, i.e. the override did not apply on this setup). **Not adopted.**
- Glow upscale linear vs bicubic: −0.2–0.4 ms in tonemap (`gu_*.txt`), but the total is noisy. Kept as a candidate for Medium/Low.
- DRAW outline handoff (§1), applied in `style_figure.outline`:
  - ink at 1.2 screen px, capped at 6 mm world;
  - room ink: church `#130f18`, town `#13161d`;
  - no ink on hair or transparent surfaces;
  - a facing fade on skin;
  - COLOR normals per surface where present.
  - Verified with `cast_capture ink=handoff` vs the in-game path on Mira: 0.07 % of pixels differ by >16/255 (`S/fix/v05/ink/mira_cmp.png`).
  - **Perf cost:** +0.4–0.8 ms GPU, +150 k prims (`bench_ink.txt`).
- §2: the drawn look is now albedo-only. `dye_elias` and `_strong_rim` are skipped when `DrawnLook.enabled()`. `Game.key_dir_screen` is set per level: church (−0.6, 0.8), town (0.7, 0.7).
- §3 MercyCloth spring bones: **PARTIAL** (implementation present; symmetry and AC budget acceptance remain open). `assets/characters/mercy_cloth.gd` also retains startup-reset/dev-flag changes from the interrupted investigation; not a verified fix.
  - **Presets per kind:** cape/cloak, veil/coif/hood, hair, strap, mail, robe.
  - **Collision:** the json capsules plus a ground plane re-placed each physics tick.
  - **Facing flip:** resets the simulator.
  - **Forces:** −body-acceleration × 0.02, idle wind 0.15 m/s² at 0.3 Hz (30 % indoors) and a landing/take-off impulse. All forces are world-space; rotating them into skeleton space made mirroring worse in an A/B.
  - **Optional `held_15hz`:** cape and hair publish every 4th frame.
  - Sets the `spring_cloth` meta so DRAW's shader sway steps aside.
  - Deviation: it uses the idle modifier callback rather than PROCESS_PHYSICS, because that mode is per skeleton and would move FootIK and AnimLayer onto physics ticks.
  - **Auto-attach:** `CharacterModel.setup` defers attachment for a sibling `<name>_cloth.json`; the wrapper rejects rigs without matching bones. Current JSON files include Mira and Elias BC. Player spawn still uses `elias/elias_modular.glb`, so Elias BC cloth is **not wired into the live player**. A blanket claim that all cloth is inert is not established without checking the current Mira rig.
  - **Historical `tests/test_cloth.gd`: 5 tests / 16 asserts, 0 failed; NOT a symmetry acceptance result.**
    - 9 chains, 8 capsules and the plane are built.
    - No NaN poses; worst stretch 1.000× (limit 1.2×) over run, turn, jump, attack, guard and kneel.
    - 2 resets on 2 flips.
    - 15 Hz hold: 10 publishes in 40 frames.
    - Cost 0.09–0.22 ms per character (budget 0.25). Measured on battery, so this needs an AC re-check.
  - **OPEN:** older logs show ~10 cm in the purported pre-turn window and 67–82% of frames within 3 cm. Recovered same-facing control completed at 100%/0.000 m. Later startup-reset run improved the early metric to 0.0247 m but still had 0.677 m worst divergence and only 86.5% within 3 cm. No cause is proven.
  - **Measurement caveat:** “pre-turn” currently means first 125 process samples, not the full labeled phase; distance is folded-tip centroid error, not per-chain maximum. The pre-existing 15 cm assertion and all tolerances are unchanged. Static dev flags survive fixture teardown. See recovery report before the next experiment.

### The real cost: FootIK in GDScript (combat)
`scripts/debug/combat_bench.gd`: piazza fight, 3 enemies + Elias, Medium, 1080p fullscreen, scale 0.77.
FootIK cost per frame for all 4 characters, and the resulting frame time:

| Change | FootIK ms (rays/frame) | Frame avg / p95 (ms) |
|---|---|---|
| Before | **8.0** (400) | 22–24 / 32–36 |
| Mesh signature checked every 20 frames instead of every frame | 8.0 | ~23 |
| `sole_points` caches the bone pose; one reused ray-query object; verify rays deduped on a 2.5 cm grid | 5.4 (223) | ~21 |
| Non-player verify pass every other frame (cached correction); grid 4 cm; ≤2 passes | 4.4 (102) | ~22 (noisy) |
| **Flat-support skip:** heel/toe hits coplanar (≤2 mm, same collider, n.y > 0.7) → skip the per-sample verify | **1.45** (16) | **16.6–18.4 / 25–29** |

Final FootIK flat-skip rule:
- Heel and toe normals agree, with n.y > 0.96 (≤ ~16°).
- The toe hit lies on the heel plane within 2 mm.
- Same collider.
- 4 "ring" rays 12 cm around the foot also lie on that plane, so a kerb, step or wall-top edge beside the foot disables the skip.

Sloped ground, stairs and edges still get the full per-sample verify. The verify pass stays at 3 iterations, the full grid and full rate; the half-rate and grid shortcuts are opt-in dev flags only, because they failed slope25 by 1–8 mm.

**`test_foot_contact`: 672 asserts, 0 failed** (all 7 kinds × 7 terrains, headless).

Combat bench after the change: FootIK 2.2 ms (48 rays/frame), frame avg 17.5–19.5 / p95 24–30 (was 22–24 / 32–36).

### Medium/Low presets and dynamic resolution
- **Medium:** volumetric fog off (depth fog stays); omni-light shadows off.
- **Low:** scale 0.77 (was 0.6), no sun shadows, no glow.
- The autotest accepts `quality=N` so presets can be measured.

| Walk (editor, 1080p fullscreen, scale 0.77, AC) | avg | p50 | p95 | p99 | max |
|---|---|---|---|---|---|
| walk11, before presets (old Medium) | 22.90 | 19.07 | 41.26 | 63.63 | 371 |
| walk12, new Medium | **16.74** | 15.75 | **20.51** | 33.89 | 1683 |

**Dynamic resolution is now opt-in (`dynres` arg).** The walk12 hitches of 0.3–1.7 s at u≈146 came from the scale flapping between 0.65 and 0.77: GPU time sits right at `DYNRES_HIGH_MS`, and every scale change reallocates the render buffers.

Next: re-measure Medium and Low with dynres off, three AC runs at shipping settings. This was historically blocked by BatteryStatus 1 (92%); current recovery snapshot is Online, but the heavy slot is reserved for another child. **Not run in this recovery.**

Other changes: glow upscale is set to linear (project setting) for the minor tonemap saving.

## Window policy (Jared, latest)
Every visible run (captures, autotests, walkthroughs, the exported game) is launched with `--fullscreen`, and screenshots come out at the **screen size, 1920×1080**. Headless runs stay headless. The shipped default window mode is unchanged.
- Not changed: `scripts/tools/run_visual_qa.py` still hard-codes the off-screen 1600×900 placement. FIX launches directly with `--fullscreen` instead.

## G. Jitter, asymmetry, prayer, buckler
- DONE earlier: `test_combat_jitter` and `test_run_symmetry` pass (v0.5 round). Prayer IK and upright kneel are in.
- OPEN: buckler clipping and current exported animation/prayer audit. Warm-up/loading is PARTIAL, not unstarted; see F and recovery report. The cloth mock is not evidence that cloth caused the live run-speed/jitter symptom.

## H. Suite, export, verification
**Historical checkpoint evidence only — existing export/ZIP are STALE. No final suite/export/walkthrough was run during recovery.**
- DONE (historical): full suite (`--fullscreen`, visible): **RESULT 97 tests, 0 failed, 2099 asserts, 1016.8 s**. Log: `S/fix/v05/suite2.txt`.
  - It includes `test_corrado_turn`, `test_hud_faces`, `test_buckler`, `test_dialogue`, `test_church_prologue`, `test_combat_jitter` and `test_run_symmetry`.
  - Caveat: the end-card edit landed while the suite was already running.
- DONE (historical; STALE): export: `godot/builds/windows/MERCY.exe` + `MERCY.pck` (`S/fix/v05/export6.log`, exit 0).
- DONE (historical; STALE): package: `godot/builds/MERCY-windows-v0.5.zip` (overwritten).
  - 720,856,265 B; SHA256 `03817d6ce3f9a60e8a718d7738308bb82c5f84810d8e46da81214d2a9257e983`; ZIP_TEST OK.
  - exe SHA `8f8ac7f3…`, pck SHA `f4d92057…`.
  - The README was updated for 1295, the vigil, Corrado and AA.
- DONE: unzipped smoke test plus exported walkthrough (`S/fix/v05/walk8/`, 26 shots at 1920×1080 fullscreen, `log.txt`):
  - the CHURCHTEST finished confessed;
  - the slice ran the turn at 59 s, then wait, phase 2 and spared;
  - COMPLETE=true; penetrations 0, opaque failures 0; exit 0.
  - Boss sheet: `walk8/walk8_boss.png`. The blob is gone and the beam rests on the ground.
- **FAIL, perf** (on AC at 35 %, fullscreen 1920×1080, scale 0.77): avg **21.77 ms**, p50 18.35, p95 **37.16**, p99 63.9. Average rgpu is **14.9 ms**.
  - It misses the 16.6 / 18 ms targets and the ~11 ms GPU goal.
  - This was measured at 1080p, not the spec's 1600×900, because Jared asked for fullscreen windows; it is still likely over budget.
  - This is the older exported walk8 baseline; subsequent source perf profiling and preset changes are recorded above. Do not substitute either this old export or a source-only pass for final exported perf acceptance.
- NOT STARTED for v0.5-final:
  - full suite on the final frozen tree (`suite2.txt` is historical and predates the latest warm-up/cloth/art edits);
  - export;
  - exported walkthrough;
  - unzipped smoke test;
  - perf on AC.
