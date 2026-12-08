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

## Round 3 (Lead review 3 + Jared's method change, 7 Dec 2026)
**`--elias` now defaults to `drawn`** (`DrawnLook.mode_from_args()`); `--elias=model` restores the 3-D look.
FIX: the next export ships the drawn Elias with no extra flags. `appearance.gd` is unchanged.

**Method change (Jared):** stop drawing figures shape-by-shape in code (`keyart.py` / `people.py` hit their
ceiling: the anatomy came out distorted). Key art and portraits are now made by **posing the drawn-look 3-D models**:
- `scenes/debug/portrait_studio.tscn` + `scripts/actors/drawn/portrait_studio.gd`: loads a character, applies the
  drawn look (Elias: `DrawnLook`; cast: `DrawnSkin`), holds an idle frame, then poses it with
  `scripts/actors/drawn/studio_pose.gd`. That SkeletonModifier3D has skeleton-space ops: turn / swing / aim /
  two-bone arm IK / hand orient / finger curl (grip) / fan (relaxed cascade). It also places props (staff, spear,
  book) in the posed hands, frames the shot (bust: head and shoulders about 45 % of height; key: full figure) and
  renders on chroma green. It writes `<out>.json` with the eye, head and neck screen points.
  Usage: `godot --path . --position 10000,10000 res://scenes/debug/portrait_studio.tscn -- who=<elias|mira|tomas|anselm|corrado|remnant> shot=<bust|key|hand> expr=<neutral|anger|fear|grief|resolve|prayer> w=1600 h=2000 out=X.png`
