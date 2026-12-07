# MERCY — side-on painted style, v0.2 candidate

## Acceptance status

**Playable and exported; visual acceptance is NOT complete.** This pass changes the rendering and staging method across the slice, rather than putting a color filter over the old high camera. It does not match the authored richness, silhouettes, animation finish or illustration quality of Belmont's Curse. The comparison sheet deliberately makes that gap visible. Do not describe this as “exactly like Belmont's Curse,” or mark every item in the brief fixed.

Evidence: `shots/style_vs_bc.png`, `shots/style_before_after.png`, `shots/style_four_shots.png`, `style-v02-evidence.json`, `style-v02-verified.log`, `style-fork-input-release.log`.

## Reference method, not borrowed designs

The reference is KONAMI's official Belmont's Curse publicity gallery: `https://www.konami.com/games/castlevania/belmonts_curse/`, especially `s/images/ss/gs_cv_1.jpg`, `gs_cv_2.jpg`, `gs_whip_1.jpg`, and the weapon/boss shots. The reference images are internal critical-comparison material only, copyright their owners. They are not game textures and are excluded from exports. No character, logo, specific room design or proprietary asset is copied.

Observed method: a clear lateral gameplay plane; graphic dark foreground framing; layered architectural silhouettes; concentrated warm/cool lighting; controlled material frequencies; distinct costumes; strongly staged attacks. MERCY retains its own Tuscan geography, medieval Catholic setting and cast. More work is needed to achieve the reference's composition and art craft.

## Camera contract

- Metres, not arbitrary giant characters: Elias remains 1.72 m.
- `scripts/camera/side_on_frame.gd`: FOV 38 degrees, 11 m side offset, look focus at actor ground +2.15 m, eye 0.45 m above that focus. Low pitch, below 8 degrees in the regression cases.
- Camera follows smoothed rail distance, then derives its perpendicular from the rail tangent. It does not interpolate across world-space chords on a bend.
- Preserve movement-plane readability rather than raising the camera to see around houses. Foreground obstacles fade instead.
- Source tests assert pitch, perpendicularity, and approximately 20–26% actor height across sampled bends. The wall-walk deliberately exposes a narrow strip of deck. The street still shows too much broad, empty paving in several shots.

## Materials and light

- `style_world.gd` assigns a small family palette to stone, lime plaster, coppi, wood, earth, vegetation and iron. `painted_world.gdshader` uses broad value bands, low-frequency pigment variation and world-scale masonry/wood marks rather than high-frequency photoreal roughness everywhere.
- `depth_ink.gdshader` supplies modest screen-space contours. Extruded skinned next-pass outlines were removed: their overlap made thin garments look worse. Do not reintroduce them without pose-specific render tests.
- Dusk is warm amber against violet ambient fill; terrain distance haze desaturates and shifts distant hills. The existing clock still drives the sun; the painted sky's tint/energy responds to night and supernatural dimming.
- Heavy SSAO/SSIL and volumetric fog are disabled for this style. Ground remains opaque. Occluding architecture uses smooth alpha, not stippled dither. Fade begins on a 0.35 m expanded broad-phase box, faster on entry than on restoration.
- Matte character state shaders retain dirt, blood and wear, with restrained banded lighting/rim. Historical narrative and morality mechanics were not replaced by cosmetic alignment colors.

## Spatial layers and architecture

- Retain the project's surveyed/researched Monteriggioni layout, DEM horizon, wall/tower arrangement, parish church, houses, gardens and existing material assets. No new chimneys, glazed domestic windows or house signs were introduced.
- `style_dressing.gd` builds deterministic cypress/olive-like silhouettes, garden clumps and foreground forms in MultiMesh batches. Final logs report 141 trees / 157 batches. This is lighter than drawing the original dense vegetation everywhere, but the resulting canopy shapes remain too simplistic.
- `style_fork.gd` adds an optional roughly 51 m climb and wall-access spur at main-rail distance 48. The timber access is an **interpretive gameplay reconstruction**, not evidence of a surviving stair in 1300.
- Entry uses the path-up action at the prompt; return uses path-down at the bottom. The native input test presses both actions and walks the whole ascent and descent using movement input.
- Wall/tower collision uses actual triangle surfaces, rather than boxes that seal crenellations. Route positions were iterated against real capsule blocking, not merely a spline picture.
- Keep `MainLane`, `player_spawn`, `history_collectible` and `occluder_fadeable` contracts intact.

## Cast, portraits and UI

