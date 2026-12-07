# MERCY art pipeline: realistic characters, gothic painted finish

Owner: Agent ARTIST. Applies to `godot/blender/` and `godot/assets/characters/`.

## Look

Realistic MakeHuman/MPFB bodies (real faces and proportions) in period dress for Tuscany, Holy Week 1300, with a **gothic painted finish**. Toon/cel shading is rejected.

- **Base colour:** baked from procedural "painterly" materials. Large soft value patches are posterised through a colour ramp (hand-tuned value grouping), with fine weave or grain on top and dust toward the hem (object-space Z).
- **Palettes:** dark and desaturated, with one accent per character:
  - Elias: grey cloak + red vow cross.
  - Tomas: earth browns + stone dust.
  - Mira: linen white + woad blue + red ribbon.
  - Anselm: black + violet Passiontide stole.
- **Gold** appears only on holy things (vestments, crucifix). None of the current characters carries gold.

## Toolchain (all free)

| Tool | Version | Notes |
| --- | --- | --- |
| Blender | 5.3.0 | `C:/Program Files/Blender Foundation/Blender 5.3/blender.exe`, installed with winget. |
| MPFB (MakeHuman for Blender) | 2.0.18 | Installed with `blender -b --command extension install-file -r user_default -e mpfb-2.0.18.zip`. |
| MakeHuman asset packs | system assets, skins01/02, hair01/03, bodyparts05/06, shoes02, hats03, dress03 | Unzipped into the MPFB user data dir: `%APPDATA%/Blender Foundation/Blender/5.3/extensions/.user/user_default/mpfb/data`. Download from `https://files.makehumancommunity.org/asset_packs/<pack>/<pack>_cc0.zip`. CC-BY packs end in `_cc-by.zip` / `_ccby.zip`. |
| Godot | 4.7.2 | Used for import checks and retarget screenshots. |
| Python + Pillow | system | Only used for contact sheets. |

## Rebuild a character

```
cd godot/blender
bash tools/run_char.sh elias      # or tomas | mira | anselm
```

Each run does four things:

1. **Build.** Runs `scripts/build_<char>.py` or `scripts/build_cast.py -- <char>`. It produces `godot/assets/characters/<char>/<char>.glb` plus `<char>_report.json` (tris, materials, bones), the source `godot/blender/<char>.blend`, and `godot/blender/portrait_src/<char>_portrait_src.blend`.
2. **Turnaround.** Runs `scripts/render_char.py`, an Eevee turnaround: `godot/blender/renders/<char>_{front,q34,side,back,face,face_side}.png`.
3. **Portraits.** Runs `scripts/portraits.py`, which writes the dialogue portraits (see below).
4. **Contact sheet.** Runs `scripts/contact_sheet.py`, writing `renders/<char>_sheet.png`.

Each build takes about 8–10 minutes on CPU (texture bakes in Cycles). Builds are deterministic and seeded.

Scripts:

| Script | Purpose |
| --- | --- |
| `mercy_common.py` | MPFB bootstrap, shape-key baking, render and lighting helpers. |
| `mercy_garments.py` | Garment geometry: helper shells, hem extension with folds, cloak, hood, bands, tubes; procedural materials; baking; weights; export. |
| `mercy_build.py` | Body build at an exact height in metres, body measurements (`Ctx`), garment recipes, body clean-up, part finalisation, export and report. |
| `build_elias.py`, `build_cast.py` | Per-character recipes. |

## Export contract (follows the Belmont's Curse modding convention)

- **Format:** one `.glb` per character with embedded PNG textures. **No LOD files.** Godot's importer generates LODs (`meshes/generate_lods=true`), which avoids storing the textures three times.
- **Orientation:**
  - Blender: Z-up, the character faces **-Y**, feet on the origin, 1 unit = 1 m.
  - Godot (after glTF conversion): Y-up, faces **+Z**.
- **Skeleton:** one shared humanoid armature, the MPFB `game_engine` rig, 53 bones with UE-style names:
  - Spine and head: `Root, pelvis, spine_01..03, neck_01, head`
  - Arms: `clavicle_l/r, upperarm, lowerarm, hand`
  - Fingers: `thumb_01..03 … pinky_01..03`
  - Legs: `thigh, calf, foot, ball`

  These are the same names as the Quaternius UAL skeleton, so a single BoneMap table maps both onto `SkeletonProfileHumanoid`.
