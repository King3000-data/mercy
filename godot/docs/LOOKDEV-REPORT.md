# MERCY — Monteriggioni dusk look development

## Deliverables

All final images are actual Godot 4.7.2 Forward+ frames, 1920×1080. Same environment, camera, character pose and deterministic dressing; only shading/lighting parameters differ. No AI-generated pixels or painted-over scenery.

- `shots/lookdev_A_realistic.png`
- `shots/lookdev_B_painted.png`
- `shots/lookdev_C_belmont.png`
- `shots/lookdev_compare.png` — 5760×1260, three full-size images side by side with labels
- `shots/lookdev_compare_preview.png` — 1920×420 overview
- `shots/lookdev_{A,B,C}_metrics.json` and corresponding `*_render.log`
- `shots/lookdev_manifest.json` — source and output SHA-256 hashes

Run from `godot/`: `py -3.12 scripts/lookdev/render_all.py`.
The runner launches one off-screen GPU window at a time, checks actual exit status, shader/runtime errors, fresh capture confirmation and dimensions, then creates the comparison. It does not launch the editor or modify environment/character files. The 480×270 OS window contains a 1920×1080 SubViewport; output is not upscaled.

## Honest outcome

These are useful, reproducible style studies, **not production-quality art or a passed 60-fps slice**. The source geometry still reads as blockout-plus: sharp unbroken tower edges, repeating masonry, angular foliage cards, a nearly straight road edge and a relatively plain foreground. Grading cannot replace asset authorship. The tower is intentionally imposing but its top is cropped; the shot does not include the church. The scene is outside Porta Fiorentina, rather than in the piazza.

### A — realistic

Native AgX, warm WSW key, cooler sky, SSAO/SSIL and restrained volumetric/height haze give the most natural material separation and retain small ground detail. The light is art-directed dusk, not a verified astronomical reconstruction of 10 March 1300. Production needs bevelled/weathered masonry, better foliage geometry/normal treatment, organic roadside transitions and a richer character silhouette; it is not photorealistic.

### B — painted realism

A small Kuwahara filter, subtle paper/stroke modulation, restrained luminance-edge ink and ochre/olive/blue-violet colour treatment soften texture noise without changing proportions. This is the recommended starting direction: less synthetic than A's raw materials, less overwhelming than C's global colour. Ground detail still flattens, and an authored painted material library would be substantially better than applying an image-space filter everywhere.

### C — Belmont-inspired

Amber/rose air, violet shadows, stronger colour grouping and soft light bands create the clearest mood change. It follows the reference's palette strategy, **not its production fidelity**: it lacks the reference's intricate foreground/background composition, hand-authored forms, highly readable action silhouette and dramatic shafts. The current result is too dependent on a global grade; future production should use local lighting and material-specific paint rather than simply increasing saturation.

## Measured performance

Intel Iris Xe integrated GPU, Vulkan Forward+, 1920×1080, VSync off. 120 warm-up frames, capture, four excluded post-capture frames, then 240 measured frames. Median frame interval is measured from monotonic timestamps; GPU time is Godot's viewport timing. This is a static scene, not gameplay/combat performance.

| Look | Median frame | p90 frame | Median GPU | FPS from median |
|---|---:|---:|---:|---:|
| A | 33.316 ms | 34.342 ms | 32.764 ms | 30.0 |
| B | 37.227 ms | 38.633 ms | 36.444 ms | 26.9 |
| C | 39.674 ms | 41.261 ms | 38.723 ms | 25.2 |

All three final runs: 450 draw calls, 1,134,955 reported primitives, `missing=[]`, exit 0, no shader/script/resource-cleanup errors. **None meets the 16.67-ms / 60-fps target on this machine.** A discrete midrange PC was not tested, so no claim is made for one. The approximately 4–6 ms painterly overhead and the base scene's GPU cost need profiling/optimization before adoption. Likely directions: material-authored painterly shading instead of a large full-screen neighbourhood filter; spatially chunked grass/groves and tighter shadow ranges; investigate SSIL and foliage overdraw, then remeasure.

## Review rounds actually rendered and inspected

Scratch archive: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/lookdev/`.

- A early rounds (`r1_A` through `r7_A` and diagnostics): tall grass hid the playfield; orange fog erased depth; grove placements obstructed the valley; distant hills were empty; screen-space spatial post made foliage black. Reduced grass height/count, restricted grove placement to lower valley ground, added DEM-ring trees, corrected the post stage and changed stone mapping.
- Common canvas round one: `r8_A.png`, `r1_B.png`, `r1_C.png`. Foliage blackening resolved after moving the grade after all 3D rendering. A retained detail but masonry was oversized; B was too oily; C's reds/purples and per-blade ink were too aggressive.
- Common round two: `r2_canvas_A.png`, `r2_canvas_B.png`, `r2_canvas_C.png`. Corrected masonry scale/ORM mapping, reduced filter radius and stroke intensity, reduced C palette strength, restrained ink edges, froze grass wind for a controlled comparison. Retarget source cleanup eliminated exit leaks. Ground still flattened in B/C; foreground remained too bare.
- Common round three: final deliverables listed above. Added grounded loose limestone on the verge, restored more terrain texture, softened banding, reduced aerial haze and adjusted C's sky. Inspected all three final PNGs and the comparison overview. Remaining deficiencies are listed above rather than hidden by the comparison.

## Implementation and boundaries

- Scene: `scenes/lookdev/lookdev_shot.tscn`.
- Scripts: `scripts/lookdev/lookdev_shot.gd`, `lookdev_dressing.gd`, `lookdev_verge.gd`, `render_all.py`, `run_godot.sh`.
- Shaders: `shaders/lookdev/` (procedural sky, ground, horizon, grass, flowers, display-space painted pass).
- Environment and character resources are reused and only overridden in memory. No scene/slice edits, commits or pushes.
- Decoration is interpretive, not sourced placement: grass/flowers, scattered rocks, grove distribution and distant vegetation. The underlying landscape mesh and architecture placements are existing assets. Historical accuracy of every existing asset has not been re-audited here.
- Official Konami references were downloaded and inspected from `konami.com/games/castlevania/belmonts_curse/s/images/ss/`: `gs_cv_1.jpg`, `gs_cv_2.jpg`, `gs_whip_1.jpg`, `gs_whip_2.jpg`, `gs_boss_1.jpg`. Reference images are retained in scratch, not embedded in the deliverables.

## Important renderer finding

The original spatial full-screen pass did not produce a faithful completed colour buffer for foliage: cutout leaves became black with post enabled, while native tonemapping without post rendered them correctly. Changing leaf backlighting or alpha-scissor/hash did not fix it. A CanvasLayer/ColorRect post after native AgX restored the foliage. Final ink uses luminance edges, **not depth/normal outlines**; the final canvas shader does not use the earlier depth-layering parameters.
