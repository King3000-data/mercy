# MERCY drawn style bible (Belmont's Curse method)

## Character identity and reference charts

Use the [Character Reference Bible](../../docs/character-bible/README.md) for approved-portrait identity anchors, full-body charts, Elias's buckler/heater variants, and roster coverage. **All future character art, models, textures and animation must match these charts.** The bible's review statuses and written corrections are part of this rule: generated drafts and unresolved age, proportion, historical or theology issues are not approved canon. Consult its missing-sheet checklist before assuming a character is complete. These are reference-only documents, not installed game assets.

Every 3D object in MERCY should look like a coloured ink illustration that happens to move. Belmont's Curse
works this way: real 3D models with **hand-painted albedo**, which carries the folds, wear and ink lines, plus a
**hard 2–3 band ramp**, a **coloured rim** and an **inverted-hull ink contour**. Lighting is not used to build form.
The painted texture already "knows" where the shadows of a fold go; the light only switches whole areas between
lit, half-tone and shadow.

The reference implementation is drawn Elias (`--elias=drawn`). Evidence is in `docs/shots/drawn_elias_*.png`.

## 1. Shader set (`godot/shaders/drawn/`)
| File | Use |
|---|---|
| `drawn_cel.gdshaderinc` | Shared core: `drawn_albedo()`, `drawn_band()`, `drawn_rim()`. Include it in any new drawn shader. |
| `drawn_cel.gdshader` | Opaque surfaces: characters, masonry, ground, props. Has an optional `cutout` for leaf and hair cards. |
| `drawn_cel_2s.gdshader` | Two-sided cloth such as cloaks, banners, awnings and leaf cards. The back face shows `lining_color` with the painted marks carried through. |
| `drawn_outline.gdshader` | Inverted-hull ink. Set it as `next_pass` of the cel material. |

### Ramp (light bands)
| Uniform | Default | Skin | Hair cards | Masonry/ground (suggested) |
|---|---|---|---|---|
| `band_lit` (N·L threshold) | 0.42 | 0.20 | 0.42 | 0.35 |
| `band_mid` | −0.02 | −0.25 | −0.02 | −0.10 |
| `band_soft` (edge softness) | 0.025 | 0.025 | 0.025 | 0.02 (keep hard) |
| `mid_value` | 0.66 | 0.86 | 0.86 | 0.70 |
| `shadow_value` | 0.36 | 0.55 | 0.72 | 0.42 |
| `shadow_hue` (mix toward `mercy_shadow_tint`) | 0.55 | 0.35 | 0.0 | 0.6 |

- There are three values only: lit, mid and shadow. Do not add a fourth band and do not use specular. Roughness is 1.
- Shadow colour comes from the area's colour script through the `mercy_shadow_tint` global, so it is cool violet at night and warm umber indoors. Never use grey.
- Cast shadows still come from the engine, and `ATTENUATION` drops a lit area straight to the shadow band.

### Rim
- Colour comes from the global `mercy_rim_color`, so it changes per area; scale it with `mercy_rim_strength`.
  Per-material `rim_override` exists for hero moments.
- `rim_width` is 0.22 (a thin sliver). `rim_dir` is (0.85, 0.35), so the rim only paints edges facing screen-right and up.
  This matches BC's single back-light accent and avoids a fresnel halo all round.
- `rim_amount`: cloth 1.0, cloaks/hoods 1.3, skin 0.5 (otherwise faces wash out), hair 0.6, stone 0.6, foliage 0.8.

### Outline widths
Width is authored in **pixels at a 1080-line screen** (`width_px`) and clamped to world size
(`width_world_min` 1.5 mm, `width_world_max` 18 mm). Close-ups therefore do not get fat lines, and distant objects keep a
contour until they are about 1 px. Do not use `VIEWPORT_SIZE` in the vertex stage: on Godot 4.7/Vulkan it collapsed
the width to zero, so `ref_height` replaces it.

