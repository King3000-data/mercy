# Env assets — integration note (env-assets helper, 11 Dec 2026)

**QA HOLD on prop installation:** initial review rendered the 1k props white while the 2k altar/statue were textured. Source GLBs contain valid colored textures; import/material diagnosis is in progress. Do NOT call dress_church yet. Ground and shared fire are implemented, but the last changes still need a clean gameplay capture and performance gate. This is partial work, not a finished environment.

For the **town helper** (slice_level.gd) and **church helper** (church_level.gd). I did not edit
either level file. Everything below is a drop-in; already-live changes are marked **LIVE**.

## 1. Fire / smoke VFX set — `scripts/world/fire_fx.gd` (class `FireFX`)
`FireFX.make(kind, light := true, shadows := false) -> Node3D` (root at the base of the fire).

| kind | use | what it builds |
|---|---|---|
| `candle` | altar / votive candles | 1 painted flame (core/body/tip bands), warm FireLight 0.9 |
| `lamp` | sanctuary lamp, cesendelli | 1 small flame, light 1.1 |
| `torch` | wall torches, rider torches, bolts | 3 flame layers, 10 embers, 7-puff torch wisp, light 1.8 |
| `brazier` | braziers, fire pools | 4 layers + glow bed, 16 embers, 10-puff smoke, heat shimmer, light 2.2 |
| `house` | **burning roofs** | 7 flame clumps (≈23 tongues) spread ±3.4 m along the ridge at different depths and heights, a 9 × 3 m additive glow bed (burning rafters), 28 embers, 18-puff roof smoke column (7 s life, grows from 1.8 to 7 m), shimmer, light 5.0 / 16 m |
| `smoulder` | ash heaps, burnt eaves | no tongues, a red glow bed, 5 embers, a slow grey "ash" smoke, dim red light |

What changed compared with Jared's screenshot ("single flat 2D flame on a roof, smoke is a blue ribbon"):
* `house` used to be one billboard. It is now a clump field plus a glow bed, so it reads as a roof on fire from the gameplay camera.
* The smoke is now `shaders/env/smoke_puff.gdshader` on every variant: domain-warped animated noise that curls as it rises, rotated per particle, lit orange near the fire and fading to dark grey-blue, soft-particle blended (no hard edges on walls or roofs), drifts with the shared global `mercy_wind`, thins inside 0.6–2.4 m (house 3–9 m) of the camera, and starts mid-plume (`preprocess`).
* **The blue ribbon was a bug.** The size curve was being clamped to 1, so the puffs never grew; it is fixed. The colours are also darker now.
* The heat shimmer now uses the transparent pass. Its dark rectangle came from sampling the screen in the opaque pass, so **you can remove the `Shimmer` `queue_free()` in `slice_level._raid_fires`**. It is harmless to keep.
* Particle caps: house 28 embers + 18 smoke puffs, torch 10 + 7. Materials and noise are shared through static caches.

### Town hookup
* `_raid_fires()` already calls `FireFX.make("house"/"smoulder")`, so it is **LIVE**, with no code change needed. Advice:
  * Place `house` fires at **ridge height** (the ray hit on the roof is fine) and rotate the root so local +X runs along the ridge: `f.rotation.y = atan2(-rail.side(u).z, rail.side(u).x) + PI/2` or similar. The clumps spread on local X/Z.
  * One light per two fires, as you have it.
* Torches and braziers in the lanes: `FireFX.make("torch")` at the torch head, `FireFX.make("brazier")` at the bowl rim.

### Church hookup
* `ChurchFlame` (`scripts/fx/church_flame.gd`) is yours. Its header says it uses the shared env-kit VFX when present. To switch it fully, build the card with `FireFX.flame_material("candle", 0)` (or `"lamp"`) on a `QuadMesh` with `center_offset = Vector3(0, 0.5, 0)`, scaled to (0.035, 0.085). Keep your own light, gutter and extinguish.