- Remnant spearmen/crossbowmen and Corrado use the modular human rig with period-oriented garments/coifs, kettle helmets and weapons, not UAL mannequins. The manifestation retains a dark assumed body, horns, smoke, break/re-form/banishment behavior. It is not presented as a slain human soul.
- Repaired a malformed coif whose rendered rest AABB extended about 22 m. `blender/scripts/repair_style_coif.py` produces bounded skinned geometry with a face opening; the bounds regression is included.
- Tomas's fitted sleeve mesh uses named-joint transfer. His original atlas cannot be reused on the new UVs: the final material explicitly uses a solid cloth dye instead. This corrected the black polygon-like atlas patches. The old source binaries were backed up under the approved scratch workspace.
- A full character material override now clears redundant surface overrides. A targeted banishment test reproduced 156 renderer material errors before this fix and zero afterward. The full native walkthrough also has no renderer/script errors.
- Portraits are actual renders of the credited project characters, not AI images. The silhouette placeholder is gone. They are still **3D render portraits, not finished hand-illustrated portraits**; this brief item remains incomplete.
- Grenze Gotisch supplies title/name typography and an original restrained Gothic frame supplies menu decoration. Existing readable dialogue body text and combat HUD remain. HUD styling and combat feedback still require another design pass.

## Iteration record / harsh critique

1. **Rounds 1–3:** low camera, painted material families and vegetation batching. Rejected: washed-out plaster, a partially transparent piazza, coarse stipple occlusion, oversized floor area, thin composition. Corrected ground exclusions, settings overrides, resolution/DPI and family handling. Early ~30 ms measurements had VSync enabled and are not a fair performance baseline.
2. **Rounds 4–7:** replaced mannequin cast, added the wall spur, tried ink and period equipment. Rejected: giant coif spikes, badly fitted helmets, floating-looking access, oversized foreground chunks, and Tomas portrait defects. Measured skeleton/mesh bounds to find the corrupt coif; repaired geometry rather than hiding it. Five route iterations reached collision-safe ascent/descent.
3. **Final pass:** smooth shader-local fades, smaller foreground batches, repaired Tomas UV/material handling, lower helmet profile, actual portraits and title treatment. Native gameplay found a stale continuous-occlusion timer and renderer errors during banishment. Corrected both, made fade entry anticipatory, and reran the executable. The exported four-shot sheet is evidence of this final candidate, not a claim of reference-quality acceptance.

## Still weak / work required before art sign-off

- Architecture remains largely repetitive extruded volumes with procedural stone grids; there is not enough authored facade breakup, beam/door detail, believable edge wear or controlled detail hierarchy.
- Large empty paving areas and simplified round canopies still read as a prototype. Foreground framing is intermittent, and close transparency ghosts can be conspicuous.
- The wall access reads as a bare timber platform when the intervening stone fades. It needs authored supports, parapet treatment, visual landmarks and a stronger composition, while retaining the validated movement route.
- Cast faces, helmets and costumes lack enough individual art direction. Corrado remains too similar to the base human. The demon is functional but not a strong finished silhouette.
- Portraits are not yet hand-illustrated; HUD, effects, attack anticipation and impact animation have not reached the reference standard.
- Full native walkthrough p95 frame time exceeds the 60 fps budget. Static shots are substantially faster than actual combat, loading and screenshot readbacks; do not substitute one result for the other.
- Lighting/clock code was integrated, but a new exhaustive day/night/burn-state visual acceptance matrix was not completed in this pass.

## Verification and release

`docs/style-v02-evidence.json` records actual screenshot dimensions/hashes, native log summaries and executable/PCK hashes. `docs/STYLE-V02-REPORT.md` gives release status and performance. Use `scripts/tools/run_visual_qa.py` for renders: it starts the owned process without activation, verifies its HWND beyond (10000,10000), and rejects fresh script/shader/renderer errors even after exit 0. Run one renderer at a time.

Release templates reject command-line scene-path overrides. For native style/fork QA, launch the normal menu with user argument `newgame` plus `styleout=...` or `forktest`; do not pass `--scene`. Headless imports/tests cannot substitute for rendering. Rebuild and verify the exact EXE/PCK again after any runtime changes.


## Round 2 rules (v0.2b)

- Lens: eye 1.3 m above the walking surface, **zero tilt**, off-axis lens shift 0.1027 (`side_on_frame.gd` `apply()`), FOV 38, 11 m. Raise the vista with lens shift, never by pitching down.
- Bottom strip: always covered by the foreground lip (kerb + dark bank + grass/shrub silhouettes). The lane edge sits in the bottom 12–18 % (`test_style_camera.gd`).
- Nothing translucent between the lens and the lane. Camera-side houses in the corridor are cut away; trees and dressing never stand there. The painted shader is opaque; the alpha variant is swapped in only while an occluder fades.
- Top edge: dark framing (eaves with rafters, boughs, laundry lines) placed above head height.
- Light: the clock's sun draws only the sky. A camera-relative key from upper-left-front lights the set. Per-area palettes live in `colour_script.gd`.
- Materials: per-building masonry choice (ashlar / rubble / brick / plaster-over-stone) plus a base dirt/damp gradient. Never use global blotch noise.
- HUD: illuminated-manuscript plate (`manuscript_vitals.gd`), drawn in code; no external art.
