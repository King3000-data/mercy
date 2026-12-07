# FIX agent — v0.2c fixes report

Brief: `docs/agent-briefs/fix-v02c.md` (+ Jared steers of 7 Dec: generic per-skeleton IK for DRAW's 3D
Elias; package whatever is ready; perf on AC; then drawn/cel environment conversion). No commit/push.

## 1. Feet sinking — root cause and fix
**Measured cause** (probe + `--feetraw` baseline): the UAL→MPFB retarget scaled the pelvis by the
hip-height ratio but did not preserve ankle clearance, so baked clips put the planted sole up to ~11 cm
below the capsule floor (Idle worst); on the wall-walk the capsule rides a smooth stair ramp ~20 cm off
the visible treads. The demon also hovered its whole rig (+0.15 m + bob); Tomas (no capsule) sat at
rail height rather than on collision.

**Fix — skeleton-generic** (bones by name via `Retarget.find_bone`, sole points sampled from the visible
skinned meshes at runtime, no per-model constants; works for DRAW's 3D Elias on the same rig):
- `scripts/actors/retarget.gd`: per-frame pelvis correction maps the source's lowest-ankle clearance onto
  target rest ankle heights (planted source foot ⇒ planted target foot).
- `scripts/actors/foot_ik.gd` (new SkeletonModifier3D after AnimLayer): sole points (lowest 4 cm of
  foot-weighted verts, re-sampled when the visible mesh set changes); heel/toe rays (world layer 1 +
  feet-only layer 32) with edge fallback; planted/swing blend; pelvis drop (instant down, smoothed up);
  analytic two-bone thigh/calf solve in the animated knee plane; foot tilt to ground normal; post-solve
  stair-edge resolve; off when airborne/rolling/dead; skipped beyond 32 m from camera.
- `actor.gd`: drives `foot.grounded`; capsule also collides with layer 64 (movement-only stair ramps).
  Capsule bottom = actor origin = sole height.
- `style_fork.gd`: wall stair ramp → layer 64; each visible tread gets exact collision on layer 32.
- `character_model.gd`: FootIK on every CharacterModel; `snap_to_ground()` for NPCs (Tomas).
- `enemy.gd`: demon rig no longer lifted.

**Automated test** `tests/test_foot_contact.gd`: Elias, Tomas, Mira, Anselm, Remnant spearman, crossbowman,
Corrado (×1.08), demon × flat, 15°/25° slopes, 14° cross-slope, 10-step stairs, cobble trimesh, the real
wall-walk × idle/walk/run/land, production Actor controller, measured on the FINAL skinned pose against
collision rays. 224 cases / 672 asserts. Limits: penetration < 15 mm, planted float < 20 mm.
Before/after close-ups: `docs/shots/release-v02c/feet_before_after.png` (+ `feet/` pairs; "before" = old
bake without IK, i.e. the previous v0.2c path).

## 2. Lead critiques
- Right/top dark frame tree (#2): edge trunk lowered to 3 m and slimmed, 2 short limbs, one small canopy
  cluster; silhouette/foliage edge reservation narrowed from outer 30 % to outer 14 %.
- Wall stone tiling: per-course warp + lift-seeded offsets/lengths in `painted_core` coursing.
- Soldier helmet: lathed cappello di ferro (pointed-round crown, comb, riveted band, broad 18° brim).
- Remnant: long sleeveless surcoat over mail; painted ring-mail lattice (`mail_rings`, distance-AA).
- Raw keyboard hint over the sky (demon banish) → styled glyph plaque.
- Area banners from OSM: Porta Franca (u 35.8), Santa Maria Assunta (u 86.8). Porta Fiorentina is
  > 14 m off the slice route so it intentionally does not fire.

## 3. Glitch sweep
| Glitch | Fix |
|---|---|
| Feet sink into floor/steps (all characters) | §1 |
| Demon rig hovers 15–23 cm | rig grounded |
| Tomas at rail height, not ground | `snap_to_ground` |
| Feet inside wall-walk treads | ramp/tread collision split (64/32) |
| Exit "resources still in use" leak | Retarget frees its off-tree source after bake; test orphan fixed |
| Foot over stair nosing mis-solved | full-sole edge resolve + fallback rays |
| Raw keyboard text over sky | glyph plaque |

## 4. Release (real runs, 7 Dec 2026, 14:35–15:02)
- Power at perf run: `BatteryStatus=2 charge=70`, `PowerLineStatus=Online` (AC).
- Compile gate: `COMPILE_CHECK scripts=92 failed=0` (`docs/fix-v02c-compile.log`).
- Suite: `RESULT 70 tests, 0 failed, 1240 asserts` (`docs/fix-v02c-suite.log`); 0 leak lines.
  Foot test: 224 cases (8 characters × 7 terrains × 4 states) PASS; 0 failures.
- Export: Windows Desktop release, 0 ERROR lines (`docs/fix-v02c-export.log`).
- Native exported autotest, off-screen at 1600×900, Iris Xe Vulkan 1.4.323 Forward+ (`docs/fix-v02c-native.log`):
  `PERF frames=5568 avg_ms=18.11 p50=16.58 p95=21.76 p99=30.09 max=355.55` (≈60 fps median; one
  first-load hitch). Areas fired: Porta Franca u=35.8, Santa Maria Assunta u=86.8. No SCRIPT ERROR / leaks.
- Foot IK cost, native A/B on the same build (`nofootik` dev flag): no measurable difference. The
  earlier slow run (p50 21.5 ms) was a thermal/background state, not IK.
- Package: `godot/builds/MERCY-windows-v0.2c.zip` (MERCY-v0.2c/: MERCY.exe, MERCY.pck, README.txt,
  CREDITS.md), 627,323,301 bytes,
  SHA-256 `15f9c35298c1713ad9cb277f66c09febf82da123e7b50c4cfcbe67cddd3bd1b8`, zip test OK.
- Zip smoke: the extracted zip's own MERCY.exe ran the full autotest (`docs/fix-v02c-zipsmoke.log`): no errors,
  both areas fired, `PERF frames=4964 avg_ms=18.84 p50=17.13 p95=22.54 p99=31.99`. Honest read: the median is about
  58–60 fps, averages run about 53–55 fps, with dips into the high 30s around the Piazza and encounters. That is not yet a locked 60.
- Shots: `docs/shots/release-v02c/slice_*.png` (native exported build), `feet_before_after.png`, `feet/`.

## 5. Known / left
- DRAW's drawn Elias (handoff published) is not in this build; packaged what was ready, per Jared.
- The p99 is 30 ms around encounter spawns, and there is one ~355 ms first-load hitch.

## 6. Phase 2: drawn world (started after packaging, not in the v0.2c build)
- `assets/environment/drawn/tools/paint_world.py`: scripted, tileable hand-painted textures per
  bible §5 (wall pietra, town wall/towers, earth ground, piazza cobbles): cel value shapes,
  broken ink joints on the shadow side, edge wear, chips, sparse pits, lichen/stain shapes, streaks
  and grain. Three critique rounds on 2×2 tiled sheets (r1 brick-like courses + speckle → r2 big
  hand-cut courses + heavier joints → r3 one clean lit plane per stone, quieter ground).
- Shader hook drafted (painted texture + 3-band bible ramp + rim + painted base dirt, behind the global
  `mercy_drawn_world`) and parked in scratch `fix/drawn_r1/`. It was held out of the v0.2c build
  so the shipped look is unchanged. It is next to integrate and compare against the BC refs in game.

## History

## Checkpoint 0 (start)
- Power at dispatch: BatteryStatus=1 (battery), 10 %. Light work only until AC; no perf numbers on battery.
- DRAW handoff (`godot/docs/drawn-elias-handoff.md`): not present yet.

## Checkpoint 1 — foot contact
- AC became available (BatteryStatus=2); native perf still pending.
- Root cause measured: raw retargeted idle sole sat ~11 cm below the capsule. Pelvis-only retarget scaling failed to preserve ankle clearance. Retarget now preserves source ankle clearance using target rest heights.
- Added skeleton-generic `FootIK`, after `AnimLayer`: sampled mesh soles, ground rays, two-bone leg solve, pelvis reach correction and slope alignment. Final sole queries resolve stair edges after rotation (endpoint planes alone missed a raised tread by 20 cm).
- Split wall-stair capsule ramps (layer 64) from exact foot treads (layer 32). Capsule bottom remains actor origin; soles are solved against world collision.
- Elias test: 28 terrain/state combinations, 84 assertions PASS; worst measured penetration/float ~0.8 mm, below 15/20 mm limits. Other seven character cases running; NOT yet a full acceptance result.
- Fixed off-tree Retarget source lifetime; leak-free shutdown verification pending.
- Added `tests/test_foot_contact.gd`; full suite/native/export still pending.
- DRAW update: 3D drawn/cel Elias using the same skeleton, not a cutout. No edits to DRAW-owned files.
- Expanded environment conversion requested AFTER demo packaging; do not conflate it with v0.2c release readiness.
