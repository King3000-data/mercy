# DRAW → FIX handoff (character look and physics)

From: DRAW (character art). To: FIX (owns `scripts/actors/style_figure.gd`, `shaders/style/*`, `slice_level.gd`, `enemy.gd`, `church_level.gd` and shared physics). Routed by Jared.
Spec: `docs/bc-style-research.md`, the BC research spec. DRAW will not edit any file listed here; each item is a request.
Status 2026-12-08: requests only. Nothing in this file is applied yet.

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

DRAW will ship, per character, the chain bones and `<char>_cloth.json` with `kind` per chain. Elias's chains will come with the rebuilt body and costume mesh (cape ×5 columns × 5 segments, hood ×3, hair ×6 clumps × 3). Mira's json already exists.

## 4. Capture and ortho

- DRAW's captures (`cast_capture.gd`, `drawn_compare.gd`) now judge at ortho `size = 9.0` m. That is the spec's §3.5 value: hero height / 0.19, about 120 px/m on 1080 lines.
- If FIX switches the game camera to ortho, please use the same value, or tell DRAW the final one, so the outline px widths in §1 stay correct.

## 5. Not requested (DRAW-owned, done on DRAW's side)

Body, Hair and Cape templates; painted albedo; face paint in UV space; Mira's face, belt and skirt; and the `drawn_outline` COLOR encoding in the GLBs.
