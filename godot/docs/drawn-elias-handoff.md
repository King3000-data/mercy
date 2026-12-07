# Drawn-look Elias: handoff and checkpoint (Agent DRAW → FIX)

Status: **The Elias drawn look, key art, style bible and the 6 portraits are delivered, uncommitted.** This file is the
checkpoint log and the handoff to FIX.

## Direction (Jared, 7 Dec 2026)
- In-game Elias is a **3D model that looks hand-drawn**, following the Belmont's Curse method. There is no 2D cut-out rig.
- Once approved, the same drawn method applies to **everything**: buildings, walls, towers, ground, props, plants and backdrop.
  See **`docs/drawn-style-bible.md`**.

## Checkpoints
1. ✅ Concepts:
   - **`docs/shots/elias_keyart_concept.png`** is the main hero key art. It shows:
     - a 3/4 pose with weight on the near leg and wind in the cloak
     - the near hand gripping the cloak edge and the far hand on the pilgrim staff
     - a sunset rim, with Monteriggioni behind
     - 7.5-head proportions, hose with calves, and a fitted tunic with belt gathers and a slit skirt
     - worn cuffs, tousled hair with a sheen band, and a deep hood
   - Identity accents, period-correct (the docs call him an "armed pilgrim"): a pewter **scallop pilgrim badge** on the
     cloak shoulder, and **Tomas's mason's mark** tooled on the scrip flap.
   - Source: `assets/portraits/tools/keyart.py`. `elias_turnaround_concept.png` is now only a construction reference.
2. ✅ Shader set, `shaders/drawn/`:
   - `drawn_cel.gdshaderinc` and `drawn_cel.gdshader` provide:
     - painted albedo with 3 hard bands
     - shadow hue from `mercy_shadow_tint`
     - rim from `mercy_rim_color`, now a thin sliver (`rim_width` 0.22)
     - an optional `alpha_tex` cutout
   - **New:** `drawn_cel_2s.gdshader`, two-sided cloth. Its back faces show a **lining colour**. Used for the cloak and hood.
   - **Fixed:** `drawn_outline.gdshader`. It used to push along the view-space normal using `VIEWPORT_SIZE`, which
     collapsed to 0 width on 4.7/Vulkan, so the outline was invisible. It now pushes in model space with `ref_height = 1080`.
     Verified with a sphere test (`shot=spheretest`) and on Elias.
3. ✅ Texture pipeline, `assets/characters/elias_drawn/tools/`:
   - The chain is `export_mesh_data.py` → `uvpaint.py` → `paint_elias.py`, producing 45 textures. Iterate at 1024; `--final` gives 2048.
   - `iterate.sh <tag> [--final]` paints, installs, imports and captures in one step. `OL=<n>` scales the outline.
   - Paint changes in rounds 3–7:
     - removed the UV-seam "bib" ink
     - heavy-wool cloak: fewer and deeper folds, worn hem, shoulder light shelf, dark side away from the key
     - tunic belt gathers and cuff wear
     - front and back riding slits in the skirt
     - mason's mark on the scrip
     - face: low heavy brows, hooded straight upper lid, brow-ridge and jaw shadows, quiet mouth, stippled stubble
     - scalp painted the hair colour, so card gaps read as hair; a single sheen band
4. ✅ Godot hookup: `scripts/actors/drawn/drawn_look.gd` (`DrawnLook`) swaps **materials only**.
   - Use `--elias=drawn|model` on the slice. The default stays `model`; flip it in `appearance.gd` once Jared approves.
   - Tunables:
     - `DrawnLook.outline_scale` (static)
     - per-mesh `HULL` widths
     - skin ramp: lit 0.2, mid 0.86, shadow 0.55, rim 0.5
     - hair cards: cutout 0.5, flat ramp, no hull, because a hull per card draws worms
5. ✅ Captures, all off-screen:
   - `docs/shots/drawn_elias_compare.png` (model vs drawn, 2048 textures)
   - `drawn_elias_face.png` and `drawn_elias_gameplay_dist.png`
   - `drawn_elias_run_strip.png` and `drawn_elias_attack_strip.png`, 8 frames each, sampled from `AnimationPlayer`
   - The stage: `scenes/debug/drawn_compare.tscn -- shot=compare|face|gameplay|run|attack|turn|spheretest look=both|drawn|model [ol=N] [expr=…] [dbg=1]`
6. ✅ `docs/drawn-style-bible.md` covers:
   - ramp and rim values
   - an outline width table per object class
   - painted-line rules
   - per-area palettes
   - the process, and how to apply it to the world
7. ✅ Portraits in `assets/portraits/<who>/` for elias, mira, tomas, anselm, corrado and remnant:
   - Half-body at 800×1000 **with arms and hands**.
   - 6 expressions (neutral, resolve, anger, grief, fear, prayer), each with a `_blink` variant except prayer.
   - `hud.png` (256², full head and shoulders) for each character; Elias also has `hud_hurt.png`.
   - Source: `assets/portraits/tools/portraits.py`. Every shape is hand-placed; no AI, no tracing.
   - Period details:
     - **Anselm**: violet Lenten stole, black cappa over a surplice, tonsure, breviary.
     - **Corrado and the Remnant**: kettle hats with comb and riveted brim, gambeson or mail and coif, faded livery with
       the lord's arms **unpicked** (needle holes).
     - **Tomas**: leather apron and bush hammer.
     - **Mira**: madder gown with a linen chemise, a braid with a faded blue ribbon, and a simple wooden Latin cross.