| Object class | `width_px` | Notes |
|---|---|---|
| Hero silhouette (cloak, hood) | 3.6 | Strongest line in the frame. |
| Body, tunic, skirts, armour | 3.0–3.2 | |
| Hose, shoes, small leather | 1.6–2.2 | |
| Hair cards | none | A hull around each card makes worms. Paint the edge instead. |
| Characters at gameplay distance | multiply by `DrawnLook.outline_scale` | |
| Buildings, towers, walls | 2.0–2.6, `width_world_max` 0.08 | Big masses need a bigger world cap. |
| Props (barrels, carts, crates) | 2.0 | |
| Trees and bushes (trunk, foliage mass) | 2.2 on the trunk and the foliage **mass** mesh | Never outline individual leaf cards. |
| Ground and terrain | none | Ink comes from painted cracks and edges. |
| Backdrop / skybox cards | none | Painted only. |
| Ink colour | `#120d12` (warm black) | Never pure black, never grey. |

`wobble` 0.35 at `wobble_freq` 7 gives a brush line that thickens and thins. Use 0 for architecture's straight edges if it
looks wobbly.

## 2. Painted-line rules (in the albedo)
1. **Hems, cuffs, collars and openings**, meaning every open mesh edge, get ink: 4–8 mm on cloth, 1–2.5 mm on leather and straps
   (`ink_edges(boundary())`).
2. **Fold valleys** get ink that **tapers**: thin near the anchor (shoulder, belt), thickest mid-fold, fading
   before the hem crest. Never draw an even-width line the full length.
3. **Do not ink UV seams.** They show up as random bib or box lines. Ink only real construction seams.
4. **Gathers**, where a belt or strap pulls cloth, get short ticks bunched at the anchor.
5. **Creases** at the elbow, knee and ankle are 2–3 short ring marks on the underside, not round the whole limb.
6. **Faces** are drawn front-on and projected (see §4). Brows are heavy and low (8 mm), the upper lid is the darkest line on
   the face, and the lower lid is a short, thin line. Nasolabial lines stay faint except in anger or grief.
7. **Stone**: ink the block joints (2–4 mm, broken, not every joint). Chips get an ink edge on their shadow side only.
8. **Wood**: ink the plank gaps plus 1–2 grain strokes per plank. **Plants**: ink the leaf-mass undersides and the branch forks.

## 3. Brush texture and value structure
- Start every texture from a **flat palette base**. On it, lay **cel shapes** with dry-brush edges
  (`brushy()`: threshold plus fbm wobble), never airbrushed gradients.
- Every material gets 4 tones: `base / shadow / deep / light`, painted as shapes. Light shapes go on planes facing up
  and toward screen-left (the key light).
- Streaks follow the weave or grain direction: 5–8 % on wool, 10 % on leather, 3 % on skin.
- Paper grain is 2–3 % multiplicative noise, applied last.
- Wear goes at the hem: a darker dirt band, a broken lighter rubbed edge, then ink.

## 4. Palette per area (base / shadow / deep / light)
Character colours are in `assets/characters/elias_drawn/tools/paint_elias.py` (`PAL`). Elias's identity colour is
woad blue `#3b5a93 / #2a3f74 / #1b2652 / #6688c2` against warm madder-brown wool and undyed lining `#b8a684`.

| Area | Masonry | Roofs/wood | Ground | Foliage | Rim (`mercy_rim_color`) | Shadow tint |
|---|---|---|---|---|---|---|
| Monteriggioni walls, day | `#b9a07c / #8a7358 / #5c4b3c / #dcc7a0` (pietra forte ochre) | `#9a5a3a` cotto tiles; `#6b4a30` oak | `#8c7a5a` packed earth, `#6f8050` grass | `#5f7440 / #3e5230 / #27361f / #8ea060` olive and ilex | `#ffcf8a` warm sun | `#4a4a6e` |
| Town at dusk / fire | same albedo | same | same | same | `#ff9a45` | `#3a2a4a` |
| Night / chapel crypt | same albedo | same | same | same | `#7fa6ff` moon | `#1e2440` |
| Interiors (chapel, house) | `#c9b593` plaster, `#8a7458` stone | `#5a3e28` beams | `#7a6a54` terracotta floor | n/a | `#ffb070` candle | `#3a2a2a` |
| Backdrop (Tuscan hills) | painted cards only: 3 value layers per hill, atmospheric blue toward the horizon (`#8fa0b8` far, `#6f8a6a` mid) | | | cypress silhouettes `#2f3f2a` with a single light edge | | |