- `scripts/actors/drawn/drawn_skin.gd`: the drawn_cel ramp, rim and ink hull for any character's own albedo
  textures. It also fills black UV-gap texels in the cast cloth bakes (Tomas's tunic rendered black holes) and
  gives inner layers (shirt, hose) no hull.
- `assets/portraits/tools/finish.py`: the 2-D pass. It only does things that cannot distort anatomy: chroma key,
  outer ink weight (heavier on the shadow side), paper grain, optional wash background, blink lids at the
  exported eye points, and the HUD crop. `tools/render_set.sh <who> <outdir>` renders a full 13-file set.
- Anselm: black skullcap (pileolus) on the Head bone instead of the grey band; his hands hold a book.

**3-D Elias fixes (drawn mode):**
- Skin ramp: the lit band was held below paper white, so the flat white face patch is gone (`band_lit 0.42`,
  `lit_boost 0.9`, plus a narrow mid band).
- Hands: the painted hand mask never reached the mesh (the hand sits at |x| 0.42–0.54, not above 0.55). Hands
  are now sun-browned and darken toward the fingertips, with shadowed finger sides. The `body_*.png` textures
  were re-baked.

**Status: NOT installed.** The six pt5 sets are rendered to scratch only (`cache/scratch/draw/pt5/`). The live
`assets/portraits/*` files are the round-2 drawn sets. Zoomed vision QA against user_ref_5 found results that
still look off:
- Corrado and the Remnant share Elias's face mesh, wear an oversized kettle hat, and their cream surcoat reads as
  a dress.
- Inner hull artifacts: black spikes on Anselm's collar and a pale scalp gap in Elias's hair parting.
- A flat light band across the neck.
- Mira's eyes glow, and her face texture is blotchy.
- Elias's staff hand sits at the frame edge.
- Overall the renders read as stylised 3-D, not yet as Belmont's Curse illustration.

Key art was not re-shot. **Open:** the compare-shot stance is still wide; the base Idle clip is wide-legged and
the DrawnPose contrapposto is too weak to fix it.

**Foot contact:** flipping the default to drawn made `test_foot_contact` fail. DrawnPose ran after FootIK and
lifted the planted foot 5–9 cm. `DrawnLook._add_pose()` now moves DrawnPose ahead of FootIK in the Skeleton3D
child order, so FootIK re-plants the feet after the contrapposto.

## Round 4 (Lead review 4, 7 Dec 2026)

**New cast models (DRAW-owned, FIX's GLBs untouched):** `blender/scripts/build_cast_r4.py <corrado|remnant|mira>`
reuses the MPFB pipeline (`mercy_build`/`build_cast`) but writes to `assets/characters/cast_r4/<who>/`, caches
textures in `blender/textures_r4/`, and skips `portrait_src`. The studio loads these for Corrado, Remnant and Mira.
- Corrado: male MPFB base (muscle 0.85, broad shoulders, V torso), square head, wide jaw and chin, humped nose
  knocked sideways (asym targets), lowered brows, short scruffy beard trimmed to 7 mm.
- Remnant: male, lean (weight 0.22), hollow cheeks, sunken eyes and eye bags, 3.5 mm stubble.
- Both: gambeson, full-sleeved mail haubergeon with a ring pattern, a sleeveless knee-length belted livery
  surcoat with a slit at the front, and a kettle hat built at 1.35× the measured head width. Corrado's surcoat is
  oxblood. Remnant's is faded, with an unfaded shield-shaped patch where the arms were unpicked.
- Mira: long-sleeved cotta with a high round neck, a camicia showing only as a collar band, and a linen veil, with
  the braid and faded ribbon behind.

**Painted faces:** `assets/portraits/tools/export_face_mesh.py` (Blender) and `paint_face.py` write
`assets/portraits/paint/<who>_skin.png`. Each is a flat skin value with painted brows, lash line, lid crease, lip
line and tint, a nose shadow shape, cheek warmth and per-character marks: Corrado's scar and broken-nose bridge,
Remnant's sunken sockets and hollows, Mira's freckles, and age lines on Tomas and Anselm. Marks are placed from
the model's own landmarks (eye-mesh centres, plus the nose tip and chin from the midline profile).
`DrawnSkin.apply(root, who)` picks the texture up automatically. It uses 3 hard face bands, a strong rim, hides the
brow and lash cards and damps the eyes.

**Render-extracted ink:** after the colour frame, the studio renders normals and depth/part-id passes
(`shaders/drawn/drawn_gbuffer.gdshader`, `<out>_n.png`, `<out>_d.png`, `<out>_ids.json`). `finish.py --lines`
(on by default) draws ink at depth breaks and part boundaries, with thinner lines at sharp normal creases.
Hair-card and eyeball interiors are excluded. Pass `gbuf=0` to skip these passes.

**Poses and camera:** default yaw is now -40°, with a 4° lean into frame (`lean=`) and a camera ~0.16 frame-heights
low looking up (`low=`). Elias's staff hand is raised and moved inward, with the frame led wider (`lead=0.13`).

**Key art:** `shot=key` now applies a held gust to the drawn cloak (`drape_wind` uniform in
`drawn_drape.gdshaderinc`, carried into the outline and g-buffer passes; `windx=`/`windz=`). `finish.py --bg dusk`
paints a dusk sky, ridge and distant tower.

**Compare stance:** `DrawnPose.leg_in` went from 7° to 11° to narrow the base idle.

**Status:** these are not installed. The zoomed review still finds faults: the key-art pose is still the neutral
idle (the cloak gust reads well), Anselm's skullcap barely shows under the low camera, Tomas's beard is a black
mass under grey hair, and the overall finish still reads as "stylised 3D". Installed portraits remain pt4.

## Canva portrait method (approved by Jared)

Elias's dialogue portrait is now an AI-generated painting made in Jared's Canva account (Magic Media), then edited.
It is credited in `CREDITS.md`.
- The source is `assets/portraits/source/elias_canva.png` (2688x3840). The folder has a `.gdignore` and is in the
  export `exclude_filter`.
- Matte: `py -3.12 assets/portraits/tools/cutout.py <src> <cut.png> --work 1400 --thr 14 --ink 9 --seal 5
  --bgrect 0,640,780,1850 --bgrect 2380,0,2688,480 --fgrect 2150,1950,2560,3600 --fgrect 70,3020,300,3840`.
  It flood-fills from the frame through a background colour model, stopping at the painting's ink outline.
  GrabCut cleans up the edge and a guided filter gives a soft alpha. The rects are per-image hints.
- Set: `py -3.12 assets/portraits/tools/canva_set.py <cut.png> assets/portraits/elias --crop 90,30,2190,2655
  --hud 590,200,1690,1300 --eye 1002,697,54,19 --eye 1250,669,52,18`. This writes `neutral`, `neutral_blink`,
  `hud` and `hud_hurt` at 800x1000 and 256x256. The blink paints the lids closed from the image's own colours,
  and the sides and bottom are faded.
- The pt4 Elias expression files were removed so every expression falls back to the new neutral. A backup is at
  `%LOCALAPPDATA%/hermes/cache/scratch/draw/pt4_elias_backup`; the files are also in git history. The other five
  characters keep pt4.
- Live capture: `docs/shots/canva_portrait_dialogue.png` (from `ui_capture.tscn`).

## Dialogue layout (Belmont's Curse match)

The layout lives in `scripts/ui/dialogue_box.gd`. Every value is a fraction of the viewport, set by the constants
at the top of the file and applied in `_set_layout()`, which re-runs whenever the window is resized.
- Every speaker uses the same bottom-left slot (`SLOT`). The bust is 35% of the screen height and the screen's
  bottom edge crops it, with the head top at 65% down the screen. It is drawn in front of the box and faces
  into it.
- The box runs from the bust's shoulder to 80% of the width. It is 19% of the screen height and sits 3% above
  the bottom edge.
- The frame is translucent parchment with a thin gold rule and an ornate flourish at the bottom-right. The
  advance glyph sits in a seat centred on the bottom edge.
- The name is in gold small caps above the box, beside the bust. The text is cream, 2.8% of the screen height,
  with a gold arrow before it.
- Faint gold shards drift around the head (`ShardFlecks`).

## AI portraits for the other five speakers (ChatGPT image generation)

- **Sources:** `assets/portraits/source/<name>_gpt.png`. Anselm was regenerated through Codex: the first image
  (modern Roman collar) was rejected, and the replacement has a tonsure, no collar band and no buttons, a cappa
  and a violet stole.
- **Matte:** `cutout.py ... --work 1122 --thr 12 --lw 1.0 --ink 9 --seal 3 --robust 8 --tex 3 --pocket 600`.
  - `--robust` keeps figure parts that touch the frame out of the backdrop model.
  - `--tex` stops the flood at textured areas such as mail and wicker.
  - `--pocket` cuts out enclosed backdrop gaps.
  - Anselm used `--thr 16 --lw 0.6 --robust 14` with no `--pocket`.
- **Sets:** `canva_set.py ... --mirror --nohurt --floor 0.035 --gamma 0.9`. Crops are sized to Elias's framing:
  eye spacing about 0.13 of the crop width and the eye line about 0.25 down (lower for the hats). The exact
  boxes are in `assets/portraits/tools/build_ai_sets.sh`; it reads the cutouts from scratch. Anselm uses
  `--crop=266,-41,1171,1090 --hud 528,50,908,430 --eye 663,228,30,13 --eye 771,264,24,12`.
- **Expressions:** none yet; the DialogueBox falls back to `neutral`.