- **Skinning:** at most **4 influences per vertex**, normalised, with weights below 0.01 cleaned. Every vertex has at least one weight. Garment weights are transferred from the body (nearest-face interpolation).
  - Cloaks get a hand-built spine/pelvis gradient plus a little thigh weight at the front of the hem, so legs don't punch through.
  - Small props are rigid to one bone.
- **Morphs:** shape keys (MPFB targets) are **applied into the mesh** for export. The `.blend` and `portrait_src` files keep the live MPFB human.
- **Geometry:** UV0 on everything. Outward normals (recalculated). Thin cloth (cloak, hood, aprons) is solidified, so the back faces are real geometry rather than backface-culling tricks. Skin hidden under clothes is deleted to avoid poke-through and save triangles.
- **Separate parts:** body, hair, eyebrows, eyelashes, eyes, beard, each garment, cape and hood are separate meshes. Capes and hair are always separate parts.

## Material roles (for GODOT's shader mapping)

Every material slot name starts with a role prefix, followed by `<char>_<part>`:

| Prefix | Meaning | Suggested shader template | Examples |
| --- | --- | --- | --- |
| `skin_` | body skin, eyes | skin: SSS-ish wrap, painterly rim | `skin_elias`, `skin_elias_eyes` (alpha-scissor) |
| `hair_` | scalp hair, brows, lashes, beard | hair: alpha-scissor, two-sided, anisotropic-ish spec | `hair_elias_hair`, `hair_tomas_beard` |
| `cape_` | cloaks, mantles, hoods | cloth, two-sided, optional wind sway | `cape_elias_cloak`, `cape_anselm_mantle` |
| `cloth_` | wool and linen garments, ribbons, small cloth props | cloth | `cloth_mira_dress`, `cloth_anselm_stole` |
| `leather_` | shoes, belts, aprons, straps, bags | leather: lower roughness | `leather_tomas_apron` |
| `metal_` | iron, lead, silver | metal | `metal_elias_badge`, `metal_tomas_mallet_head` |

Textures are base colour (sRGB) plus tangent-space normal and roughness (non-colour) per part. Sizes: skin 2048, cloak 2048, garments 1024, small parts 256–512. Hair, brow, lash and eye materials use alpha clip; in glTF this exports as `alphaMode: MASK`. `godot/scripts/actors/material_roles.gd` (owned by GODOT) can switch on `material.resource_name.get_slice("_", 0)`.

## Godot import and retargeting

`godot/blender/tools/godot_bonemap.py` writes a `<file>.glb.import` containing a `BoneMap` (`SkeletonProfileHumanoid`). The settings are: rename bones, unique skeleton `%GeneralSkeleton`, and rest fixer (apply node transforms, normalise position tracks, overwrite axis).

```
python godot/blender/tools/godot_bonemap.py godot/assets/characters/elias/elias.glb Elias/Skeleton3D
python godot/blender/tools/godot_bonemap.py godot/assets/characters/ual/anims.glb Skeleton3D --anim
```

- For character GLBs, the skeleton path is `<Name>/Skeleton3D`.
- UAL needs `nodes/import_as_skeleton_bones=true`, because its armature is a node hierarchy rather than a Skeleton3D.
- The UAL clip names (`Idle_Loop`, …) become `Idle`, `Walk`, … after import.
- After both files are imported, the UAL `AnimationLibrary` plays directly on the character's `AnimationPlayer`, since both use the humanoid bone names.

Verification: `tools/retarget_test.gd` loads a character plus the UAL clips, poses 10 clips and saves a screenshot of each. Run it windowed:

```
godot --path <test project> --script retarget_test.gd -- res://<char>.glb <out_prefix>
```

`tools/shot_grid.py` turns the shots into `renders/<char>_godot_retarget.png`.

## Dialogue portraits

- **Output:**
  - `godot/assets/characters/<char>/portraits/<expression>.png`: 1024×1024 RGBA with a transparent background.
  - `portraits/mobile/<expression>.png`: 512×512 copy.
- **Expressions:** `neutral, grief, anger, fear, resolve, prayer`. They are built from the MakeHuman **expression units** (FACS-style targets in `mpfb/data/targets/expression/units/caucasian`) and mixed in `scripts/portraits.py` (`EXPRESSIONS`, gain 1.3):
  - grief = inner brows up + mouth corners down + slight squint
  - anger = brows down + nose wrinkle + pressed lips
  - fear = brows up + eyes wide + lips retracted, slightly open
  - resolve = slight frown + set mouth
  - prayer = eyes closed, brows softly raised (calm, never tearful)
