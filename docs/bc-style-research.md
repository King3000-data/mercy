# Belmont's Curse look: research and MERCY implementation spec

Status: research and spec only. No game files, shaders or scenes were changed while writing this.
Date: 2026-12-08. Godot target: 4.7.2, Forward+ (desktop) and Mobile renderer, 60 fps on Intel Iris Xe.

**Copyright rule.** Everything below comes from public interviews, reviews, store pages, Nexus mod
*descriptions*, open-source mod code on GitHub (which documents the game's runtime objects; it contains no game
assets) and public promotional screenshots. No Belmont's Curse (BC) files were downloaded, extracted or opened.
Reference screenshots for internal study are kept outside the repo in
`%LOCALAPPDATA%/hermes/cache/scratch/bc_refs_research/`, with `sources.txt` alongside.

Each claim carries one of three labels:
- **VERIFIED**: a public source states it, and the citation is given.
- **STRONG INFERENCE**: it follows directly from public mod code or descriptions.
- **INFERRED**: it comes from studying the screenshots, or from reasoning.

---

## 1. Findings

### 1.1 Engine, render pipeline and camera
| # | Claim | Status | Source |
|---|---|---|---|
| F1 | BC is a Unity game, IL2CPP build. | VERIFIED | Digital Foundry: "it is a Unity game. So, it's limited to SMAA at best" (https://youtube.com/watch?v=se949-J_6iw). Mods require "BepInEx 6.0.0-be.788 (Unity IL2CPP x64)" (https://www.nexusmods.com/castlevaniabelmontscurse/mods/65). |
| F2 | It uses Unity's **URP** (Universal Render Pipeline), with **Cinemachine** cameras and `CinemachineConfiner2D` room bounds. | STRONG INFERENCE | Open-source ultrawide mod casts the active pipeline to `UniversalRenderPipelineAsset` and drives `CinemachineBrain` / `CinemachineConfiner2D` (https://github.com/moistman7/belmontscurse-ultrawide, `UwBehaviour.cs`). |
| F3 | The gameplay camera is **orthographic**. Each room authors a fixed **height**, and zoom comes from changing the ortho size. | STRONG INFERENCE | Ollie Atkinson's fix clamps the camera with `camera.orthographicSize` (half-height) and `aspect * orthographicSize` (half-width) (https://github.com/ollieatkinson/castlevania-belmonts-curse-ultrawide, `src/CameraPatches.cs`). Mod 170 says "the width authored for each fixed-height camera" (https://nexusmods.com/castlevaniabelmontscurse/mods/170). DF: "almost like orthographic like presentation... 3D graphics, but it looks suitably 2D" (DF link above). Unity's 2-D confiner only makes sense with ortho. The screenshots show verticals with no convergence. |
| F4 | Rooms frame for 16:9. Content outside the 16:9 area "the game never expected to be visible". Boss rooms have locked fight cameras and the camera zooms out a lot in some fights. | VERIFIED | https://nexusmods.com/castlevaniabelmontscurse/mods/21; RPG Site performance notes (https://www.rpgsite.net/feature/21548-castlevania-belmonts-curse-steam-deck-recommended-settings-full-game-rog-ally-fix-msi-claw-onexplayer-3). |
| F5 | Some cutscene camera pans, conversation zoom-ins, scripted walks and swinging cages update at **30 Hz** without interpolation. A mod exists to smooth them. | VERIFIED | https://www.nexusmods.com/castlevaniabelmontscurse/mods/13 (top-mods listing). |
| F6 | The PC video menu offers only window mode, resolution, V-Sync, an FPS cap, anti-aliasing (Disabled / **FXAA / SMAA**; a hidden TAA enum exists) and brightness. There are **no quality presets** and no shadow or effects options. | VERIFIED | https://allthings.how/castlevania-belmont-s-curse-settings-explained/ ; https://en.namu.wiki/w/Castlevania:%20Belmont's%20Curse ; TAA enum: `AntiAliasing.cs` in the moistman7 repo. |
| F7 | Performance targets: 60 fps on PS5, Xbox and PC, and 30 fps on Switch 1 (60 on Switch 2 via backward-compat headroom). Minimum GPU is a GTX 1650. Steam Deck manages 45-60 fps. Zoomed-out combat is the heaviest case. Switch 2 runs at a "very low internal resolution". | VERIFIED | Konami product page (https://www.konami.com/games/castlevania/belmonts_curse); Konami spec FAQ (https://us-support.konami.com/hc/en-us/articles/44225541248279); DF (above); RPG Site (above). |

### 1.2 Characters
| # | Claim | Status | Source |
|---|---|---|---|
| F8 | Characters are **real-time polygonal 3D models** that are painted to read as hand-drawn. | VERIFIED | VGC: "polygonal characters and locations but designs them in a way that makes them look hand-drawn" (https://www.videogameschronicle.com/review/castlevania-belmonts-curse-review/). RPS: "painted-over 3D models for Rose and her foes against 2.5D levels... impressive baked lighting" (https://www.rockpapershotgun.com/castlevania-belmonts-curse-proves-dead-cells-developer-were-the-right-fit-for-a-revival-in-this-blessing-for-the-belmonts). Creative Bloq: "this is actually a 2.5D game, though the painterly shaders make it feel as if you aren't looking at any 3D models" (https://www.creativebloq.com/reviews/castlevania-belmonts-curse-review-a-new-adventure-with-a-new-generation-of-belmont-in-the-shadow-of-modern-metroidvanias). |
| F9 | Mesh budget is **modest**. One custom hand-rigged replacement character ships at 8,703 vertices on a 156-bone rig, with hair and dress that respond to movement. | VERIFIED (for that modded model) | https://www.nexusmods.com/castlevaniabelmontscurse/mods/97. *Caveat:* that is a modder's port of the Carmilla model, not an official stat for Rose. |
| F10 | Material authoring is **base colour (albedo) only**. "Only base-color artwork and factors are transferred. Normal maps, metallic/roughness, emissive, shader graphs... cloth physics are not transferred... the game uses its own shading." There are only three material templates: **Body, Hair, Cape**. | VERIFIED | Outfit Pack Creator article, https://www.nexusmods.com/castlevaniabelmontscurse/articles/5 |
| F11 | Character texture names follow the pattern `MC_Skin_<Outfit>_<Part>_Texture_BaseColor` (e.g. `..._Hair_Texture_BaseColor`). Reskins are **pure albedo swaps** with Body, Hair and Cape parts, and a separate texture for UI portraits. | VERIFIED | https://nexusmods.com/castlevaniabelmontscurse/mods/55 ; https://nexusmods.com/castlevaniabelmontscurse/mods/83 |
| F12 | The game's material templates **do not honour glTF double-sided**, so thin cloth has real back faces. Skinning uses **4 bone influences**, with bone names like `UpperArm_L`, `LowerArm_L`, `Hand_L`. | VERIFIED | articles/5 (above) |
| F13 | Body proportions are adjusted by **bone scale** (head, feet, pelvis) in mods, and the base rig supports per-bone scale. | VERIFIED (modding) | https://www.nexusmods.com/castlevaniabelmontscurse/mods/31 , /mods/10 |
| F14 | Cape and ponytail move with a "**cutout-animation feel**". The camera "is often further away than I would like". | VERIFIED | Creative Bloq review (above) |
| F15 | Dialogue uses **2-D portraits**, the "talk sprite", separate from the 3-D model. | VERIFIED | Creative Bloq review; Nexus 83 ("UI portrait overrides"); YouTube review https://youtu.be/jKMrUepnqBs |
| F16 | At gameplay scale, Rose is **9-16 % of frame height** (about 100-170 px at 1080p). Her shading has 2 values: lit and shadow, with almost no visible mid band. There is **no heavy black hull outline** on the silhouette. Edges are thin, dark and painted, and the shape reads by **hue and value contrast** against the room. Hair takes the warmest, brightest value. The cape is a large flat teal plane, her strongest colour block. Proportions are about 7 heads, natural rather than chibi or stretched. | INFERRED | bc_steam_02/06/07 crops |
| F17 | The **cutting colour** is reserved for the player and enemies. Rose's teal and orange read against mono-hue rooms (green, red, amber, umber). Enemies use saturated reds or complementary colours. | INFERRED, consistent with VERIFIED intent | Lead designer Bordier: vivid colours were chosen for combat readability (https://darylbaxter.com/posts/castlevania-belmonts-curse-impressions-interview/). |

### 1.3 World, lighting and post
| # | Claim | Status | Source |
|---|---|---|---|
| F18 | Levels are 2.5D painted parallax layers. Reviewers describe "stunning parallax background", "a parallax-layered painting", "bats flitter in the foreground", "impressive baked lighting" and watercolour skies. | VERIFIED | RPS (above); Nintendo Life (https://www.nintendolife.com/reviews/nintendo-switch/castlevania-belmonts-curse); Pure Nintendo (https://purenintendo.com/review-castlevania-belmonts-curse-nintendo-switch/) |
| F19 | **Fullscreen light-shaft quads** are drawn for doors and similar, built from `camera.aspect`. **Planar reflections** hook `beginCameraRendering`. Both are real systems. | STRONG INFERENCE | moistman7 repo `UwBehaviour.cs` comments: "door light shafts build a 'fullscreen' quad from camera.aspect"; "(fullscreen light quads, planar reflections)". Reflections are also visible in bc_steam_04. |
| F20 | A **concealment** system cuts a noisy, rounded radius through foreground occluders around the player. It has screen-space and world-space radius modes and a "gamepath Z" (the action-plane depth). | STRONG INFERENCE | moistman7 `UwBehaviour.cs` dumps `ConcealmentController` (`screenSpaceRadius`, `worldSpaceRadius`, `roundness`, `noiseScale`, `gamepathZPosition`) and `McConcealmentSystem._Concealment_MCPosition`. |
| F21 | The world uses real-time lights too. The URP additional-lights mode, limits and light list are dumped per room. | STRONG INFERENCE | Same file, `DumpLights()`. |
| F22 | Each room has **one dominant key hue**: green, crimson, amber, umber or violet. The **foreground is crushed to near-black silhouettes** framing the bottom and edges. The background is lighter, lower in contrast and tinted toward the key. The action plane holds the full value range. | INFERRED | All nine Steam screenshots |
| F23 | Fire, blood and magic are **flat 2-D painted shapes** (ribbons, licks, splats) with additive glow, not volumetric simulations. | INFERRED | bc_steam_05 / 08 / 09 |
| F24 | Art direction: "hand-drawn" look compared to **Wind Waker**. Colourful but spooky, with Italian-horror reds. Dracula's Curse's colourful graphics were a reference. Cinematography was inspired by the Netflix anime. Art directors were Abel Oroz and Dyn Mordache. Environments used a **modular 3-D kit** (castle towers). | VERIFIED | Daryl Baxter (above); PC Gamer (https://www.pcgamer.com/movies-tv/castlevania-belmonts-curse-isnt-technically-connected-to-the-netflix-anime-but-its-cinematography-was-inspired-by-the-show/); Matthieu Laude ArtStation (https://matou.artstation.com/projects/1LLRVL) |
| F25 | Lineage: Dead Cells **pre-rendered** 3-D (3ds Max) to small unanti-aliased sprites, each with a normal map lit by a simple toon shader. BC renders 3-D **live** instead. | VERIFIED (Dead Cells) | https://pixor.art/learn/dead-cells-3d-pipeline/ (summarising Vasseur's 2018 Game Developer deep dive) |

### 1.4 Still unknown (no public source found)
- The exact cel band count or ramp texture, outline method (inverted hull or post), rim-light source, face rig (painted swap or bones), hair construction, Rose's polycount, texel density and animation frame rate.
- No GDC or Unite talk, 80.lv feature or Digital Foundry deep dive exists as of 2026-12-08. The Triple-i dev interview (youtube.com/watch?v=Ry55L_r_bto) covers setting and design, not rendering.
- The art book ships only inside the Midnight Edition (over 100 pieces of concept art; https://castlevania.fandom.com/wiki/Castlevania:_Belmont%27s_Curse), so it was not consulted.
- **Jared's notes:** the orthographic camera, Unity, SMAA/FXAA, planar reflections and screen-space shafts are now VERIFIED or STRONG INFERENCE. "Unity 2022" stays **unverified**: no public source names the editor version.

---

## 2. Gap analysis: MERCY now vs BC

What MERCY already has:
- `drawn_cel.gdshaderinc`: painted albedo, 3 bands, `mercy_shadow_tint`, a directional rim.
- `drawn_outline.gdshader`: a pixel-width inverted hull.
- `drawn_drape.gdshaderinc`: procedural cloak folds and sway.
- `bc_grade.gdshader`: depth-grouped value and key-hue grade.
- `MoodDirector`: layered mood blending.
- `painted_backdrop.gdshader`: the sky.
- `side_on_frame.gd`: an ortho flag that is **off by default**.
- `anim_layer.gd`: spring lag on the head and arms.
- SMAA is on (`screen_space_aa=2`).

| Area | BC | MERCY now | Gap / action |
|---|---|---|---|
| Projection | Ortho, fixed height per room (F3) | Perspective, 38° FOV, ortho behind `--ortho` | **Make ortho the default** for gameplay and keep perspective for the hand-authored town vista only if A/B testing proves it better. Ortho removes the "3D diorama" wobble that makes scenes look "weird". |
| Character scale | 9-16 % of frame height (F16); reviewers found it too far | Elias about 25-27 % | Settle on **about 18-20 %**: closer than BC (fixes its main criticism) but with enough room for combat. Record this in `side_on_frame.gd`. |
| Shading bands | Reads as 2 values (F16) | 3 bands; the mid band is often visible on skin and cloth | Default to **2 bands** (lit and shadow) and keep the mid band only for skin's soft terminator. A third value is noise at 150-250 px tall. |
| Shading source | Albedo carries folds and form; "game uses its own shading", albedo only (F10) | Same philosophy (painted albedo via `paint_elias.py`) | Aligned. Keep the albedo-only contract: **no normal maps, no roughness, no specular** on characters. |
| Outline | No heavy hull; thin painted edges (F16) | 3.0-3.6 px hull on everything | **Reduce the hull to 1.2-1.8 px** at gameplay scale, and use it on the silhouette only (cloak and body). Keep painted ink for interior lines. A thick hull at small scale is the main cause of the "cartoon sticker" look. |
| Rim | Coloured edge light consistent with the room key | Directional fresnel rim from a global colour | Aligned. Tie `rim_dir` to the **screen position of the room's key light** (from `MoodDirector`) rather than a fixed (0.85, 0.35), so the rim faces the fire or window. |
| Material templates | Body / Hair / Cape only (F10) | Many per-part meshes and materials | Merge to **3 materials per character**: body (skin and clothes atlas), hair, cape/cloak (two-sided). This saves draw calls and keeps the look consistent. |
| Double-sided | Real back faces (F12) | `drawn_cel_2s` with `cull_disabled` | Fine. For the outline, use a solidify-style hull on the cape only. |
| Secondary motion | Bone chains, "cutout feel" (F9, F14) | Procedural drape in the shader plus head and arm springs; no cloth bones | Add **SpringBoneSimulator3D** chains (cloak 3×4, hood 1×2, hair 1-2×3, belt pouch 1×2). Optionally quantise the chain output to 12-15 Hz for the cutout feel. |
| Animation timing | Fluid 60 fps gameplay; scripted bits at 30 Hz were a *bug* (F5) | Retarget bakes at 30 fps | Interpolate everything at render rate. Stepping is a stylistic choice only, for cloth and hair (see §3.6). Do not copy BC's 30 Hz cutscene stutter. |
| Portraits | 2-D talk sprites (F15) | `portrait_studio.gd` 2-D portraits | Aligned. |
| Grade and depth values | Mono-hue key, black foreground, hazy background (F22) | `bc_grade` does exactly this | Aligned. Tune: push the foreground to **near-black** (`fg_range_v` 0.02-0.10) and keep the player's chroma (`keep_mid` ≥ 0.9). |
| Foreground cut-away | Concealment radius around the player (F20) | `occluder_fade.gd` (fade) | Upgrade to a **noisy circular dither cut** around the player in screen space, so foreground pieces can be dense. |
| Light shafts | Fullscreen additive quads (F19) | Not found as a system | Add a cheap shaft quad (spec §4.4). |
| Reflections | Planar (F19) | None | Add a planar reflection for water, blood and wet stone (spec §4.5), used in only a few rooms. |
| AA | FXAA / SMAA, no TAA by default | SMAA | Aligned. Offer FXAA on the low preset. |
| Quality options | None exposed | 4 presets | MERCY is ahead; keep the presets. |

---

## 3. Character implementation spec (Godot 4.7)

### 3.1 Modelling (Blender, free)
1. **Faithful to the bible.** Start from the approved chart (`docs/character-bible/<name>/`). For Elias this is `model_target_approved.png`. Block out over front and side image planes. Proportions follow the chart exactly: about 7 heads for 16-year-old Elias. Mira keeps child proportions. Never stretch limbs or shrink heads.
2. **Budget.** A hero is 8-12 k vertices *total* (BC's Carmilla is 8.7 k, F9). Enemies are 3-8 k and bosses 15-25 k. Put polygons into the **silhouette**: cape edge, hair clumps, collar, boots. Flat interior areas get few.
3. **Topology.** Use quads with edge loops at the joints (3 loops at the elbow and knee, 2 at the wrist and ankle). Use real geometry for folds only where they change the **outline**: cloak hem, hood rim, sleeve cuffs. Interior folds are painted.
4. **Hair: sculpted solid clumps, not cards.** Use 6-15 chunky shells with a closed back face, carrying one painted gradient plus ink strand strokes. Cards create noisy silhouettes and the outline worms already found in `drawn-style-bible.md` §1. Ponytails and braids are a solid tube on a bone chain.
5. **Face.** Give it simple form geometry: brow ridge, nose wedge, cheek planes, at about 500-900 vertices. Eyes, brows and mouth are **painted onto the face texture**, with expression swaps as texture variants. This is MERCY's existing `EXPRESSIONS` approach and it should stay. At 150-250 px tall a face is about 15-25 px wide, so geometry eyes are wasted.
6. **Cloak and cape.** Use a single-layer sheet with solidify thickness of 4-8 mm (real back faces, F12). The cape is the **largest flat colour block** on the figure (F16): Elias's woad blue.
7. **Weights.** Use at most 4 influences per vertex (F12). Normalise the weights and limit them in Blender before exporting.
8. **Export.** glTF 2.0 with one Skeleton3D. Give mesh parts names matching the three materials: `*_body`, `*_hair`, `*_cape`.

### 3.2 Texture painting (free tools)
- **Source of truth.** Keep MERCY's scripted painter (`paint_elias.py` pattern, 3-D-space brush marks). It is reproducible, and it is the bible rule "fix the painter, not the PNG".
- **Hand-paint pass (optional, free).** Use Blender Texture Paint for projection painting straight onto the model from the chart's camera views, which is the fastest way to match the drawing, or Krita for 2-D cleanup of the UV layout. ArmorPaint's prebuilt binaries are paid, but it is **free if you build it from source** (zlib licence); you don't need it. If a hand pass is used, save it as a *layer the painter composites*, so the script stays the source.
- **Resolution and texel density.** Use a 1024² atlas for body and clothes, 512² for hair and 512-1024² for the cape. Ship at 2048 only for close-up cutscene variants. The target is about 2 texels per screen pixel at gameplay scale: the figure is about 250 px tall at 1080p and about 1.7 m tall, so 1024 across about 1.7 m of unwrapped body is plenty. Turn mipmaps and anisotropic filtering on.
- **What the albedo carries** (BC "painted-over", F8/F10):
  - a flat local colour;
  - **painted form shadow** on the fixed parts: under the chin, under the collar, the inner arm, between the legs, fold valleys;
  - ink lines on hems and folds (as `drawn-style-bible.md` §2);
  - a **light edge** painted on the upper and left planes;
  - a dry-brush texture of 3-8 %.

  Value contrast lives in the texture. The light only switches between lit and shadow.
- **Colour.** Each character gets one hero hue, about 30 % of the silhouette area (Elias's woad cape). Skin and hair are the warmest, brightest values (F16). Keep everything else moderate in saturation so mood-key rooms can't swallow the figure.

### 3.3 Shader (outline of changes to `drawn_cel.gdshaderinc`)
```glsl
// MODE: 2-band default; mid band only where band_mid_amount > 0 (skin)
uniform float band_mid_amount : hint_range(0,1) = 0.0;   // 0 = lit/shadow only
uniform float band_lit = 0.30;                            // NdotL threshold
uniform float band_soft = 0.03;                           // brush-soft, never smooth
uniform sampler2D band_noise : repeat_enable;             // tiny brush noise on the terminator
global uniform vec2  mercy_key_screen_dir;                 // from MoodDirector: key light's 2-D screen direction
global uniform vec4  mercy_rim_color; global uniform float mercy_rim_strength;

vec3 drawn_band(vec3 n, vec3 l, float atten, vec3 light_col, vec2 uv) {
    float ndl = dot(n, l) + (texture(band_noise, uv * 8.0).r - 0.5) * 0.12; // broken edge
    float lv  = min(ndl, atten * 2.0 - 1.0);
    float lit = smoothstep(band_lit - band_soft, band_lit + band_soft, lv);
    vec3 sh   = mercy_shadow_tint.rgb * shadow_value * 2.2;          // coloured, never grey
    vec3 md   = mix(sh, vec3(mid_value), band_mid_amount * smoothstep(-0.2, band_lit, lv));
    return light_col / PI * mix(md, vec3(lit_boost), lit);
}
// Rim: side = dot(n_view.xy, mercy_key_screen_dir) -> rim only on edges facing the room's key light.
// Only ONE directional light runs the bands (the key). Fill/ambient is a flat AMBIENT_LIGHT term
// tinted by MoodDirector; point lights (torches) add only to the LIT band (step(), no gradient).
```
- **Outline.** Keep the `drawn_outline.gdshader` hull, but set `width_px` to **1.4** for body and cape and **1.0** for small parts, with `ink` set to a darkened version of the *room key shadow colour* rather than one fixed `#120d12`. That way lines sit inside the palette, as in BC. Drop the hull on hair; paint its edge. In ortho, `px_world` simplifies to `cam.size / viewport_h` (constant per frame), so pass it in as a global (`mercy_px_world`) instead of the current depth-based formula.
- **Emissive accents.** Use a small `emission_mask` channel (the albedo alpha or a second 256² mask) for relics, eyes of demons and holy light. It is boosted by glow.
- **Hit flash, curse, damage.** Add a `flash` uniform that lerps to white or the key-light colour for 2 frames. BC uses a curse-spread texture (Nexus 113); MERCY's equivalents are holy, smoke or demonic overlays, painted as masks.

### 3.4 Rig and spring bones
- **Base skeleton.** Keep the MakeHuman/Mixamo-compatible humanoid used by `retarget.gd`.
- **Add chains.** BC's 156 bones are mostly secondary (inferred from F9). MERCY's per-hero budget:
  | Chain | Bones | Notes |
  |---|---|---|
  | Cape/cloak | 3-5 columns × 4 | Anchor to the clavicles and spine2; the outer columns are stiffer |
  | Hood (lowered cowl) | 2 | |
  | Hair / ponytail / braid | 1-2 × 3-4 | |
  | Belt pouch, scabbard tip | 1-2 each | |
  | Skirt or tunic flaps | 4 × 2 | Only if the chart shows loose skirts |
  Total: about 70-90 bones. Fine on Iris Xe: skinning is a compute pre-pass in Godot 4.
- **Godot node.** Use `SpringBoneSimulator3D` (Godot ≥ 4.4) as a child of `Skeleton3D`, with one setting per chain. Starting values (tune per character):
  - `stiffness` 0.6 at the root, falling to 0.25 at the tip;
  - `drag` 0.4;
  - `gravity` 0.6;
  - `radius` 0.03;
  - collisions with `SpringBoneCollisionCapsule3D` on the thighs, pelvis and spine so the cape never clips the legs.
- **Drape.** Keep `drawn_drape` folds for the *shape* of heavy wool and turn its sway off (`drape_sway = 0`) once spring bones exist. Otherwise the two motions fight.
- **Cutout feel (F14), optional.** Run a tiny script after the simulator that samples the chain pose at **15 Hz** and holds it between samples, only on cape and hair, with gameplay at 60. This gives the 2-D "cut-out" snap without making the body look choppy. Add a toggle and judge it in motion before committing.
- **Facing flips.** On a left/right turn, **teleport-reset** the spring chains (mirror the current offsets) so the cape doesn't swing through the body. Test every action facing left and right in the export (release gate).

### 3.5 Camera (ortho)
- `Camera3D.projection = PROJECTION_ORTHOGONAL` and `keep_aspect = KEEP_HEIGHT`, which matches BC's fixed-height camera (F3).
- **Size.** Base it on character height: `size = hero_height / 0.19`. For Elias at about 1.70 m that is about **9.0 m** of visible height, so he is about 19 % of the frame.
  - Boss rooms: 11-14 m.
  - Tight interiors: 7.5 m.
  - Blend the size over 0.6-1.0 s with an ease.
- **Angle.** Horizontal, no tilt (the current rail logic). Use `v_offset` for composition: horizon about 35-40 % up.
- **Clip planes.** `near` 0.05 and `far` 600. Depth precision is linear in ortho, so keep the far plane tight per room (about 200) to help the depth-based grade.
- **Bounds.** Confine per room with a Rect2 (as `CinemachineConfiner2D`). Clamp with `half_w = size*0.5*aspect`, `half_h = size*0.5`.
- **Ultrawide.** Clamp the *logic* aspect to 16:9 and render full width (BC's own pitfall, F4). Dress 2-4 m past the 16:9 edge.
- **Shake.** Jitter `h_offset`/`v_offset` by at most 0.6 % of `size`, never rotation.
- **Depth without perspective.** Ortho kills parallax. Painted far layers therefore need **script-driven parallax**: offset each backdrop layer by `cam_delta * (1 - factor)` (§4.1).

### 3.6 Animation timing rules
1. Gameplay poses sample at render rate (60). **No stepped body animation.** BC's 30 Hz scripted motion was a bug that players patched (F5).
2. **Anticipation and follow-through.** Attacks follow the pattern 3-5 frame anticipation (at 60 fps), then a 1-2 frame strike, then a 10-20 frame recovery with a 4-8 frame hold on the extended pose. A whip or sword **smear** is a painted 2-D ribbon (additive or alpha card), not motion blur.
3. Hit-stop of 3-5 frames on a clean hit, and 6-8 on a heavy hit or parry, freezing both attacker and target. Cape springs keep simulating during hit-stop, which sells weight.
4. **Squash.** Up to 6 % on landing, via the pelvis and spine bone scale, never mesh deformation. Keep proportions faithful otherwise.
5. Run cycle of 16-20 frames at 60. Bob the pelvis 3-4 cm. Hair and cape lag through springs (or the 15 Hz hold, §3.4).
6. Idle breath of 2-3 s with `anim_layer.gd` springs. Blink by swapping the eye texture (1 frame closed, 2 half) every 2-6 s.

### 3.7 Lighting on characters
- One **key** DirectionalLight3D per room drives the bands; MoodDirector sets its colour and energy. Shadows are on for the key only, 1 cascade in ortho, 2048 on medium and 1024 on low.
- **Rim.** It is a shader term (no extra light), coloured by `mercy_rim_color`, with direction = the key's screen direction. In "backlit silhouette" moments (windows, fire behind), raise `rim_strength` to 2-3, drop `lit_boost`, and let the figure read as a dark shape with a bright coloured edge. This is the classic BC beat seen in bc_steam_05 and 09.
- **Torches and fires.** OmniLight3D with *no shadows*, at most 4 affecting a character (Forward+ clustered; Mobile has 8 per object). They add to the lit band only.

---

## 4. Environment and lighting spec

### 4.1 Painted parallax layers
Layer stack, front to back:
| Layer | What | Treatment |
|---|---|---|
| FG-0 | Foreground silhouettes: posts, spikes, gears, foliage, debris | 3-D kit or painted cards in the *key shadow colour* at near-black value (`bc_grade` foreground band), with the concealment cut around the player. Parallax factor 1.15-1.4. |
| ACT | Action plane: floor, platforms, walls you touch, props | Modular 3-D kit with `drawn_cel` (F24, modular towers), painted albedo, a 2.0 px outline (world cap 8 cm). |
| MID-1..2 | Rooms and facades behind the action plane | Low-poly 3-D or painted cards on quads, with `bc_grade` background haze toward the key hue. Parallax 0.6-0.85. |
| FAR-1..3 | City silhouettes, cathedral, hills | **Painted cards** (unlit, alpha) at 2048×1024, 3 value steps each, tinted to the key. Parallax 0.1-0.4. |
| SKY | The town sky (Jared loves it) | The existing `painted_backdrop.gdshader`. Keep it. |
- **Implementation.** Each card is a `MeshInstance3D` quad with an unlit shader. A `ParallaxLayer3D`-style script (Godot's 2-D `Parallax2D` doesn't apply to 3-D) offsets `position.xy = anchor + cam_offset * (1.0 - factor)` each frame.
- **Authoring.** Use Krita, 2-4 value shapes per layer with dry-brush edges, at about 1.5 texels per screen pixel. No AI or photo textures in the shipping layers (bible §5 rule).

### 4.2 Mood and light rigs
`MoodDirector` already blends key, fill, ambient, fog, rim, grade, sky and particles across base, combat, boss and beat layers. Add three things:
1. **`key_screen_dir`**, a global for the rim (§3.3).
2. **One hue per room.** Moods define `key_shadow/key_mid/key_light` for `bc_grade` (as now) and the *outline ink colour*.
3. **Health.** The low-health red pulse already exists. Add a boss-phase hue shift: about 20° of key-hue rotation, blended over 1.5 s.

Light rig per room:
- 1 directional key (shadowed);
- 0-2 directional or ambient fills (unshadowed);
- up to 6 unshadowed omnis for fire, each with a flicker script (noise on energy ±15 %, 6-10 Hz, plus slow position drift of 2 cm);
- 1 shaft quad per window or door (§4.4);
- additive glow cards behind every flame (painted soft disc).

### 4.3 Fire, blood and magic VFX
Use painted 2-D flipbooks or ribbon meshes, with additive core plus alpha edge (F23). Flames should be 8-12 frame loops at 12-15 fps (stylised), ember particles as GPUParticles3D quads, and smoke as large painted alpha cards drifting slowly. Blood stays moderate (canon rule): flat painted splats, no gore.

### 4.4 God rays / light shafts (cheap)
Use BC's method (F19): an additive **quad** per light source, not volumetric fog.
- Shader: `blend_add`, unlit. The quad stretches from the window to the floor.
- Alpha: a `smoothstep` along its length, multiplied by a scrolling 2-octave noise (dust motes), multiplied by `mercy_shaft_strength` from the mood.
- Colour is the window's light colour; for stained glass, sample a small painted gradient.
- Depth fade with `hint_depth_texture` stops hard intersections.
- Cost: 1 overdraw quad each, about 0.1 ms on Iris Xe at 1080p for 3-4 shafts.
- **Do not** enable `Environment.volumetric_fog` on low or medium (it costs 1.5-3 ms on Iris Xe). Use it optionally on high only.

### 4.5 Reflections (planar)
- Water, blood and wet floors use a `SubViewport` that renders a mirrored camera (Y flipped about the water plane) at **half resolution**, with a cull mask that excludes VFX and FG.
- The water shader samples it with a screen-UV distortion from a scrolling normal noise, multiplied by a key-hue tint and a Fresnel fake (constant in ortho).
- Enable it only in rooms that author a `ReflectionPlane` node. Update every frame on high, every 2nd frame on low.
- Cost: about 1.5-2.5 ms on Iris Xe at half-res, so budget it as the "expensive room" feature.
- Fallback on low: a vertical-flip *screen-space* copy using `hint_screen_texture` (reflects only on-screen pixels, about 0.3 ms).
- **Do not** use SSR (wrong look and costly).

### 4.6 Post stack (Godot Environment + `bc_grade`)
Order:
1. Tonemap: Filmic or AgX, exposure set by mood.
2. **Glow**: levels 2-4, intensity 0.6-1.0, HDR threshold 1.0, mode Additive. Only emissive, fire and shafts exceed 1.0.
3. `bc_grade` full-screen quad (depth-grouped key ramp).
4. Coloured vignette from the mood.
5. AA: **SMAA** (medium and high), FXAA (low).

Avoid SSAO and SSIL on low and medium: painted albedo already carries the occlusion. Avoid chromatic aberration, film grain and motion blur. Leave DOF off in gameplay; for cutscenes, use only the `bc_grade` mip-blur background.

### 4.7 Performance budget, Intel Iris Xe (96 EU), 1080p, 60 fps (16.6 ms)
| Item | Budget |
|---|---|
| Characters on screen | Hero + up to 8 enemies; ≤ 120 k skinned vertices total; 3 materials + 2 outline passes each → ~45 draws |
| World geometry | ≤ 600 draw calls total (use MultiMesh for repeated kit pieces); ≤ 1.2 M vertices on screen |
| Shadows | 1 directional, 1 split, 1024-2048 map; omni shadows OFF |
| Lights | ≤ 8 omni in view (unshadowed) |
| Transparency | Painted cards: keep overdraw ≤ 3× on average, use alpha-scissor where possible |
| Post | glow + `bc_grade` + SMAA ≈ 1.5-2.0 ms |
| Shafts | ≤ 4 quads ≈ 0.1 ms |
| Planar reflection | ≤ 1 per room, half-res ≈ 2 ms (the low preset uses the screen-copy fallback) |
| Spring bones | ≤ 120 simulated bones on screen ≈ 0.2 ms CPU |
| GPU total target | ≤ 11 ms (leaves headroom for spikes) |

- **Render scale.** On Iris Xe, run 3-D at 0.77-0.85 scale with FSR1 and keep UI native. BC's Switch 2 build does the same and looks "grimy" (F7), so the painted art must hold up at about 1440×810 internal. Test that.
- **Release gate.** Precompile every material variant behind the loading screen (instantiate one of each enemy and material off-screen for 1 frame), as required by the mercy-game-direction smoothness rule.

---

## 5. Prioritised next steps
1. **Ortho on by default** (`side_on_frame.gd` ORTHO = true). Set the Elias frame height to about 19 % and author per-room `size`. A/B screenshots against `docs/shots/`. *(Biggest single "not weird" win.)*
2. **Thinner outline plus palette-tinted ink.** Use 1.0-1.4 px and drop the hair hull. Pass `mercy_px_world` for ortho.
3. **Shift the default to 2 bands** (`band_mid_amount`), add brush-noise terminators, and tie the rim to `key_screen_dir`.
4. **Collapse to 3 materials per character** (body, hair, cape), rebuild Elias's atlas with the scripted painter, and verify against `model_target_approved.png`.
5. **Add SpringBoneSimulator3D chains** for the cape, hood and hair, plus a flip-reset. Test every action left and right in the export.
6. **Strengthen foreground silhouettes** (bc_grade `fg_range_v`) and add a dithered concealment cut around the player.
7. Add the **shaft quad shader** and a flicker script; wire both into `MoodDirector`.
8. Add the **parallax card system** for the painted mid and far layers (keep the sky).
9. Add a **planar reflection** prototype in one room (crypt water or a blood pool), with the half-res and fallback paths.
10. **Iris Xe export profiling pass** with shader warm-up; lock the presets.
11. Optional: compare the 15 Hz cape/hair hold with continuous motion, and pick by eye in motion.

## Appendix: source index
- Nexus mod descriptions: 97 (Carmilla rig), articles/5 (Outfit Pack Creator), 55 (Texture Overrider), 83, 113, 31, 10, 13, 16, 20, 21, 65, 170. Description pages only; nothing was downloaded.
- GitHub mod source (MIT and similar licences, reading only): moistman7/belmontscurse-ultrawide, ollieatkinson/castlevania-belmonts-curse-ultrawide.
- Press: Digital Foundry (YouTube se949-J_6iw), VGC, RPS, Creative Bloq (review and 2.5D feature), Nintendo Life, Pure Nintendo, Daryl Baxter interview, PC Gamer, Xbox Wire, Konami site and support FAQ, RPG Site, allthings.how.
- Artists: Matthieu Laude ArtStation (credits: art directors Abel Oroz and Dyn Mordache; lead environment Thomas Goubier).
- Dead Cells pipeline: pixor.art summary of Thomas Vasseur's Game Developer deep dive.
