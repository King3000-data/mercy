# FIX v0.4 report: painted look (AI art approved by Jared)

Deliverable: `godot/builds/MERCY-windows-v0.4.zip`, 711,999,537 B,
SHA256 `02a04a5938153cc14f2380213c079d61ac856cf3928b6cd2701e8966fe5b599f`
(exe `8f8ac7f3…beaa61`, pck `58e40345…d230b9c1`). Nothing committed.

## What changed (in order of visible impact)
1. **Painted backdrop** (`scripts/world/painted_backdrop.gd`, `shaders/style/painted_backdrop.gdshader`):
   three generated panorama layers on cylindrical curtains (mirrored repeat, no seams) replace the
   procedural far vista, towns, farms, sky ribbons and haze when present:
   - `bd_sky` dusk clouds, drifting 6 m/s along the arc;
   - `bd_far` Val d'Elsa with San Gimignano's towers (keyed; hero placed at the staged 232° bearing);
   - `bd_mid` olives, cypress rows, a stone farm with dovecote, a pieve.
   The near procedural fields, birds and smoke remain.
2. **Textures**: 7 seamless painted textures replace the paint_world.py outputs in
   `assets/environment/drawn/` (rubble wall, ashlar town wall, plaster with exposed stone, coppi,
   earth road, cobbles, oak planks). Made tileable with a min-error seam cut (no ghosting), then
   graded down (sat 0.55–0.72) to sit under the dusk light. Old versions backed up to
   `scratch/fix/v04/drawn_v03_backup/`.
3. **Foliage**: painted olive, holm oak, cypress, almond in blossom, broom and flowers as
   camera-facing billboard sprites (`scripts/world/painted_sprites.gd`, `shaders/style/foliage_sprite.gdshader`),
   with per-instance mirroring and shade so repeats don't read as copies. Hero oaks and chestnuts
   stay procedural. Bramble skipped (ripe berries are wrong for March).
4. **Title screen**: painted key art of Monteriggioni at dusk, a left-hand wash, and the title and
   menu moved left over calm sky (`scripts/ui/main_menu.gd`). Version label reads "Demo v0.4".
5. **VFX** (`scripts/fx/fx.gd`): painted starburst hit flashes on emissive bursts, painted dust/ash
   puffs for low-saturation non-emissive bursts (blood unchanged), and a holy-light burst on the
   holy-water splash.
- Every crucifix is unchanged (carved corpus).
- `CREDITS.md` has a new "AI-generated art (v0.4)" section listing every image; the licence line is updated.

## Verification
| Check | Result |
|---|---|
| Compile | 105 scripts / 0 failed |
| Suite | 73 tests, 0 failed, 1275 asserts (`docs/fix-v04-suite.log`) |
| Export | exit 0, 0 errors (`docs/fix-v04-export.log`) |
| Native walkthrough (exported exe) | COMPLETE, boss beaten; 0 penetrations, 0 occlusion failures; avg 10.43 / p95 14.50 / p99 19.18 / max 400 ms (`docs/fix-v04-native.log`) |
| Zip smoke (fresh unzip) | COMPLETE, boss beaten; avg 10.40 / p95 14.16 / p99 20.61 ms (`docs/fix-v04-zipsmoke.log`) |

**Perf caveat:** the laptop ran on **battery** (64–81%) throughout, with no AC available, so the
3-run AC perf protocol was not run. The battery runs already meet the bar (p95 14.2–14.5 ms < 18).

## Shots
- `docs/shots/release-v04/` holds 14 release shots.
- `docs/shots/release-v04/before_after_v03_v04.png` compares v0.3 (left) with v0.4 (right) for the menu, Porta Franca, the shrine and the remnant lane.

## Left / next
- The painted dialogue frame and area banner were generated but not wired in; the existing drawn
  panels already match and have tests. They are parked in `scratch/fix/v04/ui_painted_unused/`.
  The town-skyline and near-wall layers (`bd_town`, `bd_near`) and the map (`ui_map`) were also
  generated but not used.
- Not started: props and house design sheets, or refining building proportions from them.
- The wall textures still read slightly busy and warm at close range; consider a further grade or larger UV scale.
- The 3 AC perf runs still need to be done when the laptop is on AC.
- The release shot for slice 12 (after the boss) captures the end card, as it did in v0.3; this is a shot-timing issue.
- First launch still compiles shaders (a stall of a few seconds).
