# DRAW → FIX handoff (character look and physics)

From: DRAW (character art). To: FIX (owns `scripts/actors/style_figure.gd`, `shaders/style/*`, `slice_level.gd`, `enemy.gd`, `church_level.gd` and shared physics). Routed by Jared.
Spec: `docs/bc-style-research.md`, the BC research spec. DRAW will not edit any file listed here; each item is a request.
## Integration status — recovered 2026-12-08 (source inspection only)

The request/spec text below is preserved as the original handoff, **not a current implementation inventory**. See `docs/FIX-V05-STATUS.md` and `docs/FIX-V05-RECOVERY.md` for evidence and unresolved gates.

- **§1 applied in source:** `style_figure.gd` uses `drawn_outline`, 1.2 px / 6 mm cap, room ink, hair/transparency skips and per-surface COLOR detection. Historical Mira comparison is recorded in FIX status. The old fixed-1.2-cm description below is superseded; current rendered acceptance was not rerun.
- **§2 applied in source:** `slice_level._build_player()` skips `dye_elias` / `_strong_rim` when drawn look is enabled and sets `Game.key_dir_screen` per room. This does not verify the not-yet-wired Elias BC 90-degree view.
- **§3 PARTIAL:** `CharacterModel.setup()` now auto-attaches MercyCloth for matching sibling cloth JSON; presets, collisions, forces, turn reset and optional held updates exist. Simulation uses the idle modifier callback, not the requested physics callback; force/reset calculation runs in physics. Elias BC and Mira JSON both exist. Current player spawn remains `elias_modular.glb`; Elias BC integration is still open.
- **§3 symmetry OPEN:** the historical same-facing control completed with zero reported error; the later experiment was interrupted. Startup-reset changes remain in the tree, but the recovered opposite-facing run still reported 0.677 m worst centroid discrepancy. Existing tests use an early process-sample window and centroid metric, so a passing suite does not satisfy per-chain mirrored-motion acceptance. AC budget must be rechecked; no tolerance was widened in recovery.
- **§4:** ortho remains opt-in (`ORTHO := false`, `proj=ortho`); the failed in-game framing is not resolved by the capture size.
- **Release state:** shader warm-up/loading is PARTIAL; final boss/church polish, current native walkthrough and new export/ZIP remain open. Existing exports are stale. Recovery launched no engine/tests/perf and changed documentation only.

## 1. Ink outline: thin, coloured from the palette, no hull on hair, no hull on faces

The spec asks for thin ink of about 1.0–1.4 px, coloured from the room palette, with no outline on the hair.

The current call is `style_figure.outline(root, 0.012)`, made from `slice_level.gd:270`, `enemy.gd:80`, `church_level.gd:692` and `spawn_probe.gd:21`. It uses `shaders/style/character_outline.gdshader`, which pushes the hull out by a fixed **world** width of 1.2 cm (`VERTEX += NORMAL*width`).

- In ortho at gameplay size (about 120 px/m) that is about 1.4 px, which is fine.
- In close-ups (dialogue and the camera push-in) it is 5–15 px. It also pokes **through concave face geometry**: eye sockets, nostrils and the mouth corners. That is the "dark eye sockets / teeth band" on Mira (`lookdev/mira/m6_k_face.png`).
- It is also applied to hair surfaces whose material name does not start with `hair` (for example the drawn hair shells).

**Requested change in `style_figure.gd`** (a drop-in, with the signature kept):

```gdscript
const OUTLINE := preload("res://shaders/drawn/drawn_outline.gdshader")   # DRAW-owned, screen-px width
const SKIP := ["eyes", "eyelashes", "eyebrows", "garter", "badge", "paternoster", "stubble", "purse", "cross",
	"teeth", "tongue", "hair", "braid", "plait", "coif_tie"]               # + no ink on hair (spec)
static func outline(root: Node, width := 0.012, colour := Color(0.03, 0.02, 0.035), width_px := 1.2) -> int:
	var m := ShaderMaterial.new()
	m.shader = OUTLINE
	m.set_shader_parameter("width_px", width_px)          # spec 1.0-1.4 px at 1080 lines
	m.set_shader_parameter("width_world_max", 0.006)      # close-ups never exceed 6 mm
	m.set_shader_parameter("width_world_min", 0.0008)
	m.set_shader_parameter("wobble", 0.2)
	m.set_shader_parameter("ink", colour)
	m.set_shader_parameter("use_color_normals", true)     # meshes carry smoothed normals + per-vertex width in COLOR
	# ... rest unchanged (skip by name, skip transparent, skip resource_name "hair*")
```

- **Colour from the room palette.** Pass `colour` as the room's darkest shadow colour, multiplied by about 0.45, instead of the fixed near-black. Suggested sources: church `#2a2236` → ink `#130f18`; town dusk `#2b3040` → `#13161d`. One `Color` per level, set where `outline()` is called.
- **Faces.** DRAW's GLBs will carry a `COLOR` vertex attribute: rgb holds the smoothed outline normal and a=1. On the face area around the eyes, nose and mouth a=0, which is what `use_color_normals` reads as the width scale. The hull then keeps the silhouette and drops the interior face strokes. Meshes without COLOR should keep `use_color_normals = false`. A safe detection is `mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR`, set per surface by making a duplicate material.

