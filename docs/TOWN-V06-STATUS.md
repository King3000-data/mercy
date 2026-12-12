# Town v0.6 quality pass — status (town helpers #3/#4, 11 Dec 2026)

**Helper #4 (current):** run tag `f1`+ (fullscreen batch4.sh). Changes in flight: presets Low 0.62 / Medium 0.67 / High 0.77 / Ultra 0.85, all FSR 1 with sharpness 0.1, High omni shadows off; fire wash lights only on the 2 nearest fires (`FIRE_WASH_LIGHTS`); cloud root cause found (see 1c); MultiMesh duplicate error fixed (`style_world._copy_multimesh`); station_shots `pick=x:y;..` (geometry under a screen point) and extra perf categories (ink post, sun, grass, smoke, screen AA).

### Helper #7 (12 Dec ~03:00–): captain fight to finish standard — IN PROGRESS
- **Horse (CC0):** Quaternius "Horse" (Ultimate Animated Animals, poly.pizza `qvTrSG9pZF`, licence page checked = CC0). Restyled in Blender by `scratch/horse/build_horse.py` → `godot/assets/characters/beasts/horse.glb` (+ `horse_grey_paint.png` for the grey rider): painted coat, 1.6 m at the withers (mane excluded from the measurement), dark caparison with hem spring chains, period saddle, bridle/reins, `Seat` and `Bow` sockets. Clips: Idle/Walk/Gallop/Gallop_Jump/HitReact (no rear clip in the pack). Credited in `CREDITS.md`.
- **Clips:** `scratch/horse/build_anims.py` → `godot/assets/characters/anims/mercy_anims.glb` on the UAL skeleton: `Knockdown_Back` (UAL2 Hit_Knockback), `GetUp_Back` (UAL2 LayToIdle, a real rise from the back), authored `Ride_Idle`, `Ride_Charge`, `Carried_Over`. Loaded through `Retarget.EXTRA` (`retarget.gd`), listed in `CharacterModel.CLIPS`.
- **Code:** new `scripts/level/mount.gd` (class `Mount`: horse on the rail, gait from speed, wheels at a turn rate, seats a rider's pelvis on `Seat`, drapes a carried model on `Bow`). `gate_captain.gd` rewritten: captain and Corrado mounted; Corrado rides out; the first knockdown unhorses the captain (horse bolts to the gate); final beat = grey horse gallops in with Mira carried over the saddle, wheels, leaves; the captain remounts and rides after her. `enemy.gd`: mounted moveset = cut + ride_down; ride_down is a 9 m/s gallop pass (`lunge 9`, long run-out in recover). `slice_level._solid`: a mounted attacker isn't solid during its pass. `player.gd` knockdown: `Knockdown_Back` → lie 0.6 s → `GetUp_Back` (Death01 fallback kept only if the clips are missing).
- **Helm:** `style_cast.gd` great helm is now grey iron `5a5f6a` with raised bright riveted bands (brow, below-slit, rim, crown strap) — `_helm_bands()`.
- **Demon cloak plane:** `style_figure._shroud()` rebuilt: a two-shell mantle that wraps the shoulders and hangs close with folds (the old sheet flared 1.05 m sideways = the flat wing).
- **Arena moved** off the gate tower (`slice_level.gd` captain: trigger 204, lock [195,213], spawn 209.5). At u≥214 the near tower wall hid the horses and the knockdown at the 0.70 camera.
- **Run h7c (05:28–05:38): COMPLETE=true**, 8/8 ENC, `CAPTAIN knockdowns=3`, intro mounted, Mira carried (`clip=true`), no SCRIPT ERROR, PERF avg 17.9 ms / p99 32.5. Captures are in `mercy-workfiles/caps/town_v06/h7c/autoslice_11*.png`.
  - Verified by eye: `11b2_gallop_pass` shows the captain on the tacked horse in a gallop with the banded iron great helm. `11b_captain_fight` shows Elias thrown flat on his back while the horse runs out of frame-left.
- **OPEN (not finish standard yet):**
  1. The rider's legs hang straight down the horse's flank to the ground, so Ride_Idle/Ride_Charge isn't straddling. Check the leg keys in `build_anims.py`, and whether enemy.gd `play()` calls bypass the alias.
  2. The grey horse with Mira is **not in frame** in `11e0`/`11e1` (Elias and the downed captain only). Check the grey Mount's position against the camera, and `horse_grey_paint.png`. To debug, run with `--` feature `mount_debug` (MOUNTDBG prints in `mount.gd`).
  3. `11b3_elias_down` framing: Elias is at the right edge.
  4. Demon mantle rebuilt but not yet eye-checked (`h7c/autoslice_07*`).
  5. Hound, u66 canopy and pole crops not redone.
  6. Full tests: `tests_h7` was queued after h7c (`scratch/town/tests_h7.out`). There was no RESULT at 05:47; read it when it lands.

### Helper #6 handoff (12 Dec ~01:40): play-through COMPLETE 7/7 + captain + end cards; captain fight built (art gaps listed)
**Play-through CONFIRMED (run `h5`, after all fixes; `scratch/town/h5_auto.log`, caps `caps/town_v06/h5/`):** `ENCOUNTERS fought=7 of 7 roamers=4`, `CAPTAIN knockdown 1/2/3`, `BOSS captain knockdowns=3 enc_done=true`, `COMPLETE=true boss=true corrado_mill_untouched=true`, end card shot. PERF avg 16.95 ms, p50 16.55, p95 20.8, p99 32.5.
**Test suite FINAL (12 Dec 02:34, `scratch/town/tests_final.log`): `RESULT 110 tests, 2 failed, 3042 asserts, 719.5 s`.** The two failures:
- FAIL `test_foot_contact` (known).
- FAIL `test_run_symmetry` ("faces the run direction both ways (R 0.71, L 0.71)"). This comes from another helper's `actor.gd` three-quarter stance (`rw *= 0.5`). That helper edited `actor.gd` at 02:34:39 to blend the stance to 0.72 while running, 10 s after this run had loaded the old file. **Re-run `--only=run_symmetry` to confirm.**

The new `test_gate_captain` passes 4/4. `church_prologue` passed in this run.

**Earlier full run (01:37):** `tests.log` showed `RESULT 106 tests, 2 failed` (foot_contact plus church_prologue "altar present"), but that log was likely stale or overwritten, so the final run above supersedes it.
**Captain readability after dye fix (h5 `11b`):** the captain now reads as dark charcoal cloth with a tan gambeson panel, no longer a pure silhouette. But his head still reads as a **dark hood, not an iron great helm**, so the helm mesh/scale needs a close-up check. The arena camera was pulled back slightly, from 0.62 to 0.70, because the captain sat at the right frame edge during the approach. Neither change has been captured again since.

**Earlier run (h4):** full autotest, Medium preset, fullscreen; log `scratch/town/h4_auto.log`, caps `caps/town_v06/h4/`):** `ENC 1..6` + `ENC 7 captain`, 4 roamers fought, `CAPTAIN knockdown 1/2/3`, `KNOCKDOWN elias` ×3, `BOSS captain knockdowns=3 enc_done=true`, `COMPLETE=true boss=true corrado_mill_untouched=true`, end card shot `13_end_card` ("The torches go out into the fields with Mira." / "Elias falls in the burning hay at the gate."). `PHYSICS penetrations=0`, `OCCLUSION opaque_failures=0`. (h4 printed "of 8"; the count now excludes the parked mill encounter → "of 7".)
- **Roamer soft-lock fixed.** Autotest: `_roamer_ahead()` + `_fight(..., roamer)` fights roamers in the lane (they yield/are spared), rolls through if unresolved; roamer target tracked by instance id (a captured freed Object spammed 370× "Lambda capture was freed"). Real player: `slice_level.clamp_bodies` — a roamer outside a locked set piece stops being solid after Elias presses into it for 2 s (he shoulders past); fight/roll/jump unchanged. Untested by a human pad session.
- **Autotest render scale.** It forced `scaling_3d_scale = 1.0`; now it applies the active preset (`Settings.set_quality(Settings.quality,false)`), `scale=` arg overrides. Log line: `AUTOTEST render quality=Medium scale=0.62 mode=1`. Autotest FPS (Medium, includes QA physics/occlusion probes and screenshot readbacks): avg 17.47 ms, p50 16.91, p95 22.6, p99 33.8; PERFTICK avg 54.6 fps — use station FPSREP runs (Helper #5 table) for the 60 fps verdict, not the autotest.
- **Wall-walk music CONFIRMED** (run `h1`, `h1_fork.log`): `FORK_MUSIC on_wall target=ridge zone_req=ridge fork_active=true`, `back_on_street target=chase_town`. Fix: `_music()` picks "ridge" whenever `style_fork.active` (u restarts on the spur rail).
- **Sharpness verdict (Low/Medium 0.62 + FSR1 0.1), full-size crops `ink_q1_066.png`, `ink_q2_141.png`:** acceptable. Stone joints, window frames, ink outlines on Elias and roof edges stay crisp; no shimmer seen in stills; the only softness is fine stone grain and far hill texture, which reads as painterly rather than blurred. HUD/text is native res. Not a blocker; re-check in motion on a pad session.
- **Floating pole verdict:** it is Elias's staff, held upright by `StaffGrip` in the right hand (u66 and u141 crops: the shaft passes through the fist). Not floating; no change.
- **Gameplay-size review (h4 caps):** u139/141 tower base: no dark slab after the cart removal (fixed). Windows/room boxes: recessed openings with sills, shutters and lit interiors read correctly at gameplay size; no flat boxes found. Foreground layer: dark ground lip with grass silhouettes reads as a foreground band; OK. Canopy behind the HUD: not present at these stations; not re-checked at the u66 olive. **Manifestation demon (07):** reads as a dark hooded smoke figure, but a flat dark-green wing/cloak plane is visible at its back. **Open.** Hound billow: no hound in frame in h4 caps; **still not inspected.**
- **wall_plaster / wall_stone:** not applied (plaster's faint repeat is still visible in tiles; stone not needed).

**1295 gate captain fight (NEW, `scripts/level/gate_captain.gd`, relocatable controller):**
- ENCOUNTERS: new `captain` entry (trigger 212, lock 199–219, `boss_captain`, `arena_cam`). The old `corrado` entry is kept intact with `"mill": true` — the lane skips it (`_beats`, `_stage_ahead`, `_stage_all`) but tests/probes still drive it; THE TURN / Nuccio / mercy code untouched for the 1300 mill.
- Enemy kind `captain` (enemy.gd/style_cast.gd): elias_modular rig, mail, dark surcoat dye, closed flat-topped great helm (lathed mesh + dark sight slit/vertical strip), sword. Attacks: cut 0.55 s, thrust 0.6 s, **ride-down** 0.85 s unblockable red flash + **knockdown**; every blow recovers ≥ 0.75 s. Hyper-armour while swinging; never dies (hp floor; he is Ruffo, A12).
- Beats (pauses held): intro — Elias/Mira/Corrado lines (`act1.captain_gate` in slice.json), Corrado lifts his sword at the boy, holds, lowers it ("One rider lowers his sword…"), walks out; fight; at 2/3 and 1/3 hp the captain is thrown down (Death01 to the floor frame, held 1.2 s, get-up = the clip reversed), a still beat, then he comes again; at the floor: third fall, horse sfx, "Hooves at the gate. A grey horse wheels in the firelight.", Mira's cry, he rises and goes out through the gate after her → encounter clear → end cards.
- Player: new `knock_down(from_u)` + `"down"` state (Death01 fall, hold, reverse get-up; i-frames 2.4 s). Enemies do not start attacks on a downed Elias.
- Camera: arena lock — centred between the fighters, clamped to the lock, pulled in to 0.62× distance (fighters ~45 % of screen height, mid-screen).
- Test: `tests/test_gate_captain.gd` (telegraphs, knockdown/get-up, hp floor, lane wiring).
- **Gaps (honest):** (1) **No horse** — no horse model exists; the captain fights on foot and the "mounted" part is only horse sfx + toast text. Needs a horse asset (Blender/licensed) and a mount/dismount beat. (2) **Enemy figures read near-black at the gate** (captain and Corrado; pre-existing — the old Corrado capture `caps/town/auto1/slice_11_corrado.png` shows the same) with a flat tan panel at the back; needs an enemy fill/rim light or a dye/material fix. (3) The "down" pose at gameplay size reads as a collapse onto one knee/hand rather than flat on the back (Death01 has no true lying frame in-arena); a dedicated knockdown/get-up clip would be better. (4) Mira is heard, not seen.

Not done this pass: hound billow before/after, canopy at the u66 olive, demon flat wing plane, horse.

### Helper #5 handoff (12 Dec 00:30): Low/Medium at 60 fps; High is borderline; captain fight NOT STARTED; play-through blocked by an autotest roamer stall
**FPS, fullscreen 1080p on AC, u66 with fire** (logs `scratch/town/g1_*.log`, `g2_*.log`; FPSREP = repeated 3 s samples, about ±6 fps run to run):

| Preset | u66 fire | u141 fire | Status |
|---|---|---|---|
| Low 0.62 | 80.2 (reps 76.6 / 78.3) | 69.6–83 | **holds 60** |
| Medium 0.62 | 68.5–72.6 | 61.4–65.7 | **holds 60**; at scale 0.67 it was not reliable, so it was reverted to 0.62 |
| High 0.67 (was 0.70) | 51–67, mostly 60–63 | 54–68 | **borderline, about 60 ±6**; not guaranteed |
| Ultra | not re-measured (29 at f3) | | stronger GPUs |

Changes:
- **Ink outline shaders.**
  - Both ink shaders now multiply onto the image (`blend_mul` + `line_mul`) instead of mixing with a copy of the screen, so the full-screen copy is gone.
  - New `shaders/style/depth_ink_lite.gdshader` for Low/Medium (tier < 2): depth only, 4 taps, and it never reads the normal-roughness buffer.
  - `depth_ink.gdshader` (High/Ultra) is fixed at 8 taps.
  - The swap happens in `scripts/world/ink_quad.gd`, which `style_world.ink_camera` attaches.
  - The ink pass now costs 0.2 ms, down from 4.0 ms.
- **Sun shadows.** Max distance is 30 m below Ultra (was 40).
- **Fog.** Removing fog on Low measured as noise (−0.9 ms), so the fog presets are unchanged.
- **Auto-detect.** Left at Medium for Iris Xe, the highest preset that reliably holds 60. High is not safe on this GPU.
- **Sharpness.** Crops `scratch/town/ink_q1_066.png` and `ink_q2_141.png` (f3 vs g1) were viewed, but no written verdict was recorded. Re-check before calling this done.

Reviews:
- **Clouds.** g2 `st` 8-frame set at u141: the clouds are soft painted masses with visible drift. Parallax was checked only by eye, not measured: `cloudshift.py` needs numpy, which is not installed.
- **Grass MultiMesh error.** The `style_world.gd:82` error does not appear in any g1/g2/g3 log.
- **Windows and room boxes.** Not re-reviewed this pass.

Dressing:
- **Dark slab at the u141 tower base.** The triangle pick resolved it to the procedural box-and-disc cart (`style_dressing._cart`, `wood_dark`). Carts are now placed only on the approach road (u25); town uses the modelled TOWN_PROPS. Needs an after capture.
- **wall_plaster.** Wrap seam blended (offset plus feathered composite) and the orange desaturated, via `scratch/town/fix_plaster.py`. The original is backed up at `mercy-workfiles/backup/wall_plaster_orig.png`.
  - Seen in the 2×2 tile view: no hard seam line, but a faint repeating soft blotch.
  - `matseam` still reports a top/bottom ratio of 2.66, which may be a metric artefact.
  - Not yet applied in game.
- **wall_stone.** OK (ratio 1.0–1.2); not applied.
- **Hound.**
  - `smoke_beast.gdshader`: new vertex `billow` (0.16, rising noise) and a coarser, wider wisp discard.
  - `enemy.gd`: smoke trail raised to 56 particles over 1.6 s.
  - g3 `bn` ran clean, but the gameplay-size before/after has not been inspected yet.
- **Canopy behind the HUD, floating pole, foreground lip.** The pole crop at u66 was reviewed, but the verdict was not recorded. **Still open.**

Play-through and wall-walk (g3):
- **Wall-walk (fork test).** It passes: enter, ascent, descent and return all OK.
  - **Bug found:** the music target was `""` on the wall. `_physics_process` returned before `_music()` whenever `style_fork.active`.
  - Fixed in `slice_level.gd` (calls `_music()` before the return). Re-run the fork test to confirm `target=ridge`.
- **Full autotest.** `AUTOTEST stuck u=3.68`, 0 of 7 encounters.
  - Likely cause: the walk loop only stops for encounters, Tomas or the shrine, so it never engages the u9.5 spearman roamer, which blocks the lane.
  - Fix still needed in `slice_autotest.gd`: in `run()`, stop when a roamer is within about 3 m and fight it.
  - Not yet established whether this is an autotest-only stall or a player soft-lock.
- **Autotest Medium FPS** ran at about 45 with `scale=1.00` in PERFTICK. The autotest apparently does not apply the preset render scale; check this before trusting its FPS numbers.

Not started: the captain fight (step 4) and the test suite (step 6).

### Helper #4 handoff (23:35): 60 fps is NOT met at u66 with fire; captain fight and play-through NOT STARTED
**FPS, fullscreen 1080p on AC (avg fire / no-fire, GPU ms), run tag f3** (logs `scratch/town/f3_q*.log`):

| Preset (scale, FSR) | u141 | u66 (worst) | vs. before (u66 fire) |
|---|---|---|---|
| Low (0.62) | 76.0 / 76.2 (11.5) | **58.3** / 70.2 (15.1) | 51.2 |
| Medium (0.62) | 67.1 / 66.9 (13.3) | **56.6** / 63.4 (15.8) | 44.1 |
| High (0.70, no omni shadows) | 58.5 / 56.5 (15.6) | **44.5** / 48.2 (20.8) | 24.9 |
| Ultra (0.85) "stronger GPUs" | – | 29.2 / 31.6 (33.1) | 25.9 |

f1 (before the f3 cuts) was: Low u66 56.2, Medium (0.67) u66 49.1.

**Applied for f3:**
- Medium scale 0.67→0.62; High 0.77→0.70.
- Key light shadow is one orthogonal map below Ultra (`slice_level.gd`). It had used 2 splits; the sun cost about 3.5 ms.
- Backdrop SubViewport scales 0.42/0.5/0.6/0.8 (`ortho_backdrop.gd`).
- Smoke amount × `Settings.fx_density()` (0.5/0.6/0.8/1.0).
- One fire card layer fewer per clump on Low/Medium (`fire_fx.gd`).
- Grass batches shuffled for even thinning (`style_dressing.gd`).

**Remaining GPU costs** (perf=1, Medium u66, f2): ink post 4.0 ms, actors 4.0, sun 3.5, fog 3.0, multimesh 2.7, smoke 2.3. Removing the particles did not save time (measurement noise).

**What next** to get the last 2–4 ms on Low/Medium:
- Cheaper `depth_ink` (half-res, or fewer taps);
- turn off fog on Low;
- turn off key-light shadows on Low (already off).

High needs about 4.5 ms more. Most likely it needs scale 0.62 plus all of the above.

**Auto-detect:** `auto_detect` still maps Intel non-Arc to Medium. No preset holds 60 at the u66 fire station yet. Medium holds 60 everywhere except the fire stations. Revisit once the remaining costs are cut.

**FSR sharpness check at 0.62:** viewed at full size (f3 st066). The image is acceptable and not mushy. Ink lines are slightly soft.

**Clouds** (bd_sky mipmaps now generated; cloud bands use card UV.y):
- Before, at st141, all bands moved together at about 2–4 px/s.
- After (f2), the bands drift left at about 8–9 px/s with parallax: -31, -60 and -41 px after 7 s.
- At st205 the lower two bands show no shift. That band region is covered by the town.
- Root cause: `bd_sky.png.import` had `mipmaps/generate=false`. Because of that, `textureLod(grad_lod)` returned the full-detail image, the detail bands carried almost no signal, and only the slow `grad` term moved. The UV.y band split also only ever showed one band, because the camera sees only card UV.y ≈ 0.05–0.55.
- Still to do: check that the cloud masses read as soft masses across 8 frames (f2 `seq=8`). Raising the per-band speeds further may help.

**Set dressing:**
- **Window depth:** done in code.
  - `shaders/env/window_recess.gdshader` replaces the flat "hole" fill on dressing windows. About 45% of windows are dark rooms, 35% lit and 20% burning.
  - `shaders/env/house_interior.gdshader` adds a room box inside each kit house (`_house_interiors()` in `slice_level.gd`; 26 made: 9 dark, 11 lit, 6 burning).
  - Full-size before/after review is still owed.
- **Hound:** `smoke_beast` was recoloured cooler and darker. The ember rim was halved and narrowed, lamp light is desaturated on the body, and a wisp-fray discard was added. The smoke stream now runs along the back and trails behind it (`enemy.gd`). In f3 (banish_141_0) it reads as a charcoal/violet animal, no longer red-brown. It still reads as a solid wolf: the fray is not visible at gameplay scale. Next step: raise `wisp` and the noise scale, and add more trailing smoke.
- **Dark slab** behind the hound at the base of the u141 tower: this is still there. Pick it with `pick=` at about 900:700 in a st141 run.
- **HUD canopy, floating pole near Elias, foreground layer:** not done. The pole is likely Elias's staff (`StaffGrip` / `drawn_staff`); verify it with a pick.
- **MultiMesh "different size" error:** fixed (`_copy_multimesh`).

**Not started:** wall_plaster seam/grade fix, wall_stone, the 1295 gate captain fight (step 5), and the roamer play-through (step 6).

**Tests:** RESULT 106 tests, 2 failed (`church_prologue` furniture is the church lane; `foot_contact` is known), 1650 asserts. They have not been re-run since the f3 edits.

Brief: docs/agent-briefs/demo-gaps-2026-12-11.md, docs/design/demo-progression.md. Older log: godot/docs/TOWN-CHASE-STATUS.md.
Captures: `C:/Projects/Personal/Games/mercy-workfiles/caps/town_v06/<run>/<name>/`.
Tools (scratch `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/town/`):
- `batch3.sh <tag> "name|args" ...`: ONE HEAVY.lock for several Godot runs, off-screen 1920x1080. Env `IMPORT=1` reimports new textures; `CHECK=1` runs a parse check. Logs go to `<tag>_<name>.log`.
- `godot/scripts/debug/station_shots.gd` args:
  - `at=u,u,..` stations to capture
  - `seq=N` N extra frames, 1 s apart
  - `banish=1` spawns a hound and banishes it; frames 0/15/45/80/130
  - `quality=0..3` sets the preset (unsaved)
  - `fps=1` vsync off; fire vs no-fire avg/p95/cpu/gpu
  - `perf=1` GPU breakdown: hides particles/omni/backdrop/multimesh/cards/actors in turn, toggles fog/glow/ssao/volfog, tries scale 0.5, counts instances
- `cshift.py <dir> <station> [x0 x1 [y0-y1 ...]]` measures cloud drift (px) per band from the seq frames.
- `make_lane.py` builds the town lane ground texture.

Runs:
- a1/c1/d1: helper #2's runs.
- **e1**: first run of all of helper #2's code (all RC=0).
- **e2**: this helper's fixes (in progress).

| # | Item | State | Evidence |
|---|------|-------|----------|
| 1 | Uncaptured code runs | DONE (e1) | All e1 runs RC=0 with no script or shader errors. UI top band, bigger roof fires, fire cull, beam staging and hound shader all render: `e1/cmp_d1_e1.png`, `e1/turn_sheet.png`. One runtime error per run: `Lambda capture at index 0 was freed`. Its source was the beam light timer lambda in `slice_level._make_beam`; now held by weakref (verify in e2). turn_probe placed the player at u=4.8 because the Actor re-derived u; fixed with `_place()`. |
| 1b | Hound + banish | MOSTLY DONE (e2) | e1 `e1/banish141.png`: wolf ~2 m tall, pale pink and faceted. Fixes: `enemy._fit_visual_height(1.05)` (log `HOUND fit top=2.67 scale=0.39`); smoke_beast diffuse 1.6 -> 0.75. After, `e2/banish141.png`: hip-height dog; the banish reads as flash -> charred smoke heap -> scattering ash (dissolve 0.17/0.52/0.92/1.0). OPEN: the body still reads red-brown wolf under the street lights, not dark smoke. |
| 1c | Clouds | FIX IN TEST (f1) | **Root cause (helper #4):** the shader's "gradient" term was `textureLod(grad_lod 4.5)` of a 4096 px painting, which removes only detail smaller than ~0.5 deg (~15 px on screen), so it still held every cloud MASS and drifted at `base_speed` 0.08 for all bands (= the measured ~4 px/s, identical per band). `layer_speed` only moved faint fine texture, so x4 changed nothing visible. Also the bands were split by image rows, but the camera sees only card UV.y ~0.05-0.55, i.e. one band. Fix: sky `grad_lod` 9 (true colour gradient), bands by card height (`band_lo` 0.20 / `band_hi` 0.34), speeds 0.16/0.30/0.50 (~8/15/25 px/s at 1080p), base 0.05. Earlier:  e1 st205 (8 frames 1 s apart, cshift): ~4 px/s at 1080p, all bands equal. `layer_speed` set to (1.8,4,8). e2 (2560-wide window): 6/19/47 px after 1/3/7 s, i.e. only ~1.25x faster in 1080p terms, and bands still equal. The shader math says 4x, so the cause is unresolved (check whether visible motion is the `grad` term at `base_speed` 0.08 rather than the `det` bands). e3/st has new seq frames to measure. |
| 2 | 60 fps on every preset | NOT MET | e1 table below (fullscreen 1920x1080). GPU-bound (CPU 1.3–2.6 ms); fire costs ≤ ~4 fps. e2 perf breakdown (2560x1369 window, so absolute fps NOT comparable; batch3's `--resolution` gets DPI-scaled, use batch4 `--fullscreen` for fps): render scale 0.5 saves 7–13 ms; all omni lights ~2–3 ms; multimesh (grass/foliage) 1–5 ms; particles ≤1.6 ms; fog/glow/backdrop within noise (±3 ms). Conclusion: cutting pixels is the lever. Proposal (not applied): Low/Medium fixed ~720p 3D height with FSR, High 0.77+FSR, SSAO off below Ultra. e3 re-measures all four presets fullscreen. |
| 3 | Ground / backdrop / warmth / brick | MOSTLY DONE | **Lane:** before `e1/st/slice_st_141.png` -> after `e2/st/slice_st_141.png` (sheet `e2/cmp_e1_e2_141_066.png`). It now reads grey cobble and packed earth; no red-brown planks. Built from `assets/env/ground/ground_lane_town.png` (make_lane.py: earth_ash greyed, ruts blurred, worn-cobble patches, ash drifts, tileable); base colour 837a6e. **Sunset band:** e2 still showed pink/orange at the u141 horizon; image-row weighting missed the visible low sky. Now card-relative (`UV.y`), warm pixels only, `horizon_cool` 0.85; recaptured in e3, NOT yet inspected. **Wall warmth:** a wash light per fire (2.3, 9 m); e2 is only slightly warmer, so raise further if e3 still reads weak. **Tower brick:** painted_core wall anti-tiling (second sample at 0.61x through world patches, soot runs, value drift); slightly less uniform in e2, needs a zoomed check. |
| 4 | Town props | PARTIAL | `slice_level._town_props()` + `TOWN_PROPS`: 17 placed of 17 (log `PROPS town placed=17`), on the far side of the lane, ray-snapped, facing the camera. Stall reads at u66, barrel at u141 (`e2/props6.png`, `e2/props/`). The piazza well already exists in the layout. town_mat seam check (`scratch/town/town_mat_tiles.png`, matseam.py): **wall_plaster REJECTED** (visible horizontal wrap seam, saturated orange); **wall_stone OK** (seam ratio ~1.0–1.2). Not applied yet; candidate for the brick tower. |
| 5 | Set dressing | PARTIAL | Tree bounds done (helper #2). HUD canopy, floating pole, window depth and foreground layer NOT STARTED. |
| 6 | Gate captain fight | NOT STARTED | Beam staging only. e1 `e1/turn_sheet.png` was taken at the wrong spot (turn_probe player at u=4.8; fixed). |
| 7 | Enemy density | PARTIAL | ENCOUNTERS already hold 43 enemies in 7 locks. Added the VIGIL act1 `spawns` pattern: `ROAMERS` (7: spearman 9.5; crossbow/spearman/torchbearer/shieldbearer 49–60.5; hound 187.5, larva 193). They are staged at load, wake within 22 m, don't lock the camera and don't block an encounter clear (`_wake_roamers`, `_encounter_clear`). A roamer spearman is visible at u66 in e2. Not yet play-tested in a full autotest run; no new kinds (VIGIL's bandit/zealot/brute have no Godot models). |

Fixes this session:
- `Lambda capture at index 0 was freed` (once per run, many in tests) came from the beam light timer in `slice_level._make_beam`; now uses a `WeakRef`.
- `_wake_roamers` freed-instance spam (2.3k lines in e2) is fixed.
- `tests/test_run_symmetry.gd` failed because enemies are now solid to Elias: running right at u=30 hit the gate spearman. The test now empties the lane before measuring locomotion.
- Pre-existing, not mine: `Cannot set a buffer on a Multimesh ... different size` at style_world.gd:82 in tests.

Tests (helper #4, run proc_fd5c0e2bd3b6 after e3, log `scratch/town/tests_e3.log`): **RESULT 106 tests, 2 failed, 1650 asserts, 705.9 s** (church_prologue::test_church_builds_with_lenten_furniture = church helper's lane; foot_contact = known). run_symmetry now passes.

Earlier: helper #2's run finished with **106 tests, 3 failed**: foot_contact (known), run_symmetry (fixed above), church_prologue (church helper's lane). Re-run queued after e3 (`scratch/town/tests.log`, previous run kept as `tests_prev.log`).

**e3 fps** (after this session's changes, same conditions, fire / no-fire avg fps; logs `scratch/town/e3_q*.log`). Every run RC=0 and the Lambda-capture error is gone.

| Preset | u141 | u66 |
|---|---|---|
| Low (0.77 FSR) | 60.1 / 61.5 | 51.2 / 58.3 |
| Medium (0.77 FSR) | 53.4 / 53.1 | 44.1 / 51.1 |
| High (1.0) | 38.0 / 38.3 | 24.9 / 34.4 |
| Ultra (1.0, MSAA2, SSIL) | 29.0 / 28.5 | 25.9 / 28.3 |

At u66 (several fires in view), fire now costs 7–10 fps because each fire has its own wall wash light. Next steps, in order:
1. Cap the fire wash lights at 2 nearest (keep 4 flames).
2. Change the scales: Low 0.62, Medium 0.67, High 0.77+FSR, Ultra 0.85+FSR. The perf breakdown shows pixels are the lever.
3. Re-measure with `batch4.sh` (fullscreen) at u66/u141 per preset.

On this Iris Xe, Ultra is unlikely to reach 60 without major cuts. Decide whether Ultra is labelled "for stronger GPUs".

**e1 fps.** Fullscreen 1920x1080, vsync off, volumetric fog off, 3 s samples. Each cell is fire / no-fire avg fps.

| Preset | u141 | u205 | u66 |
|---|---|---|---|
| Low | 59.9 / 58.9 | 64.9 / 63.6 | 51.2 / 53.7 |
| Medium | 56.1 / 53.1 | 51.1 / 49.1 | 47.8 / 52.2 |
| High | 33.9 / 35.1 | 40.6 / 41.5 | 25.5 / 29.2 |
| Ultra | 32.0 / 30.8 | 32.7 / 33.0 | 28.4 / 30.9 |

Tests: helper #2's runner (tests.sh) took the lock at 22:30 and was still running at 22:37 (scratch/town/tests.log). Its many Lambda-capture lines come from the same beam lambda.
