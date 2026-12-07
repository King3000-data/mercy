"""Generate Godot resources for the MERCY texture packs.

    py godot/blender/environment/scripts/make_godot_materials.py

For every surface in godot/assets/textures/<pack>/<surface>/ it writes:
  <surface>.tres            ORMMaterial3D (UV-mapped; kit meshes are UV'd 1 UV = 1 m,
                            so uv1_scale = 1 / tile_m keeps one texel density everywhere)
  <surface>_triplanar.tres  same, world triplanar (terrain, walls without good UVs)
                            - only for stone / brick / plaster / ground / wood
  foliage cards  -> StandardMaterial3D alpha-scissor, double-sided, backlit (transmission-like rim via backlight)
  fire / smoke   -> unshaded particle billboard materials with 8x8 flipbook settings
  decals         -> nothing (Decal nodes take textures directly; see texture-packs.md)
and a .import sidecar for every texture so Godot imports them correctly on first run:
  albedo  : VRAM compressed, mipmaps, sRGB
  normal  : VRAM compressed, normal-map mode (RGTC/BC5 on desktop), mipmaps
  orm     : VRAM compressed, linear, mipmaps
  cards   : VRAM compressed, mipmaps, alpha border fix
Size tiers (2k / 1k mobile / 512 low): sources are 2k (hero) or 1k; mobile/low builds set
process/size_limit through the per-feature export preset override documented in texture-packs.md.
"""
import json, os, glob

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures")


def res(path):
    return "res://" + os.path.relpath(path, ROOT).replace("\\", "/")


def import_file(path, kind):
    """Write a Godot 4 texture .import sidecar (Godot fills in uid/dest on first import).
    Never overwrite an existing sidecar: that would drop Godot's uid/dest and force a reimport."""
    if os.path.exists(path + ".import"):
        return
    normal = kind == "normal"
    params = {
        "compress/mode": 2,                      # VRAM compressed
        "compress/high_quality": "false",
        "compress/lossy_quality": 0.7,
        "compress/hdr_compression": 1,
        "compress/normal_map": 1 if normal else 2,   # 1 = enable, 2 = disabled
        "compress/channel_pack": 0,
        "mipmaps/generate": "true",
        "mipmaps/limit": -1,
        "roughness/mode": 0,
        "roughness/src_normal": '""',
        "process/fix_alpha_border": "true",
        "process/premult_alpha": "false",
        "process/normal_map_invert_y": "false",   # sources are OpenGL (+Y) already
        "process/hdr_as_srgb": "false",
        "process/hdr_clamp_exposure": "false",
        "process/size_limit": 0,
        "detect_3d/compress_to": 0,
    }
    lines = ["[remap]", "", 'importer="texture"', 'type="CompressedTexture2D"',
             'metadata={', '"vram_texture": true', '}', "", "[deps]", "", f'source_file="{res(path)}"', "", "[params]", ""]
    lines += [f"{k}={v}" for k, v in params.items()]
    open(path + ".import", "w", newline="\n").write("\n".join(lines) + "\n")


def tres(path, typ, ext, props):
    hdr = f'[gd_resource type="{typ}" load_steps={len(ext) + 1} format=3]\n\n'
    body = ""
    for i, (t, p) in enumerate(ext, 1):
        body += f'[ext_resource type="{t}" path="{p}" id="{i}"]\n'
    body += "\n[resource]\n"
    body += f'resource_name = "{os.path.splitext(os.path.basename(path))[0]}"\n'
    for k, v in props.items():
        body += f"{k} = {v}\n"
    open(path, "w", newline="\n").write(hdr + body)


def v3(s):
    return f"Vector3({s}, {s}, {s})"


TRIPLANAR_PACKS = {"stone_masonry", "brick_terracotta", "plaster_fresco", "ground", "wood"}


