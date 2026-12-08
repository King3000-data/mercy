# Elias BC head source (DRAW)

Build input for `blender/scripts/build_elias_bc.py`, kept here so the BC Elias build can be reproduced from the repo.

- `head_hybrid.blend`: the hand-built face plus the sculpted hair shell, with eye-centre origin, in metres. `build_elias_bc.py` reads it by default.
- `skin_albedo.png`, `hair_albedo.png`: the painted albedo-only head textures. The body build reads them from this folder.
- `build_head.py`: Blender script that writes `head_hybrid.blend` and `head_geo.npz`.
  Run it with: `blender -b --factory-startup --python build_head.py -- 2600`
- `paint_head.py`: writes the two PNGs from `head_geo.npz` and `masks.npz`, and samples the colours from `docs/character-bible/elias/model_target_approved.png`.
  Run it with: `py -3.12 paint_head.py` (needs numpy and opencv).
- `guide_front.npz`: the frontalised hair-silhouette guide. It was fitted from a Tencent Hunyuan3D image-to-3D mesh of the approved target (credited in `godot/CREDITS.md`). It is used only as a shape guide, and no Hunyuan3D mesh ships as-is.

`.gdignore` keeps Godot from importing anything in this folder.
