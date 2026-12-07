# Environment pipeline (Agent ENVIRONMENT): hand-off

Everything is reproducible from scripts. Run them from the repo root with `py` (Python 3.12 + numpy, Pillow, requests) or headless Blender 5.3:

```
B="C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
py   godot/blender/environment/scripts/fetch_village_data.py osm dem   # OSM + 2 m DEM -> blender/environment/data
py   godot/blender/environment/scripts/fetch_horizon.py               # 24 km horizon DEM + real landmarks + line of sight
py   godot/blender/environment/scripts/build_texture_packs.py [pack] [--force]
py   godot/blender/environment/scripts/gen_procedural_textures.py     # foliage cards, fire/smoke/embers, vair, decals
py   godot/blender/environment/scripts/make_godot_materials.py        # .tres materials + .import sidecars
py   godot/blender/environment/scripts/texture_contact_sheet.py       # docs/shots/env_texture_packs.png
py   godot/blender/environment/scripts/build_village_layout.py        # assets/environment/monteriggioni_1300_layout.json + terrain .r32
py   godot/blender/environment/scripts/write_env_credits.py           # env block in godot/CREDITS.md
"$B" -b --factory-startup --python godot/blender/environment/scripts/build_village_kit.py -- [piece ...] [--no-render]
"$B" -b --factory-startup --python godot/blender/environment/scripts/build_vegetation.py -- [species ...] [--no-render]
"$B" -b --factory-startup --python godot/blender/environment/scripts/build_backdrop.py -- [--no-render]
```

Renders use Cycles CPU with denoising. `MERCY_SAMPLES` sets the sample count (default 24; 8 is fine for checks). On this machine, headless EEVEE spends minutes compiling shaders, so it is not used.

## Texture packs: `assets/textures/<pack>/<surface>/`

| Pack | Surfaces |
|---|---|
| stone_masonry | ashlar_travertine, ashlar_coursed, rubble_wall, rubble_mossy, city_wall, travertine_dressed, pietra_serena* |
| brick_terracotta | brick_medieval, brick_church, roof_coppi, roof_coppi_old, cotto_floor, cotto_herringbone |
| plaster_fresco | intonaco, lime_rough, plaster_over_stone, plaster_damaged, plaster_cracked, intonaco_band_ochre*, intonaco_scorched* |
| wood | oak_beam, planks_roof, planks_old, planks_weathered, shutter, chestnut*, wood_charred* (+ ember emission) |
| ground | cobble_square, cobble_road, earth_road, mud, ash_burned, dry_ground, leaf_litter, meadow |
| grass_foliage (generated) | grass, clover, ivy, olive, cypress, holm oak, chestnut, vine, broom cards |
| bark | bark_olive, bark_cypress, bark_oak, bark_chestnut |
| fire_smoke (generated) | fire / smoke 8×8 flipbooks, embers 4×4, char_ember mask |
| fabric | wool_coarse, linen_coarse, silk_damask, leather, vair_fur (generated) |
| metal | iron_rusty, iron_forged, bronze, gilt |
| sacred | gold_leaf, gesso_panel*, marble_altar |
| decals (generated) | soot, grime, moss, cracks, scorch |

`*` marks a surface derived by script from another surface.

**Files per surface:**
- `_albedo.jpg` (sRGB)
- `_normal.jpg` (**OpenGL +Y**, Godot native)
- `_orm.jpg` (AO, rough, metal; half resolution)
- `source.json` (source URL, author, licence, grade, `tile_m`)
- `<surface>.tres` (ORMMaterial3D)
- `<surface>_triplanar.tres` for stone, brick, plaster, ground and wood

**Consistency:**
- Every albedo is re-graded by family to a shared value target, with saturation scaled and clamped to 0.03–0.80 (no pure black or white).
- A split tone of cool shadows (mercy_shadow_tint) and warm lights (mercy_fire_tint) is applied.
- Texel density is fixed: kit meshes are UV'd 1 UV = 1 m, and each material scales UVs by `1/tile_m`.

**Mobile:** sources are 2k (hero) or 1k. For phone and Switch presets, set `process/size_limit` = 1024 (or 512 for the low tier) per export feature. All materials work on Mobile and Compatibility: alpha-scissor foliage, no refraction.

## Kit: `assets/environment/kit/monteriggioni_*.glb`
- Origin is at ground level, centred on the footprint. The street front faces Godot **+Z**.
- Materials are named after pack surfaces. `scenes/env_test/env_kit.gd` (`get_mat`) remaps them to the `.tres` files.
- `<surface>_burnt` is the base material darkened.
- Pieces:
  - Houses: house_bottega, house_long, house_tower, house_small, house_mason (+ burnt variants)
  - Defences: wall_segment (+ burnt), tower, gate
  - Church: church_santa_maria_assunta (+ burnt)
  - Village: well, mason_yard, garden, terrace_wall, farmhouse (+ burnt)
- Triangle counts are in `kit_stats.json`.
- The church contains `SACRED_*` Node3D markers. See `godot/docs/village-research.md` and doc 13.

## Vegetation: `assets/environment/vegetation/`
- Each species has `<sp>_lod0.glb`, `<sp>_lod1.glb`, `<sp>_impostor.glb` + `.png`, and is built at real scale.
- Godot uses MultiMesh with visibility ranges: LOD0 < 60 m < LOD1 < 200 m < impostor. Vines and broom switch at 40 / 120 m.
- Per-species triangle counts are in `vegetation_stats.json`.

## Scenes
- `scenes/env_test/texture_packs.tscn`: every material on a sphere and a 2 m wall tile.
  - Args: `-- shot=<png> light=studio|night pack=<name>`
- `scenes/env_test/monteriggioni_1300.tscn`: the village, built at runtime from the layout JSON.
  - Contents: terrain, fields, kit, MultiMesh vegetation, horizon ring and the real landmarks that are visible from the walls.
  - Also holds the static `HistoryCollectibles/` Marker3D nodes (group `history_collectible`).
  - Args: `-- cam=aerial|piazza|church|gate|road|west light=day|night burnt=1 shot=<png>`
  - Use `mode=kit` (and `only=<prefix>`) for the per-piece grid.
- Screenshots: `godot/docs/shots/env_*.png`. Blender renders: `godot/blender/renders/env/`.

## For GODOT
- The runtime builder is a test harness. For the game, bake it into a saved scene (or stream it) once the layout is final.
- Collision is not generated yet. Use the terrain `.r32` with a HeightMapShape3D, plus box or convex shapes per kit piece.