Keep saturation moderate. Hero colours (the woad cloak, Mira's madder, the demon's sickly ochre) are the only strong chroma
in a frame.

## 5. How to paint a texture (process + tools)
The tools live in `godot/assets/characters/elias_drawn/tools/`. All are free (Blender 5.3, Python 3.12 with numpy and opencv).
1. **Export mesh data** (UVs plus rest-pose world positions and normals) from the asset's `.blend`:
   `blender -b <file>.blend --factory-startup --python export_mesh_data.py -- <scratch>/mesh`
2. **Write a painter** by copying the `paint_elias.py` structure:
   - `OBJ` maps each mesh to (palette, pattern, resolution).
   - Each pattern is a function on `Painter`, which exposes `P` (world position per texel), `N` (normal), `M` (mask),
     `fill`, `lay`, `brushy`, `streaks`, `grain`, `ink_edges`, `ink_field` and `noise`. Marks are computed in **3D
     space**, so they flow across UV seams.
   - For architecture, use world height `P.z` for courses of stone and `P.x/P.y` for joint grids. For plants, use `N` for
     the leaf-mass top light and underside ink.
   - Draw hand-placed elements (faces, emblems, signs) as Catmull–Rom strokes in a projected 2D canvas and project them
     onto the mesh (`draw_face` / `sample_face`).
3. **Iterate at 1024** (the default; seconds per mesh). Use `--final` for the 2048 shipping textures.
   `bash iterate.sh <tag>` paints, installs, imports and captures compare, face and gameplay shots off-screen.
4. **Hook up in Godot**: a ShaderMaterial with `drawn_cel` (or `_2s`), `paint_tex` set to the PNG, and `next_pass` set to the outline.
   For characters, use the `DrawnLook` pattern, which swaps materials only.
5. **Review** each capture with a harsh critique at gameplay distance and at close-up. Check silhouette, value grouping
   and line weight, then fix the painter, not the PNG.

Never use photo textures, AI-generated images or paid assets. Never paint over the PNG by hand without also updating the
script, because the script is the source.

## 6. Applying it to the world (for FIX)
- **Buildings, walls, towers**: one `drawn_cel` material per masonry type. Paint courses, joints, a weathering
  streak under every sill and a dirt band at the base. Outline at 2.2 px with a world cap of 8 cm.
- **Ground**: `drawn_cel` with no outline. Painted cracks and stones carry the ink. Use a triplanar variant if UVs stretch
  (add `drawn_cel_triplanar` using the same include).
- **Props**: `drawn_cel` plus an outline at 2.0.
- **All plants**: trunk and branches use `drawn_cel` plus an outline. The foliage mass uses `drawn_cel_2s` with a cutout and
  `shadow_hue` 0.7, with the outline only on the mass mesh.
- **Backdrop**: unlit painted cards (`drawn_cel` with `mid_value = shadow_value = 1`) with no rim and no outline.

## 7. 2-D illustration rendering (portraits, key art) - Lead review 2
- **4 values per material**, each a hard shape: painted highlight (with a small brighter specular core on the
  peak), base, shadow, deep core. Never two flat bands.
- **Inside the hard shadow shape the value moves**: darkest just past the terminator (core shadow), lifting
  toward the far edge with warm reflected light (`BOUNCE`). Shadows lean violet-black (`SHADOW_HUE`), not grey.
- **Band edges are brushed** (noise-broken), not ruled; cloth/leather shadows carry sparse broken hatching.
- **Ink tapers**: thick on the shadow side and at overlaps, thinning to a lost edge toward the key light.
- **Accents**: the orange rim is a broken, tapering sliver only where a form turns to the back-light; one strong
  colour accent per figure (Elias's blue cloak, Anselm's violet stole, Corrado's red livery).
- **Faces are built, not re-coloured**: skull, nose type, eye shape, brow, mouth and age marks differ per person
  (`people.Head(build=...)`); hands have joints, knuckles and separated fingers that wrap what they hold.
- Implementation: `godot/assets/portraits/tools/inkdraw.py` (`Part.auto`, `derive`, hatching in `texture()`).
