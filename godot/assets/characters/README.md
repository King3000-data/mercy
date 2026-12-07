# Characters: ready to use (Agent ARTIST)

Status: **usable now, still being improved.** File names and paths are final. Re-exports will overwrite in place.

| Char | Model | Height | Tris (LOD0) | Portraits |
| --- | --- | --- | --- | --- |
| elias | `elias/elias.glb` | 1.738 m | 57,989 | `elias/portraits/*.png` (+`mobile/`) |
| tomas | `tomas/tomas.glb` | 1.796 m | 31,320 | `tomas/portraits/*.png` (+`mobile/`) |
| mira | `mira/mira.glb` | 1.311 m | 27,806 | `mira/portraits/*.png` (+`mobile/`) |
| anselm | `anselm/anselm.glb` | 1.64 m | 35,358 | `anselm/portraits/*.png` (+`mobile/`) |

Count Ruggero is **paused** while the antagonist is redesigned.

## Drop into a scene

The `.glb.import` files are included next to each GLB. Each one has a `BoneMap` that maps the model to `SkeletonProfileHumanoid` and creates a unique skeleton `%GeneralSkeleton`. Godot also generates LODs on import.

```gdscript
var ch: Node3D = preload("res://assets/characters/elias/elias.glb").instantiate()
add_child(ch)
var ap := AnimationPlayer.new()
ch.add_child(ap)
ap.root_node = ap.get_path_to(ch)
ap.add_animation_library("", preload("res://assets/characters/anims/ual_humanoid.res"))
ap.play("Walk")   # also: Idle, Jog_Fwd, Sprint, Sword_Attack, Sword_Idle, Roll, Jump_Start/Loop/Land,
                  # Crouch_Idle, Crouch_Fwd, Hit_Chest, Hit_Head, Death01, Interact, PickUp_Table, Push,
                  # Sitting_Idle, Idle_Talking, Idle_Torch, Fixing_Kneeling, Spell_Simple_*, Punch_*, Walk_Formal
```

About the animations:

- `anims/ual_humanoid.res` holds the 29 Quaternius UAL clips (CC0), already retargeted to humanoid bone names. The tracks are `%GeneralSkeleton:<HumanoidBone>`.
- It works on all four characters. This was verified in Godot 4.7.2: every character loads with 53 bones and every clip moves the skeleton.
- Retarget screenshots: `godot/blender/renders/<char>_godot_retarget.png`.
- The project's own `ual/anims.glb` import has **no BoneMap**: it keeps raw UE names and is not humanoid-retargeted. Use `ual_humanoid.res` with these characters, or add the BoneMap to that import (`godot/blender/tools/godot_bonemap.py ... --anim`).

## Elias: equipment and moral state (new)

`elias/elias_modular.glb` holds every equipment and moral-state part on one skeleton, plus 4 weapon sockets. Drive it like this:

```gdscript
var elias := preload("res://assets/characters/elias/elias_modular.glb").instantiate()
add_child(elias)
var look := EliasLook.new()          # assets/characters/elias/elias_look.gd
elias.add_child(look)
look.armour = EliasLook.Armour.MAIL  # NONE / GAMBESON / MAIL; also coif, over, hood, gloves, boots, sword_belt
look.morality = -0.6                 # -1 dark ... +1 light; penitent = true; scars = 1.0
look.attach_weapon(sword, "hand_R")  # hand_R, hand_L, back, hip_L  (weapon: grip at origin, blade +Y)
```

`elias/elias.glb` is the default light-path subset, with the same names, morphs and sockets. Details are in `godot/docs/art-pipeline.md` under "Elias: modular equipment and moral appearance".

## Cloth (capes, robes): NOT YET IN THE GLBs

> Status: the bone and weight code is written but not exported yet, because the rebuild timed out with the host overloaded. The current GLBs have no `cloak_*`/`robe_*` bones and no `_cloth.json`. `MercyCloth` warns and does nothing until they land.

Each character with a cloak, mantle or long robe has `cloak_*` / `robe_*` bones and `<c>/<c>_cloth.json`. Add `MercyCloth` (`assets/characters/mercy_cloth.gd`) with `json_path` set, and a SpringBoneSimulator3D with torso and leg capsules is built for you. Bone names are listed in `godot/docs/art-pipeline.md` under "Cloth bones".

## Materials

Every material slot is role-prefixed: `skin_ hair_ cape_ cloth_ leather_ metal_` + `<char>_<part>`. Hair, brows, lashes and eyes use alpha-scissor. Textures are embedded PNGs. See `godot/docs/art-pipeline.md`.

## Portraits

Each character has six expressions: neutral, grief, anger, fear, resolve, prayer. They are 1024² transparent PNGs, with 512² copies in `portraits/mobile/`. All use a three-quarter view with a warm candle key and cool rim light.

## Known issues (being fixed)

- The GLBs are 16–24 MB each, because the textures are uncompressed PNGs (skin and cloak at 2048). Godot compresses them on import (VRAM), so this is fine at runtime.
- Neckline edges are jagged on Tomas and Mira, and Mira's blue is too saturated.
- Anselm's mantle shows a few dark patches on the back, and his tonsure is barely visible.
- Hair cards look slightly helmet-like.
- Cloaks are skinned, with no cloth simulation. The legs can intersect the cloak hem in sprint and roll.
