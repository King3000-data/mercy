# Env assets — integration note (env-assets helper, 11 Dec 2026)

**Props: QA hold LIFTED (11 Dec, 21:45).** The white 1k props were a broken JPEG import, not a material bug. The GLBs are re-encoded and all props render textured (`caps/props3_core_sheet.png`). `EnvProps.dress_church(root)` is safe to call.
**Fire, church: VERIFIED** in the real church level from the gameplay camera, 60–62 fps on Iris Xe (§1).
**Fire, town: still on HOLD for perf.** Fires are attached to the roofs and the smoke is grey, but the raid-night town runs 52–55 fps on Iris Xe. A baseline without fires is pending to split fire cost from level cost (`docs/ENV-V06-STATUS.md` item 3).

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

## 4b. Church set, round 2 — for the church helper (church_level.gd)
These are all `EnvProps.spawn(name, root, pos, yaw_deg)`, GLBs in `assets/env/church/`. Each is at real size, with the origin at the base centre and the front at +Z when yaw is 0. All are captured beside the 1.76 m figure in `caps/props3_churchset_sheet.png`.

| prop | size w×h×d m | where |
|---|---|---|
| `church_portal` | 2.62 × 3.80 × 0.58 | **The west front.** Round-arched Romanesque portal: carved tympanum, iron-strapped plank double doors, colonnettes. Place it in the west wall at `DOOR_U` with its front facing **outward (west/street)**, centred on the wall thickness. It replaces the `_west_door` box door. This answers Jared's "where is the front of the church": the portal is the front (west); the apse and altar are the back (east). Put its twin (or a plain door) only on the street side. The interior side of the GLB is **not yet captured**. If the camera sees the doors from inside the nave, check them first, and if they're bare, back them with the existing plank door. |
| `church_aumbry` | 0.69 × 1.25 × 0.18 | Wall-set sacrament cupboard. Back flush to the north sanctuary wall at `AUMBRY_U`, with the base at about 0.55 m above the floor (`pos.y = floor + 0.55`). It must not stand on the floor. |
| `church_votive_stand` | 1.10 × 1.10 × 0.49 | Iron votive rack, 6 candles, scrolled tripod feet. Place it before the Madonna, about 1 m in front of her. Add `FireFX.make("candle")` on each candle top, which sits at y ≈ 1.06 m. Use 2 or 3 lit candles, not 6, to keep the light count down. |
| `church_candlestick` | 0.30 × 0.62 × 0.31 | Gilt altar candlestick (pair). Put them on the mensa at y = 1.30, ±0.65 m from centre. Flame at the candle top. |
| `church_pricket` | processing — see the status doc | Floor iron pricket (twisted shaft, three scrolled tripod feet, one beeswax candle on a spike), about 1.35 m. Place a pair flanking the altar step at `STEP_U`. This replaces the box prickets at church_level 739–746. |

**Sienese dossal (replaces the generated `dossal.png` painting):** `Dossal.make(root, Vector3(ALTAR_U, 1.30, back_edge_z), yaw_deg, 1.8)` (`scripts/world/dossal.gd`). This is the authentic *Dossale di Santa Giuliana* by Vigoroso da Siena, 1291: a 1.84 × 1.17 m poplar panel with five gables, extruded 4.5 cm, on a red base moulding. The origin is at the bottom centre of the **front** face and the panel extends towards local −Z. Stand it on the mensa's back edge with the front facing the nave. Use the altar's yaw so it stays parallel to the mensa. Then delete the `_painting(... dossal ...)` call at church_level 707–710. Credit is already in `godot/CREDITS.md`.

## 4c. Town props, round 1 — for the town helper (slice_level.gd)
These are in `assets/env/town/`, via the same `EnvProps.spawn`: `town_well` 1.63 × 1.52 × 2.6 m (stone well with windlass, piazza centre), `town_cart` 1.98 × 1.24 × 1.3, `town_crates` 0.75 × 0.6 × 1.1, `town_barrel` 0.76 × 0.9. `town_stall` is in processing. Scatter barrels and crates with `EnvProps.dress_town(root, pts)`. Snap y to the ground with a raycast, because on slopes they would float.

## 5. Review captures
`mercy-workfiles/envassets/caps/`: `fire_main.png` (gameplay + zooms: candle/lamp, torch, brazier, smoulder, burning roof), `fire_seq.png` (8-frame torch and roof-smoke sequences at zoom), `props.png` (each prop beside a 1.76 m capsule), `tiles.png` (2×2 tiling check).
Stages: `scenes/env_test/fire_preview.tscn`, `scenes/env_test/prop_preview.tscn`.