## 2. Albedo-only materials

The spec asks for albedo-only painted textures, with no normal or roughness maps, and 3 material templates per character (Body, Hair, Cape).

- `EliasLook._convert_materials()` (asset-owned) and `style_figure.dye_elias()` (FIX) still bind `*_normal.png` and `*_rough.png`. `slice_level._strong_rim()` also tunes `rim_strength` and `rim_scale` on the old painted shaders.
- **Request:** when `DrawnLook.enabled()` is true, skip `fig.dye_elias(player)` and `_strong_rim(player)`. The drawn look already sets the 2-band cel, the coloured shadow and the key-side rim from `shaders/drawn/drawn_cel.gdshader*`.
- **Room key-light direction.** The spec wants the rim aimed from the room's key light on screen. Please expose one per-level value, `Game.key_dir_screen: Vector2`, for example the church's key from the windows, upper left (-0.6, 0.8). DRAW will read it in `drawn_look.gd` and feed it into `drawn_cel` (`rim_dir`). Until it exists, DRAW uses an upper-left default and keeps the fixed `#5fd0ff` rim only for captures.

## 3. Cloth and hair physics: SpringBoneSimulator3D replaces the current robe chains

The spec asks for SpringBoneSimulator3D chains for cape, hood and hair, reset on facing turns, with optional 15 Hz held updates on cape and hair only.

**What exists now:**
- The Blender pipeline (`mercy_build.add_chains`) bakes `<prefix>_<col>_NN` bone chains into the GLBs and writes `<char>_cloth.json`. Only `mira/mira_cloth.json` exists in the repo today.
- In game nothing simulates those bones. Cloth motion comes only from the `drawn_drape` vertex sway (shader time) and from the `AnimLayer` lag springs on neck and arms.
- `assets/characters/mercy_cloth.gd` (`MercyCloth`, a SpringBoneSimulator3D wrapper with collision capsules) is never instantiated.

**Requests** (shared physics, so FIX owns them):
1. **Instancing.** After `player.setup_player(...)` in `slice_level.gd`, and after NPC setup in `church_level.gd` and `enemy.gd` (human NPCs only; demons are excluded):
   ```gdscript
   var cloth := MercyCloth.new()
   cloth.character = player            # or the NPC root
   cloth.json_path = "res://assets/characters/elias/elias_cloth.json"   # DRAW will ship one per character
   player.add_child(cloth)
   ```
2. **Presets.** Wool cloak, linen veil/coif, hair, leather strap and mail. They should be read from `kind` in the json:

   | Preset | stiffness | drag | gravity | radius |
   |---|---|---|---|---|
   | wool cloak | 0.35 | 0.25 | 0.9 | 0.03 |
   | linen veil/coif | 0.25 | 0.35 | 0.6 | 0.02 |
   | hair | 0.6 | 0.45 | 0.3 | 0.015 |
   | leather strap | 0.8 | 0.5 | 1.0 | 0.01 |
   | mail | 0.95 | 0.6 | 1.0 | 0.02 |

3. **Collisions.** Use the capsules listed in the json: pelvis, thighs, spine_02, upper arms and head. Add a 2-sided plane at the ground.
4. **Determinism and turns.**
   - Run on `physics_process` at a fixed 60 Hz (`SpringBoneSimulator3D` mode `MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS`).
   - On a facing flip (`player.facing` sign change), call `sim.reset()` so the cape does not swing through the body. This is the spec's "reset on facing turns".
5. **Inertia.**
   - Feed `external_force = -body_accel * 0.02 + wind(t)`.
   - The idle wind should be about 0.15 m/s², varying at 0.3 Hz. Room interiors should get 30% of that.
   - Jumps and landings inject a one-frame impulse.