- **Refitting:** eyebrows and eyelashes are refitted to the deformed face for every expression (`ClothesService.fit_clothes_to_human`).
- **Framing:** head and shoulders, 85 mm lens. A consistent three-quarter angle from the character's right (32°), with the camera slightly above the eyes.
- **Lighting** (the gothic painted finish):
  - warm low candle point light from camera-left (colour 1.0/0.58/0.26)
  - cool moonlight rim from behind-right (0.55/0.68/1.0)
  - a near-black fill
  - AgX with Medium High Contrast
- **Skin:** portraits use the same graded skin texture as the game mesh.
- **Rebuild only portraits:**

  ```
  blender -b godot/blender/portrait_src/<char>_portrait_src.blend --python godot/blender/scripts/portraits.py -- <char> [expr,expr]
  ```


## Elias: modular equipment and moral appearance

Build: `blender -b godot/blender/portrait_src/elias_portrait_src.blend --python godot/blender/scripts/build_elias_modular.py`
(about 10 min). It writes:

- `godot/assets/characters/elias/elias_modular.glb`: **every** module in one file, on the shared 53-bone rig, with named mesh parts you toggle.
- `elias.glb`: the default light-path pilgrim subset, with the same mesh names, morphs and sockets.
- `elias_modular_report.json`: per-mesh material, tris and morphs, plus sockets.
- `godot/blender/elias_modular.blend`: the saved source scene.

The choice was one GLB with toggled parts rather than one GLB per part. Every part shares one Skeleton3D, so there is no skeleton syncing and no per-part retarget, and a hidden MeshInstance3D costs nothing to draw. A full equipment change is just visibility flips.

### Mesh parts (MeshInstance3D names; materials follow `<role>_elias_<part>`)

| Group | Parts | Notes |
| --- | --- | --- |
| Head | `elias_body` (skin + face morphs), `elias_eyes`, `elias_eyebrows`, `elias_eyelashes`, `elias_hair` (tended), `elias_hair_unkempt`, `elias_stubble` | The body is a single mesh, so the head never seams. Brows, lashes and stubble carry the same morphs. |
| Base clothes | `shirt` (cuffs only), `tunic`, `tunic_skirt`, `hose`, `garter_l/r`, `shoes`, `belt` | Undyed and brown wool, linen. |
| Armour | `gambeson`, `gambeson_skirt` (quilted linen aketon), `mail`, `mail_skirt` (haubergeon, elbow sleeves), `coif` + `coif_mantle` (mail coif, face open) | Mail and gambeson only, no plate. Wear the mail over the gambeson. |
| Over | `cloak` + `hood` (over tunic), `cloak_armoured` (refitted over gambeson + mail), `surcoat`, `surcoat_skirt`, `surcoat_cross` | Undyed grey wool. The red vow cross is the accent. |
| Kit | `swordbelt_tunic` / `swordbelt_armour` (one belt per fit), `scabbard`, `purse`, `satchel` + `satchel_strap` (scrip), `badge` (lead scallop), `cross` (red cloth vow cross), `paternoster` (wooden bead cord at the belt) | Use the sword belt that matches the torso layer. |
| Hands and feet | `gloves` (leather, short cuff), `boots` (calf-high, replaces `shoes`) | |
| Penitent | `penitent_tunic`, `penitent_skirt` (undyed sackcloth to the ankle), `penitent_cord` (rope cincture) | Barefoot is not modelled: shoes stay on. |

Weapon sockets are Node3D empties parented to bones (BoneAttachment-equivalent after import). Each has its origin at the grip centre, with **+Y = blade direction (pommel → tip)** and **+Z = palm normal**. So model weapons with the grip at the origin and the blade up +Y.

| Socket | Bone | Use |
| --- | --- | --- |
| `socket_hand_R` | hand_r | sword, staff, torch |
| `socket_hand_L` | hand_l | shield (grip), lantern |
| `socket_back` | spine_03 | shield or sword slung on the back |
| `socket_hip_L` | pelvis | sheathed sword (aligned with the scabbard mouth) |

### Moral appearance (tasteful, period-plausible)

| State | Geometry | Face | Materials | Posture |
| --- | --- | --- | --- | --- |
| **Light** (morality > 0) | tended hair, clean-shaven, pilgrim badge, scrip, paternoster | steady (morphs about 0.15) | little dirt, low wear | neutral |
| **Dark** (morality < 0) | `hair_unkempt`, `stubble`; badge, scrip and vow cross put away as darkness grows | `fatigue` and `hardness` morphs (sunken, narrowed eyes, set mouth), under-eye hollows, pallor | dirt up from the hem, threadbare and torn hems at high wear, **dried, unwashed blood** (brown-red, front and sleeves, never fresh red) | `MercyPosture` modifier: chin down, shoulders up and in, guarded |
| **Penitent / redeemed** (`penitent = true`) | sackcloth tunic + rope, stubble, paternoster | tired, not hard | **ash cross** on the forehead, **scars kept** (`scars` stays set once earned) | slight weary sag |