## 2. Ground materials — **LIVE** through `scripts/world/style_world.gd`
`assets/env/ground/`: `ground_cobble.png` (travertine + river cobbles, a little soot), `ground_earth_ash.png` (packed earth with ash and char), `ground_grass_dry.png` (late-summer dry grass, **no flowers**), `ground_flagstone.png` (piazza / church floor). All are 1024², seamless, and graded to the drawn-world exposure.
* `style_world._drawn()` now maps family 8 (piazza/cobble) → `ground_cobble` (2.4 m tile), 7 (street/earth_road) → `ground_earth_ash` (3 m), 4 (ground/grass/field) → `ground_grass_dry` (3.5 m). It falls back to the old `drawn_ground_*` if the files are missing.
* `ground_flagstone.png` is not mapped automatically. For the piazza, or a church nave floor outside the cosmati panel, use `m.set_shader_parameter("drawn_paint", load(".../ground_flagstone.png"))`.

## 3. No spring flowers on the burning night — **LIVE** in `scripts/world/style_dressing.gd`
* `var burning_night := true` (the demo town is the raid night). Flowers are skipped and the grass clumps use a dry straw-olive palette. For a daytime visit, set `dressing.burning_night = false` before `dressing.build(...)`.
* **Still yours (town helper):** `scripts/world/ambient_life.gd` drifts *almond petals* (`albedo_color` 1.0, 0.86, 0.80). On the raid night, switch that emitter to grey **ash flakes** (Color(0.55, 0.52, 0.52)) plus a few orange cinders. I didn't touch it, in case it is being edited.

## 4. Church furnishings (finished Meshy models) — `scripts/world/env_props.gd` (class `EnvProps`)
GLBs in `assets/env/church/`, at real size, origin at the base centre, front facing +Z at yaw 0, painted prop shader `shaders/env/env_prop.gdshader` (colour-script shadow tint, mood rim).

| prop | size (w×d×h m) | tris |
|---|---|---|
| church_altar | 1.88 × 0.91 × 1.12 (violet Lenten frontal, linen; nothing on the mensa) | 6000 |
| church_stoup | 0.59 × 0.54 × 1.15 | 3500 |
| church_madonna (polychrome wooden statue) | 0.53 × 0.43 × 1.45 | 9000 |
| church_bench (wall bench, not a pew) | 1.43 × 0.37 × 0.48 | 2500 |
| church_chair (celebrant's seat) | 0.70 × 0.69 × 1.00 | 3000 |
| church_lamp (hanging oil lamp glass/bronze) | 0.30 × 0.30 × 0.55 | 2500 |

One call at the end of `_dress_church()`: `EnvProps.dress_church(root)`. It places them at the real plan (`EnvProps.CHURCH`: altar at (31, 0.18, -1.6) with yaw -62 so the frontal faces the nave and partly the camera; stoup at STOUP_U; benches at 4.3 and TOMAS_AT against the north wall; chair north of the altar; Madonna in the apse). It hides the primitive nodes named in the table (`Altar`, ...).
* The candles, altar cross and corpus are children of your `Altar` node. If you hide `Altar`, re-parent the cross/candles first, or drop "Altar" from the replaces list and hide only the box meshes (`Antependium` etc.).
* Mensa top = 0.18 + 1.12 = **1.30 m** (your box mensa was ~1.27). Move the candle and cross y by +0.03.
* Your benches and stoup are unnamed `_box`/`_cyl` children of `root`. Either name them (`WallBench`, `Stoup`), or simply don't build them when `EnvProps` returns nodes.
* For the cesendelli, `EnvProps.spawn("church_lamp", root, at)`, then `FireFX.make("lamp")` at the wick (+0.12 m).

## 5. Review captures
`mercy-workfiles/envassets/caps/`: `fire_main.png` (gameplay + zooms: candle/lamp, torch, brazier, smoulder, burning roof), `fire_seq.png` (8-frame torch and roof-smoke sequences at zoom), `props.png` (each prop beside a 1.76 m capsule), `tiles.png` (2×2 tiling check).
Stages: `scenes/env_test/fire_preview.tscn`, `scenes/env_test/prop_preview.tscn`.
