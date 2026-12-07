"""Write Godot .import files that retarget a glb onto SkeletonProfileHumanoid.

Usage: python godot_bonemap.py <file.glb> <skeleton node path> [--anim]
Bone names: MPFB game_engine rig and Quaternius UAL share UE-style names (pelvis, spine_01.., thigh_l..),
so one table maps both. Writes/overwrites <file.glb>.import next to the glb (Godot fills the rest)."""
import sys, os

SIDES = {"l": "Left", "r": "Right"}
FINGERS = {"thumb": ("Thumb", ["Metacarpal", "Proximal", "Distal"]),
           "index": ("Index", ["Proximal", "Intermediate", "Distal"]),
           "middle": ("Middle", ["Proximal", "Intermediate", "Distal"]),
           "ring": ("Ring", ["Proximal", "Intermediate", "Distal"]),
           "pinky": ("Little", ["Proximal", "Intermediate", "Distal"])}


def table(root="Root", head="head"):
    m = {"Root": root, "Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03",
         "Neck": "neck_01", "Head": head}
    for s, S in SIDES.items():
        m.update({f"{S}Shoulder": f"clavicle_{s}", f"{S}UpperArm": f"upperarm_{s}", f"{S}LowerArm": f"lowerarm_{s}",
                  f"{S}Hand": f"hand_{s}", f"{S}UpperLeg": f"thigh_{s}", f"{S}LowerLeg": f"calf_{s}",
                  f"{S}Foot": f"foot_{s}", f"{S}Toes": f"ball_{s}"})
        for f, (F, segs) in FINGERS.items():
            for i, seg in enumerate(segs):
                m[f"{S}{F}{seg}"] = f"{f}_0{i + 1}_{s}"
    return m


def bonemap_object(m):
    parts = ['"resource_local_to_scene":false', '"resource_name":""',
             '"profile":Object(SkeletonProfileHumanoid,"resource_local_to_scene":false,"resource_name":"","script":null)']
    for k, v in m.items():
        parts.append(f'"bone_map/{k}":&"{v}"')
    parts.append('"script":null')
    return "Object(BoneMap," + ",".join(parts) + ")"


def write(glb, skel_path, anim=False, root="Root", head="head"):
    m = table(root, head)
    node = {
        '"retarget/bone_map"': bonemap_object(m),
        '"retarget/bone_renamer/rename_bones"': "true",
        '"retarget/bone_renamer/unique_node/make_unique"': "true",
        '"retarget/bone_renamer/unique_node/skeleton_name"': '"GeneralSkeleton"',
        '"retarget/rest_fixer/apply_node_transforms"': "true",
        '"retarget/rest_fixer/normalize_position_tracks"': "true",
        '"retarget/rest_fixer/overwrite_axis"': "true",
        '"retarget/rest_fixer/fix_silhouette/enable"': "true" if not anim else "false",
        '"retarget/remove_tracks/except_bone_transform"': "false",
        '"retarget/remove_tracks/unimportant_positions"': "true",
        '"retarget/remove_tracks/unmapped_bones"': "true",
    }
    sub = '{\n"nodes": {\n"PATH:' + skel_path + '": {\n' + ",\n".join(f"{k}: {v}" for k, v in node.items()) + "\n}\n}\n}"
    rel = os.path.basename(glb)
    txt = f"""[remap]

importer="scene"
importer_version=1
type="PackedScene"

[params]

nodes/root_type=""
nodes/root_name=""
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones={"true" if anim else "false"}
meshes/ensure_tangents=true
meshes/generate_lods=true
meshes/create_shadow_meshes=true
meshes/light_baking=1
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
materials/extract=0
_subresources={sub}
"""
    with open(glb + ".import", "w", newline="\n") as f:
        f.write(txt)
    print("wrote", glb + ".import")


if __name__ == "__main__":
    a = sys.argv[1:]
    anim = "--anim" in a
    a = [x for x in a if not x.startswith("--")]
    write(a[0], a[1], anim, root=("root" if anim else "Root"), head=("Head" if anim else "head"))