Values the game can drive (all 0..1):

- **Morph targets** (on `elias_body`, `eyebrows`, `eyelashes` and `stubble`): `fatigue`, `hardness`. They are built from MakeHuman expression units, so they are anatomically plausible.
- **Cloth shader** (`assets/characters/shaders/mercy_cloth_state.gdshader`), used by every non-hair, non-eye material: `dirt`, `blood`, `wear`. Tears switch on above `wear` 0.6, on cloth and cape roles only.
- **Skin shader** (`mercy_skin_state.gdshader`): `ash`, `scars`, `eye_shadow`, `stubble_shadow`, `dirt`, `blood`, `pallor`. Masks are stored in vertex colour **COLOR_0**: R = ash-cross area, G = scars (left brow, right cheek, back of right hand), B = under-eye, A = beard-shadow area.

`assets/characters/elias/elias_look.gd` (`EliasLook`) does all of the above from a handful of properties:

- Equipment: `armour` (NONE, GAMBESON, MAIL), `coif`, `over` (NONE, CLOAK, SURCOAT), `hood`, `gloves`, `boots`, `sword_belt`.
- Moral state: `morality` (-1..1), `penitent`, `scars`.
- Overrides: `dirt_override`, `blood_override`, `wear_override`, `fatigue_override`, `hardness_override` (-1 = derive from morality).
- Methods: `attach_weapon(node, "hand_R")`, `clear_socket()`, `get_socket()`.

On first use it swaps the imported StandardMaterial3Ds for the state shaders, copying the textures over.
`mercy_posture.gd` (`MercyPosture`, a SkeletonModifier3D) adds the posture layer on top of any retargeted clip. Verified in Godot 4.7.2: `godot/blender/renders/elias_looks_godot.png` shows the six states.



## Cloth bones (cape, cloak, mantle, long robes) for spring-bone simulation

`mercy_build.add_cloth_rig` runs inside every export, both `lods_and_export` and the modular Elias build. It adds deform bones to the shared skeleton. They are **extra bones**: the 53 base bones are unchanged and UAL retargeting is unaffected. Cloth bones are not in SkeletonProfileHumanoid, so they keep their names after import.

| Chain | Bones (Godot names) | Parent | Built for | Weighted parts |
| --- | --- | --- | --- | --- |
| Cloak / cape / mantle | `cloak_<col>_01` … `cloak_<col>_04`, with `<col>` ∈ `r2, r1, c, l1, l2` (5 columns from right-front to left-front around the back, 4 segments each = 20 bones) | `UpperChest` (spine_03) | Elias `cloak` + `cloak_armoured`; Anselm `mantle`; Tomas and Mira only if they wear one | Below shoulder−10 cm: the column pair around the vertex (angular blend) × the two nearest segments, with an 8 cm blend band into the torso weights |
| Long robes and hems (hem below knee−15 cm) | `robe_<col>_01` … `robe_<col>_03`, with `<col>` ∈ `fr, br, bl, fl` (front-right, back-right, back-left, front-left) | `Hips` (pelvis) | Anselm's cassock skirt, Elias `penitent_skirt`, any long `*skirt` | Below the crotch: 70% chain, 30% the thigh weights from `skirt_weights`, so the hem still follows the legs when the sim is off |

Bone `_01` sits at the top. Chains follow the outer cloth surface at rest, 1.2 cm inside it. Weights are ≤4 per vertex and normalized.

**`<char>_cloth.json`** (next to the GLB) lists `chains` (root, end, kind `cape`/`robe`, radius) and `capsules`:

- Collision capsules use humanoid bone names, with offset and rotation in bone space.
- Capsules: Hips, Chest and UpperChest (horizontal torso capsules), Left/RightUpperLeg and Left/RightLowerLeg.

**`assets/characters/mercy_cloth.gd` (`MercyCloth`)** builds a Godot 4.7 `SpringBoneSimulator3D` with one setting per chain and `SpringBoneCollisionCapsule3D` children from that file:

```gdscript
var cloth := MercyCloth.new()
cloth.json_path = "res://assets/characters/elias/elias_cloth.json"
character.add_child(cloth)
cloth.external_force = Vector3(0, 0, -6)   # e.g. a burst on attacks or wind
```