def main():
    count = 0
    for d in sorted(glob.glob(os.path.join(TEX, "*", "*"))):
        if not os.path.isdir(d):
            continue
        pack, name = os.path.basename(os.path.dirname(d)), os.path.basename(d)
        meta = json.load(open(os.path.join(d, "source.json")))
        files = {k: os.path.join(d, f"{name}_{k}") for k in ("albedo.jpg", "albedo.png", "normal.jpg", "orm.jpg", "emit.png")}
        have = {k: p for k, p in files.items() if os.path.exists(p)}
        for k, p in have.items():
            import_file(p, k.split(".")[0])
        if pack == "decals":
            continue
        tile = meta.get("tile_m", 2.0)
        if pack in ("grass_foliage",):
            ext = [("Texture2D", res(have["albedo.png"]))]
            props = {
                "transparency": 2,             # alpha scissor (cheap, no sorting, works on mobile)
                "alpha_scissor_threshold": 0.4,
                "alpha_antialiasing_mode": 1,  # alpha-to-coverage where MSAA is on
                "cull_mode": 2,
                "albedo_texture": 'ExtResource("1")',
                "roughness": 0.75,
                "backlight_enabled": "true",
                "backlight": "Color(0.28, 0.33, 0.16, 1)",
                "texture_filter": 3,
            }
            if "normal.jpg" in have:
                ext.append(("Texture2D", res(have["normal.jpg"])))
                props.update({"normal_enabled": "true", "normal_scale": 0.6, "normal_texture": 'ExtResource("2")'})
            tres(os.path.join(d, f"{name}.tres"), "StandardMaterial3D", ext, props)
            count += 1
            continue
        if pack == "fire_smoke":
            if name == "char_ember":
                continue
            src = have.get("albedo.png")
            additive = name in ("fire_flipbook", "embers_sheet")
            hf = 8 if "flipbook" in name else 4
            tres(os.path.join(d, f"{name}.tres"), "StandardMaterial3D", [("Texture2D", res(src))], {
                "transparency": 1,
                "blend_mode": 1 if additive else 0,
                "shading_mode": 0,
                "vertex_color_use_as_albedo": "true",
                "albedo_texture": 'ExtResource("1")',
                "billboard_mode": 3,
                "billboard_keep_scale": "true",
                "particles_anim_h_frames": hf,
                "particles_anim_v_frames": hf,
                "particles_anim_loop": "true",
                "disable_receive_shadows": "true",
            })
            count += 1
            continue
        alb = have.get("albedo.jpg") or have.get("albedo.png")
        ext = [("Texture2D", res(alb))]
        props = {"albedo_texture": 'ExtResource("1")', "uv1_scale": v3(round(1.0 / tile, 4)), "texture_filter": 3}
        if "normal.jpg" in have:
            ext.append(("Texture2D", res(have["normal.jpg"])))
            props.update({"normal_enabled": "true", "normal_texture": f'ExtResource("{len(ext)}")'})
        if "orm.jpg" in have:
            ext.append(("Texture2D", res(have["orm.jpg"])))
            props.update({"orm_texture": f'ExtResource("{len(ext)}")'})
        emit = have.get("emit.png")
        if emit:
            ext.append(("Texture2D", res(emit)))
            props.update({"emission_enabled": "true", "emission": "Color(1, 0.36, 0.08, 1)", "emission_energy_multiplier": 3.0,
                          "emission_operator": 1,  # MULTIPLY: colour x mask (ADD would make the whole surface glow)
                          "emission_texture": f'ExtResource("{len(ext)}")'})
        if pack in ("metal", "sacred") and name in ("gold_leaf", "gilt", "bronze"):
            props.update({"metallic_specular": 0.5})
        tres(os.path.join(d, f"{name}.tres"), "ORMMaterial3D", ext, props)
        count += 1
        if pack in TRIPLANAR_PACKS:
            p2 = dict(props)
            p2.update({"uv1_triplanar": "true", "uv1_world_triplanar": "true", "uv1_triplanar_sharpness": 4.0})
            tres(os.path.join(d, f"{name}_triplanar.tres"), "ORMMaterial3D", ext, p2)
            count += 1
    print("materials written:", count)


if __name__ == "__main__":
    main()
