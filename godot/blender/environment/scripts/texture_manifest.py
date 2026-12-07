"""MERCY texture pack manifest (v1). Single source of truth for every surface.

Each entry: (surface_name, source, asset_id, res, extra)
  source: "ph"  = Poly Haven (CC0 1.0), id = Poly Haven slug
          "acg" = ambientCG (CC0 1.0), id = asset id
          "derived" = made by build_texture_packs.py from another surface (extra["from"])
          "gen" = generated procedurally by gen_procedural_textures.py (CC0, ours)
  res: output size of albedo+normal (px). ORM is written at res/2 (low-frequency data).
  extra: grade overrides, tiling metres (world size of one tile), notes.

"tile_m" = how many metres one texture repeat covers in the world; materials use it
for triplanar / UV scale so every pack shares one texel density (~1024 px per 2 m
for hero surfaces = 512 px/m; secondary 256 px/m).
"""

PACK_VERSION = "1.0.0"

PACKS = {
    "stone_masonry": [
        ("ashlar_travertine", "ph", "large_sandstone_blocks_01", 2048, {"tile_m": 2.0, "note": "golden travertine-like coursed ashlar; Monteriggioni pieve facade, gate jambs"}),
        ("ashlar_coursed", "ph", "medieval_blocks_02", 2048, {"tile_m": 2.0, "note": "roughly squared coursed blocks; towers, better houses"}),
        ("rubble_wall", "ph", "stone_wall", 2048, {"tile_m": 2.5, "note": "irregular rubble masonry; ordinary houses, yards"}),
        ("rubble_mossy", "ph", "mossy_stone_wall", 2048, {"tile_m": 2.5, "note": "north faces, terraces, field walls"}),
        ("city_wall", "ph", "defense_wall", 2048, {"tile_m": 3.0, "note": "Monteriggioni cinta (irregular horizontal courses of local stone)"}),
        ("travertine_dressed", "acg", "Travertine009", 1024, {"tile_m": 1.0, "note": "dressed travertine: portal arch, sills, carved details"}),
        ("pietra_serena", "derived", None, 2048, {"from": "ashlar_coursed", "tint": (0.62, 0.66, 0.68), "sat": 0.25, "tile_m": 2.0, "note": "grey-blue Florentine sandstone; derived regrade (no CC0 scan of pietra serena found)"}),
    ],
    "brick_terracotta": [
        ("brick_medieval", "ph", "medieval_red_brick", 2048, {"tile_m": 2.0, "note": "Sienese brick: arches, oculus ring, cornices"}),
        ("brick_church", "ph", "church_bricks_02", 2048, {"tile_m": 2.0}),
        ("roof_coppi", "ph", "clay_roof_tiles_02", 2048, {"tile_m": 2.0, "note": "coppi (canal tiles) - the 1300 Tuscan roof"}),
        ("roof_coppi_old", "ph", "clay_roof_tiles", 2048, {"tile_m": 2.0}),
        ("cotto_floor", "ph", "terracotta_floor_tiles", 1024, {"tile_m": 1.5, "note": "cotto floor tiles (church, better houses)"}),
        ("cotto_herringbone", "ph", "herringbone_brick", 1024, {"tile_m": 1.5, "note": "brick paving set on edge (Siena-style ammattonato)"}),
    ],
    "plaster_fresco": [
        ("intonaco", "ph", "plastered_wall_04", 2048, {"tile_m": 2.0, "note": "fine lime intonaco (church interior, fresco ground)"}),
        ("lime_rough", "ph", "white_rough_plaster", 2048, {"tile_m": 2.0, "note": "rough lime render"}),
        ("plaster_over_stone", "ph", "plaster_stone_wall_01", 2048, {"tile_m": 2.5, "note": "patchy render with stone showing"}),
        ("plaster_damaged", "ph", "damaged_plaster", 2048, {"tile_m": 2.0}),
        ("plaster_cracked", "ph", "worn_cracked_plaster", 2048, {"tile_m": 2.0}),
        ("intonaco_band_ochre", "derived", None, 2048, {"from": "intonaco", "band": "ochre", "tile_m": 2.0, "note": "painted dado band: red-ochre border + ochre field (13th c. Tuscan)"}),
        ("intonaco_scorched", "derived", None, 2048, {"from": "intonaco", "scorch": 1.0, "tile_m": 2.0, "note": "attack night: soot plume + heat discolouration"}),
    ],
    "wood": [
        ("oak_beam", "ph", "medieval_wood", 2048, {"tile_m": 2.0, "note": "oak / chestnut beams, posts"}),
        ("planks_roof", "ph", "roof_planks", 2048, {"tile_m": 2.0, "note": "roof boarding (scempiato under coppi)"}),
        ("planks_old", "ph", "old_planks_02", 2048, {"tile_m": 2.0, "note": "floors, doors"}),
        ("planks_weathered", "ph", "weathered_planks", 2048, {"tile_m": 2.0, "note": "exterior shutters, sheds"}),
        ("shutter", "ph", "wood_shutter", 1024, {"tile_m": 1.0}),
        ("chestnut", "derived", None, 2048, {"from": "oak_beam", "tint": (0.78, 0.55, 0.36), "sat": 1.1, "tile_m": 2.0, "note": "warmer chestnut regrade (Tuscan building timber)"}),
        ("wood_charred", "derived", None, 2048, {"from": "planks_old", "char": 1.0, "tile_m": 2.0, "note": "burnt / charred with ember mask in alpha of emission map"}),
    ],
    "ground": [
        ("cobble_square", "ph", "cobblestone_square", 2048, {"tile_m": 3.0, "note": "piazza paving (stone setts, period-plausible)"}),
        ("cobble_road", "ph", "cobblestone_floor_08", 2048, {"tile_m": 3.0, "note": "via inside the walls"}),
        ("earth_road", "ph", "stony_dirt_path", 2048, {"tile_m": 4.0, "note": "packed earth/strada outside the gates (Via Francigena)"}),
        ("mud", "ph", "muddy_tracks", 2048, {"tile_m": 4.0, "tint": (0.40, 0.33, 0.25), "tint_mix": 0.6}),
        ("ash_burned", "ph", "burned_ground_01", 2048, {"tile_m": 4.0, "note": "attack night: ash + charred ground"}),
        ("dry_ground", "ph", "dry_ground_01", 2048, {"tile_m": 4.0, "note": "Tuscan clay-limestone fields"}),
        ("leaf_litter", "ph", "forest_leaves_02", 2048, {"tile_m": 4.0, "note": "holm-oak / chestnut wood floor"}),
        ("meadow", "ph", "sparse_grass", 2048, {"tile_m": 4.0, "note": "grassy ground under grass cards"}),
    ],
    "grass_foliage": [
        # cards with alpha generated per species (botanically drawn, see gen_procedural_textures.py)
        ("grass_cards", "gen", "grass", 1024, {"note": "Mediterranean grasses + seed heads, 4x1 cards"}),
        ("clover_cards", "gen", "clover", 512, {}),
        ("ivy_cards", "gen", "ivy", 1024, {"note": "Hedera helix"}),
        ("olive_leaves", "gen", "olive", 1024, {"note": "Olea europaea: lanceolate, grey-green top, silver underside"}),
        ("cypress_sprays", "gen", "cypress", 1024, {"note": "Cupressus sempervirens: scale-leaf sprays"}),
        ("holm_oak_leaves", "gen", "holm_oak", 1024, {"note": "Quercus ilex: dark glossy, toothed young leaves"}),
        ("chestnut_leaves", "gen", "chestnut", 1024, {"note": "Castanea sativa: long serrated"}),
        ("vine_leaves", "gen", "vine", 1024, {"note": "Vitis vinifera: palmate 5-lobed (Holy Week: just budding - use sparse)"}),
        ("broom_sprigs", "gen", "broom", 1024, {"note": "Spartium junceum: rush-like green stems (flowers May-Jun, so none at Easter)"}),
    ],
    "bark": [
        ("bark_olive", "ph", "bark_willow_02", 1024, {"tile_m": 1.5, "tint": (0.62, 0.62, 0.58), "sat": 0.55, "note": "proxy: grey furrowed willow bark regraded to old-olive grey"}),
        ("bark_cypress", "ph", "japanese_cedar_bark", 1024, {"tile_m": 1.5, "note": "stringy red-brown fibrous bark (Cupressaceae)"}),
        ("bark_oak", "ph", "jolcham_oak_bark_01", 1024, {"tile_m": 1.5, "note": "oak / holm oak"}),
        ("bark_chestnut", "ph", "bark_brown_02", 1024, {"tile_m": 1.5, "note": "deep spiral fissures"}),
    ],
    "fire_smoke": [
        ("fire_flipbook", "gen", "fire", 2048, {"note": "8x8 flipbook, 64 frames, additive; alpha=intensity"}),
        ("smoke_flipbook", "gen", "smoke", 2048, {"note": "8x8 flipbook, premultiplied grey smoke"}),
        ("embers_sheet", "gen", "embers", 512, {"note": "4x4 sparks/embers"}),
        ("char_ember", "gen", "char_ember", 1024, {"note": "tiling emissive glow mask for charred wood/ash (pulse in shader)"}),
    ],
    "fabric": [
        ("wool_coarse", "ph", "caban", 1024, {"tile_m": 0.5, "tint": (0.56, 0.50, 0.42), "tint_mix": 0.95, "sat": 0.6, "note": "undyed wool (pilgrim cloak, tunics); source is orange, fully regraded to natural fleece"}),
        ("linen_coarse", "ph", "hessian_230", 1024, {"tile_m": 0.5, "note": "coarse linen / sackcloth"}),
        ("silk_damask", "ph", "floral_jacquard", 1024, {"tile_m": 0.5, "note": "Lucca silk damask (altar cloths, noble garments)"}),
        ("leather", "ph", "brown_leather", 1024, {"tile_m": 0.5, "tint": (0.42, 0.28, 0.17), "tint_mix": 0.8, "sat": 0.8}),
        ("vair_fur", "gen", "vair", 1024, {"tile_m": 0.4, "note": "vair: alternating blue-grey back / white belly squirrel pelts"}),
    ],
    "metal": [
        ("iron_rusty", "ph", "rusty_metal_02", 1024, {"tile_m": 1.0, "target": 0.30, "sat": 0.8, "note": "wrought iron fittings, hinges, nails"}),
        ("iron_forged", "ph", "rust_coarse_01", 1024, {"tile_m": 1.0, "tint": (0.30, 0.29, 0.28), "tint_mix": 0.85, "sat": 0.3, "target": 0.20, "note": "blackened forged iron (regraded; NOT a tread-plate texture - anachronistic)"}),
        ("bronze", "acg", "Metal008", 1024, {"tile_m": 1.0, "tint": (0.55, 0.40, 0.24), "tint_mix": 0.9, "sat": 0.75, "target": 0.32, "note": "bell bronze, candlesticks"}),
        ("gilt", "acg", "Metal048C", 1024, {"tile_m": 1.0, "tint": (0.85, 0.62, 0.28), "tint_mix": 0.85, "sat": 1.1, "target": 0.52, "note": "impure gold (gilt metalwork)"}),
    ],
    "sacred": [
        ("gold_leaf", "acg", "Metal048B", 1024, {"tile_m": 0.5, "tint": (1.0, 0.74, 0.30), "tint_mix": 0.85, "sat": 1.15, "target": 0.58, "note": "burnished gold leaf on panels/haloes"}),
        ("gesso_panel", "derived", None, 1024, {"from": "intonaco", "gesso": 1.0, "tile_m": 1.0, "note": "gesso ground with craquelure (panel paintings)"}),
        ("marble_altar", "acg", "Marble012", 1024, {"tile_m": 1.0, "note": "white marble mensa"}),
    ],
}
