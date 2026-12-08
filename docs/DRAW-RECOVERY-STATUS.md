# DRAW interrupted-task recovery

## Checkpoint
- Recovered `deleg_f664689a/task-0.log`: Elias d1, d2, d3 and d4 all built and rendered. **Four-round budget exhausted; no fifth round authorized or performed.**
- Mira m1 also built and rendered before interruption; existing comparison sheet recovered. No rebuild needed.
- Existing sheets: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/lookdev/bc/elias_bc_match_d4.png` and `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/lookdev/mira_bc/mira_bc_match_m1.png`.
- Initial process inventory: no Blender/Godot processes. Concurrent dirty working tree recorded; FIX-owned physics/style/spawn files will not be edited.
- Visual review so far: Elias d4 still has stiff/flared side hem, hand readability and side crook/head overlap issues. Mira m1 has larger child head and coif, but smooth cap-like hair rather than curls and an ungentle dark mouth/face artifact. Neither is release quality.

## Completed recovery verification
- Read both successful Blender logs (`BC DONE`, `MIRA6 DONE`), current builders, head-source inventory, capture/material/pose code and d1-d4 edit scripts. No Blender job was rerun.
- Fresh **fullscreen** Godot captures of unchanged assets both exited 0, with no ERROR/SCRIPT ERROR lines. Elias: 3 BC materials, ortho 9m / 120 px/m; Mira: existing EliasLook material conversion + handoff ink (NOT the 3-material BC path).
- Headless `test_style_cast`: **2 tests, 0 failures, 10 assertions**. This is a narrow cast/material regression check, not foot-contact, cloth, animation or visual acceptance.
- Direct GLB validation: both valid glTF 2 files; both BoneMaps present; at most 4 nonzero weights and no WEIGHTS_1. Elias: 3 meshes, 18,399 triangles, 12,098 exported vertices including UV splits (builder reports 9,647 unsplit). Mira: 11 meshes, 29,410 triangles, 19,898 exported vertices including UV splits.
- Python AST parse passed for both character builders and Elias head geometry/paint source.
- SHA-256 before/after verifies both GLBs and the five tracked builder/capture/pose/material sources unchanged during verification. All processes exited; final inventory had no Blender/Godot processes.
- Both composed sheets visually inspected; exact nearest-neighbor 3x replication asserted in Python. Native model crops are never resampled except reversing the capture's exact 2x nearest enlargement. Targets alone are resized to the model's visible height. Native visible heights: Elias 211 px, Mira 127 px.

## Delivery paths
All new capture artifacts are under:
`C:/Users/Jared King/AppData/Local/hermes/cache/scratch/lookdev/recovery/`

- `elias_d4_verify_sheet.png`: approved Elias reference / front / 35deg / side, native and 3x.
- `mira_m1_verify_sheet.png`: Mira young reference / front / 35deg / side / Elias style benchmark, native and 3x. Elias is size-matched only as a style reference, NOT shown at physical scale beside Mira.
- Separate clean strips: `elias_d4_verify_1x.png`, `elias_d4_verify_3x.png`, `mira_m1_verify_1x.png`, `mira_m1_verify_3x.png`.
- Raw fresh Godot perspective and ortho captures: `elias_d4_verify.png`, `elias_d4_verify_ortho.png`, `mira_m1_verify.png`, `mira_m1_verify_ortho.png`.
- Evidence: `verification.json` (exact commands, exit codes, source hashes), `asset_checks.json` (GLB and source checks), `delivery.json` (image hashes, scales, color sample, old/new differences), and corresponding capture/test `.log` files.
- Reusable scratch verification scripts: `../recover_draw.py`, `make_delivery.py`, `check_assets.py`.

## Acceptance: NOT release quality
### Elias d4 (subjective approximately 6/10, no clear overall gain beyond c4)
- Closer front cloak silhouette, but side hem still projects as stiff triangular flaps rather than a soft vertical drape. Motion not tested.
- Crook clears the front and 35deg face; **side staff still touches/crosses the cheek/ear silhouette**. All-view clearance requirement not met.
- Arm hangs down more, but fist remains blocky; grip silhouette does not convincingly resolve thumb and separate knuckles at gameplay size.
- Fresh warm-pixel/quantile sample: lit **237/171/122**, shadow **178/121/93**, versus requested shadow **188/119/79**. Face is still too bright overall and shadow too blue/dark in red; color match not met.
- Flat tunic paint, broad mantle shoulders and chunky feet remain noticeably below the approved drawing.

### Mira m1 (subjective approximately 3/10, initial head pass only)
- Recovered head scale 1.24 and widened/lightened coif; actual GLB height 1.191 m. Child head reads larger, but this does not establish correct six-year-old likeness.
- Hair remains a smooth side-swept cap/plait rather than the bible's loose curls. Coif is a thick bright slab, especially in profile.
- Painted face remains smeared/weak at native size; original m1 capture has a particularly dark mouth band. Gentle face target not met.
- Torso/gown still blocky; beige rear cloth projection persists. Feet reach the bottom of the native crop, so this sheet is insufficient for foot-contact judging.
- Mira still uses 11 legacy materials, not the Body/Hair/Cape template arrangement. A successful capture is not BC-style conversion.

## Caveats and boundaries
- Fresh captures are not pixel-identical to the earlier sheets: idle/shader timing remains live (mean absolute RGB-channel difference 1.69 for Elias, 6.43 for Mira). No geometry, paint or pose source edits were made to obtain the verification captures.
- Recovered `cast_capture.gd` contains a hardcoded `grip.fist_along = 0.035` after argument parsing; thus its `fist_along=` argument is currently overridden. Recorded, not changed after the four-round cap.
- Existing `draw-to-fix-handoff.md` c4 counts/35% cape-arm wording predate d4: current builder attenuates arm weights to 12%, unsplit cape mesh 3,000 verts. FIX owns shared physics and runtime integration; neither was modified here.
- Only repo file added in this recovery is this status report. Previous agent's modified assets/builders remain intact; unrelated concurrent modifications preserved. No commits, pushes, purchases, logins, deletions or long suites.