## Review log (at least 5 harsh rounds on Elias)
| Round | Findings / changes |
|---|---|
| r1–r2 | Base read. Face too soft, hair holes, seam bib, regular pleats. |
| r3 | Outline invisible, traced to the shader bug above. Hair "worms" came from the hair hull. |
| r4 | Outline works. Brow-ridge band too wide; face camera framed the forehead; staff covered the face in the compare shot. |
| r5 | Brows and lids redrawn lower and heavier; nasolabial lines and mouth quietened; scalp reads as hair. |
| r6–r7 | Hair ramp flattened, stubble stippled, finals rendered at 2048. |

Still open:
- **Hair mesh**: the 3D hair is still the original rounded cap. The tousled clumps exist in the key art and portraits only.
  A new hair-card mesh is a modelling task, for FIX or a later DRAW pass.
- **Skirt slit**: painted on, not cut into the mesh.

## Hooks for FIX
- The skeleton is unchanged (`Elias_skeleton`, 53 bones). Drawn mode only swaps **materials** on the same
  `elias_modular.glb` instance, so foot IK, spring-bone cloth and sockets work on both looks without changes.
- To restyle the world, follow bible sections 5–6:
  - copy the `paint_elias.py` structure for each asset
  - use `drawn_cel` with `next_pass` set to `drawn_outline`
  - use `drawn_cel_2s` for cloth, banners and foliage cards
- The rim is screen-space. If the world's key light differs, change `rim_dir` in `drawn_cel.gdshaderinc`.
- The exported PCK is **stale** until FIX re-exports. All captures above come from the editor binary in project mode.

## Files touched outside DRAW folders
- `scripts/actors/appearance.gd`: `setup(model, drawn := -1)` creates the `DrawnLook` node.
- New files: `scenes/debug/drawn_compare.tscn`, `docs/shots/drawn_elias_*.png`, `docs/shots/elias_keyart_concept.png`.
- Round 2 (Lead review 2): shared shaders `shaders/drawn/drawn_outline.gdshader` + `drawn_cel_2s.gdshader` now
  `#include drawn_drape.gdshaderinc`; `drape_enabled` defaults to **false**, so every non-cloak user (FIX's world)
  is unchanged.

## Round 2 (Lead review 2, 7 Dec 2026)
1. **Rendering depth** (key art + portraits, `inkdraw.py`): `Part.auto()` is now volumetric - the shape's
   distance field is read as a form, lit by the key, and quantised into 4 hard values (painted highlight with a
   specular core / base / shadow / deep core) with a soft core-shadow gradient inside the hard shadow shape,
   warm reflected light at the far edge and brushed (noisy) band edges. Authored bands keep the form gradient.
   Ink tapers harder (lost edges toward the light). Cloth/leather shadows get broken diagonal hatching.
2. **Distinct faces** (`people.py`): `Head(build=...)` warps the head construction per character (skull,
   crown, jaw width, brow ridge, nose type straight/aquiline/broken/broad/button, eye size/tilt/hood/roundness,
   brow weight/arch/colour, mouth width/corners, cheek hollows, temples, eye bags, scars, freckles, Mira's gap
   tooth). Builds: `ELIAS_B`, `MIRA_B` (18, soft, round eyes, freckles), `TOMAS_B` (50s, broad nose, heavy brow,
   bags), `ANSELM_B` (60s, gaunt, aquiline, hooded), `CORRADO_B` (40s, broken nose, split brow + cheek scar),
   `REMNANT_B` (hollow-cheeked). **Poses**: `portraits.pose()` warps each body (lean, stoop, shoulder tilt) -
   none are symmetric now. **Hands**: `people.hand()/grip()` - jointed 2.5-D hands (palm slab + 3 phalanges per
   finger + opposable thumb, depth-sorted, knuckle highlights, nails, palm creases); grips wrap the shaft that
   passes through the computed finger-loop centre (staffs/spear/bill/hammer are drawn through the grip).
   Key art: weighted legs (weight leg under the neck pit, free knee bent, thicker thighs/calves), grips on staff
   and cloak, Elias build.
3. **3-D Elias** (drawn mode only):
   - Face: `paint_elias.py` face is one clean skin value + crisp linework (no streaks, no painted cheek/jaw
     planes, no blurred stubble smear); skin cel ramp softened (`band_lit 0.55`, `shadow_value 0.72`).
   - Hair: `tools/make_hair.py` (Blender 5.3, `-b`) builds `hair_drawn.glb` - a scalp shell + 54 clumped,
     tapered, solid lock shells (fringe swept to his left, crown whorl tousle, layered back rows, temple/side
     locks). Solid shells get the ink hull, so every clump is outlined. `DrawnLook._add_hair()` skins it 100 % to
     the Head bone through the stock hair's own Skin and hides the stock hair. Texture: `make_hair_tex.py`.
     Preview without Godot: `tools/preview_hair.py` (workbench renders).
   - Cloak: there are **no cloth bones** on `elias_modular` (MercyCloth is unused), so weight is a vertex
     drape in `drawn_drape.gdshaderinc` (deep pipe folds with analytically bent normals, hem hangs in toward the
     legs, slow sway; hood roll inflate). FIX: if a cloth chain lands later, lower `drape_hang` in `DrawnLook.DRAPE`.
   - Idle: `scripts/actors/drawn/drawn_pose.gd` (SkeletonModifier3D) - contrapposto (weight on the right leg,
     free knee bent, thighs in, pelvis/chest counter-tilt and twist, head turned, arms settled with bent elbows).
     Limb swings are done in skeleton space (`_swing`) so they do not depend on the retargeted bone axes.
     Idle-only: fades out on non-idle clips, so locomotion, attacks and FootIK are untouched.
     `drawn_compare.tscn -- shot=posetest look=drawn` renders one tile per parameter for axis checks.
   - Re-shot: `drawn_elias_compare/face/gameplay_dist/run_strip/attack_strip/turn.png`.