Defaults: cape stiffness 0.35, drag 0.25, gravity 0.9; robe stiffness 0.9, drag 0.4, gravity 1.0, all exported for tuning.
The sim is optional. With it off, the cloth follows the torso and legs through the weights alone.

## Fit and clipping QA (required before every handoff)

Quality bar: models are complete and not goofy, with no clothes oddly placed and nothing glitching through materials. The build enforces it like this:

1. **Body under clothes is deleted** (`mercy_build.finalize_body`, `covered()` per character). Skin only exists where it can be seen, so it can never poke through.
2. **Every garment is skinned to the one shared armature**, by weight transfer from a frozen full-body copy (`_weight_src`). Weights are limited to ≤4 and normalized.
3. **Skirt-like parts** (`*skirt`, `apron`) get **procedural weights** below the hips (`mercy_build.skirt_weights`): pelvis at the top fades to 8% at the hem, and the rest goes to the thigh on the vertex's own side, with a 3.5 cm midline blend. Nearest-body transfer gave hems calf and other-leg weights, which let knees pierce the cloth in crouch and sprint.
4. **Layer culling** (`mercy_build.cull_covered` / `qa_fix_layers`, run inside `lods_and_export`). The rank order is shirt, shift, hose → tunic, dress, gambeson, penitent → apron, mail → surcoat, coif mantle. A face of an inner layer is deleted when its vertices *and their neighbours* sit under a higher layer: a ray along the outward normal hits it within 7 cm. Hidden cloth cannot z-fight or poke through. **Capes, mantles and hoods never cull**, because they lift in sprint and roll and the holes would show.
5. **Modular Elias:** stacked combinations use **pre-culled copies** (`gambeson_mailed`, `gambeson_surcoated`, `mail_surcoated`, `tunic_surcoated`, …), and `EliasLook` shows the right copy. Fully covered layers are hidden outright: the aketon replaces shirt + tunic.
6. Belts are built by ray-fitting to the outermost layer at hip height (`mercy_build.belt`). Scabbard and purse are rigid-bound to `pelvis`.

QA renders: `bash godot/blender/tools/qa_all.sh` → `godot/blender/renders/qa/<char>_qa.png` (+ `_a`/`_b` halves).

- Rows: rest, Sprint, Sword_Attack, Crouch_Fwd, Spell_Simple_Shoot (arms raised), Roll, Sitting_Idle, Fixing_Kneeling.
- Columns: front, side, back, 3/4.
- Rendered in Godot 4.7.2 with the shipped retargeted library.

Every sheet is inspected, and defects are fixed and re-rendered before handoff.

### QA results

**Status (current GLBs, 22:29–22:37 build):**

- In this build: skirt weights, edge relaxing and layer culling.
- **Not yet signed off.** The post-fix QA sheets were not re-rendered because the host became unresponsive.
- **Known defects from the pre-fix pass:**
  - Tomas: tunic showed through the apron on the chest, and the knees came through the skirt front in crouch and sprint. Both are addressed by culling and skirt weights, but not re-verified.
  - Elias mail+surcoat: the coif had spiky stray vertices. The fix is written: solidify before binding, coif now covers the shoulders, separate mantle dropped. It is not yet in the GLB.
  - Cloth bones are not yet exported.

<!-- QA_RESULTS -->

## Historical accuracy rules (checked in every critique)

- Adults are 7–7.5 heads tall; Mira (9) is about 5.5 heads (1.30 m).
- Materials are limited to wool, linen, leather, iron and wood (lead for the pilgrim badge, silver only for the pyx). No front buttons on commoners. No plate armour. Soldiers wear mail, gambeson and kettle hat.
- **Elias:** linen shirt, brown wool tunic to the knee, hose with garters, turnshoes, grey hooded pilgrim cloak, scrip on a strap, lead scallop badge and red cloth vow cross.
- **Tomas:** linen shirt, brown tunic hitched for work with sleeves to the elbow, heavy leather apron with stone dust, mallet at the belt, short greying beard.
- **Mira:** linen shift showing at the neck and wrists, ankle-length woad-blue gonnella with a let-down hem band, linen apron, red ribbon on the plait, wooden cross keepsake.
- **Anselm:** ankle-length black wool tunic with a cincture, hooded black mantle, violet stole (Passiontide), white tonsured hair, clean-shaven.
- **Count Ruggero:** paused. The antagonist is being redesigned.

## Known gaps

See the per-character `*_report.json` and the latest critique notes in the ARTIST hand-off.
