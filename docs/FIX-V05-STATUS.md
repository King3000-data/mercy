# FIX v0.5: status checklist (live; updated as work lands)

Shots root: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/` (abbreviated `S/`).
Repo is uncommitted (no commits by FIX). Visible Godot runs now use `--fullscreen` (Jared, latest): screenshots are at the screen size. This supersedes the brief's off-screen rule. Power at last check: **on battery, 43 %**. Perf must be measured on AC.

Legend: DONE (with evidence) · PARTIAL · NOT STARTED

## A. Ortho camera decision
- PARTIAL: ortho is **ON by default**. Code: `scripts/camera/side_on_frame.gd`.
  - `ORTHO := true`; `ORTHO_SIZE 9.0` gives Elias ~19 % of frame height. The church uses size 7.5.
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
- DONE: SMAA is set (`screen_space_aa=2` in project.godot).
- DONE: `settings.gd` uses FXAA on the lowest quality preset and SMAA otherwise.
- NOT STARTED:
  - additive light-shaft quads;
  - dithered cut-away circle;
  - half-resolution planar reflection;
  - thinner tinted outlines;
  - shader warm-up.

## Window policy (Jared, latest)
Every visible run (captures, autotests, walkthroughs, the exported game) is launched with `--fullscreen`, and screenshots come out at the **screen size, 1920×1080**. Headless runs stay headless. The shipped default window mode is unchanged.
- Not changed: `scripts/tools/run_visual_qa.py` still hard-codes the off-screen 1600×900 placement. FIX launches directly with `--fullscreen` instead.

## G. Jitter, asymmetry, prayer, buckler
- DONE earlier: `test_combat_jitter` and `test_run_symmetry` pass (v0.5 round). Prayer IK and upright kneel are in.
- OPEN: buckler clipping check; warm-up and loading screen.

## H. Suite, export, verification
- DONE: full suite (`--fullscreen`, visible): **RESULT 97 tests, 0 failed, 2099 asserts, 1016.8 s**. Log: `S/fix/v05/suite2.txt`.
  - It includes `test_corrado_turn`, `test_hud_faces`, `test_buckler`, `test_dialogue`, `test_church_prologue`, `test_combat_jitter` and `test_run_symmetry`.
  - Caveat: the end-card edit landed while the suite was already running.
- DONE: export: `godot/builds/windows/MERCY.exe` + `MERCY.pck` (`S/fix/v05/export6.log`, exit 0).
- DONE: package: `godot/builds/MERCY-windows-v0.5.zip` (overwritten).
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
  - Not yet profiled: the cost of moods, HUD faces and drawn Elias, and the change from FXAA to SMAA (`project.godot` went from screen_space_aa=1 to 2).
- NOT STARTED for v0.5-final:
  - full suite (`suite1.txt` was before the redesign);
  - export;
  - exported walkthrough;
  - unzipped smoke test;
  - perf on AC.