6. **Held updates (optional).** Cape and hair update at 15 Hz with the result held between steps (BC's chunky cloth). Do this by simulating every frame and only copying the bone poses every 4th frame.
7. **Remove the shader sway.** Once MercyCloth is active on a character, DRAW will set `drape_sway = 0` in `drawn_look.gd` for that character, so the cloth does not double-animate. DRAW needs a flag for this: `player.set_meta("spring_cloth", true)`.
8. **Tests.** Extend `tests/` with run, turn, jump, attack, guard and pray: assert no NaN bone transforms, tip distance from the root within 1.2× rest length, and symmetric results for a mirrored input. Add a perf budget of under 0.25 ms per character. That number must be measured on AC power; battery numbers are not valid.

DRAW will ship, per character, the chain bones and `<char>_cloth.json` with `kind` per chain. Mira's json already exists.

### 3a. Elias BC rebuild: chains shipped (2026-12-08)

The new Elias is `assets/characters/elias_drawn/elias_bc.glb`. It is built by `blender/scripts/build_elias_bc.py` from `elias.blend` and the hybrid head source, which is now in the repo at `blender/elias_head_src/`. The build is reproducible from the repo.

- **Mesh (c4):** 9,311 verts total (Body 5,090, Hair 1,557, Cape 2,664), max 4 influences, on the shared game skeleton plus the chain bones below. The head now has ears and silhouette-breaking hair locks; the buckler is built facing out from the left forearm when the arm hangs down.
  - `elias_bc_body` (material `Body`, 4,946 verts): skin, face, belted tunic to just above the knee, sleeves, hose, slim knee-high boots, belt, pouch, trowel, buckler, clasp and scallop.
  - `elias_bc_hair` (material `Hair`, 1,529 verts).
  - `elias_bc_cape` (material `Cape`, 2,664 verts): cloak and lowered hood, solidified 6 mm, so it has real backfaces and needs no two-sided shader.
- **Chains** (all deform bones, connected, listed in `elias_bc_cloth.json` with `kind` and `radius`, plus 8 collision capsules on humanoid bone names):

| kind | chains | root parent | bones |
|---|---|---|---|
| cape | `cloak_r2`, `cloak_r1`, `cloak_c`, `cloak_l1`, `cloak_l2` | `spine_03` | `_01`..`_04` each (4 segments) |
| hood | `hood_c` | `neck_01` | `_01`, `_02` |
| hair | `hair_fringe`, `hair_crown`, `hair_back` | `head` | `_01`, `_02` |

- **Weights:**
  - Cape verts are weighted to the cloak columns (`mb.weight_to_chains`), with only 35 % upper-arm influence so the cloak does not ride the arm.
  - Hood verts near the hood bag are 80 % on `hood_c`.
  - Hair verts within 6 cm of a hair chain are up to 45 % on it; the rest stays on `head`.
- **Material roles:** `EliasLook._convert_materials` takes the role from the material-name prefix. `Body`, `Hair` and `Cape` therefore all fall into the CLOTH shader today. Please map them as follows:
  - `Body`: cel with the skin ramp on face and hands. Either keep it as one template, or tell DRAW to split face and hands into a `skin_` surface.
  - `Hair`: no ink hull and no tear.
  - `Cape`: cloth, single-sided (the backfaces are real geometry).
  - A working reference is already on DRAW's side: `DrawnLook.apply_bc(meshes)` in `scripts/actors/drawn/drawn_look.gd`. It maps the three roles onto `drawn_cel` with tuned bands (warm skin ramp on `Body`) and is what the DRAW match sheets use (`cast_capture ... look=bc`). Copy its numbers or call it.
  - c4 additions (DRAW files): `drawn_cel.gdshaderinc` gained `paint_mip_bias` (Body uses -1.5 so the face marks survive at the 30 px head; without it the face mips to a blank peach oval), and the cape rim is down to 0.30 x boost with `rim_width 0.12` (the old 1.3 put cyan specks along the cloak edges).
  - Staff: `DrawnStaff.make()` (`scripts/actors/drawn/drawn_staff.gd`) is a gnarled crook staff in the same local frame as `Fx.make_staff()`. `StaffGrip.close_fist` (default on) curls the right fingers and puts the shaft at the wrist end of the hand bone. If FIX wants the in-game staff to match the target, swap `Fx.make_staff()` for `DrawnStaff.make()` where Elias is equipped.
  - Measured on the DRAW sheet with `look=bc`: lit skin is 229/163/118 against the target's 224/152/104, the cloak median is 57/65/89 against 60/67/89, and the tunic is 149/60/43 against 144/63/39. The albedo is pre-compensated for that ramp; a brighter shader will wash the face out again.
- **Import:** `elias_bc.glb.import` now carries the same `BoneMap` (skeleton retarget) subresource as `elias/elias_modular.glb.import`, so the shared animation library drives it. Without it, the arms ignored the clips.
- **Known shader issue:** under the current CLOTH shader, the shadow side of the red tunic turns tan/beige (visible at 90° in the DRAW ortho sheet). With `raw=1` (StandardMaterial) it stays red, so the cause is in the shader's shadow tint, not the albedo. The albedo-only switch (§2) should fix it; please check the 90° view.
- **Not wired in:** the game still spawns `elias_modular.glb` and DRAW has not changed any FIX-owned spawn code. Swapping it in means one GLB path in the player setup, after the SpringBoneSimulator3D work (§3) reads `elias_bc_cloth.json`.

## 4. Capture and ortho

- DRAW's captures (`cast_capture.gd`, `drawn_compare.gd`) now judge at ortho `size = 9.0` m. That is the spec's §3.5 value: hero height / 0.19, about 120 px/m on 1080 lines.
- If FIX switches the game camera to ortho, please use the same value, or tell DRAW the final one, so the outline px widths in §1 stay correct.

## 5. Not requested (DRAW-owned, done on DRAW's side)

Body, Hair and Cape templates; painted albedo; face paint in UV space; Mira's face, belt and skirt; and the `drawn_outline` COLOR encoding in the GLBs.
