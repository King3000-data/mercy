# STYLE — v0.2 delivery report

## Outcome

A playable, exported **v0.2 style candidate** is available. The native executable completes the slice, and its optional wall-walk is traversable through the actual input actions. This is **not full visual acceptance of the brief**: the comparison sheet still shows a substantial craft/density gap against Belmont's Curse. Do not mark every visual issue fixed.

- ZIP: `godot/builds/MERCY-windows-v0.2.zip`
- ZIP size: **589,211,057 bytes**
- ZIP SHA-256: `1310a68fcd76b7b98aef320953e65143ca898f513529d3eb038d8c391f21047f`
- Expanded build: `godot/builds/windows-v0.2/MERCY.exe` and `MERCY.pck`
- No commit or push. Unrelated pre-existing `game/` and `.gitignore` edits were not reverted or incorporated by this task.

## Four style shots and comparisons

Under `godot/docs/shots/`:
1. `style_gate_final.png` — low side-on gate approach, running pose.
2. `style_piazza_final.png` — dusk piazza, running pose.
3. `style_wallwalk_final.png` — raised optional route with actual distant terrain layers.
4. `style_combat_final.png` — actual input-driven encounter, not a posed fight.

All four are 1600×900 native Windows renders. `style_four_shots.png` is their contact sheet. `style_vs_bc.png` compares the method honestly against official publicity references; `style_before_after.png` compares the prior release/lookdev with this candidate. The sheets resize and label screenshots; they do not retouch gameplay imagery. Reference images are not distributed as game assets.

The native menu, Tomas dialogue, sword card, shrine, demon manifestation/break/banishment, Remnant fights, Corrado and ending are captured in `shots/release-v02/`.

## What changed

- Low FOV38 side-on rail-following camera with bend-safe tangent framing and character-scale tests.
- Painted world material families, matte character light bands, depth ink, warmer dusk sky, violet ambient/horizon haze, deterministic silhouette foliage and foreground batches.
- Opaque ground exclusions and smooth per-material occluder fades; faster anticipatory fade entry rather than a raised camera.
- An optional timber access / wall-walk route with real collision and entry/return prompts; wall/tower collision now respects actual mesh surfaces rather than blocking whole bounding boxes.
- Period-oriented modular cast replaces UAL mannequins. Repaired the corrupt coif, helmet proportions, Tomas garment fit and its incompatible old texture atlas. Added real character portraits, Grenze Gotisch title/name font and a Gothic menu frame.
- Corrected redundant material-override lifetime errors during demon banishment. The visual launcher now rejects fresh renderer/script errors even if the program exits 0.
- Added style camera/cast/coif/environment/fade/fork regressions, native capture and lifecycle/fork harnesses, report assembly and archive verification scripts. Asset credits and font license are included.

Main implementation paths: `scripts/camera/side_on_frame.gd`, `scripts/world/style_{world,dressing}.gd`, `scripts/level/style_fork.gd`, `shaders/style/`, `scripts/actors/style_cast.gd`, character shaders/assets, `slice_level.gd`, `occluder_fade.gd`, environment kit, menu/dialogue, capture/test tools. See `style-guide-belmont.md` for decisions, iterations and file-level guidance.

## Verification actually performed

| Check | Result / evidence |
|---|---|
| Final source suite | **61 tests, 0 failures, 460 assertions**; `style-tests-verified.log` |
| Final packaged EXE menu-to-ending | **COMPLETE=true, boss=true**; `style-v02-verified.log` |
| Capsule-overlap sampling | **584 checks, 0 penetrations** |
| Persistent occlusion sampling | **616 checks, 0 failures** |
| Native fork entry/climb/descent/return | Both input actions true, both walks true, continuous entry true; `style-fork-input-release.log` |
| Fresh script/shader/renderer errors | None in final native walkthrough, fork, capture or export logs |
| Archive | Exactly five expected members; CRC pass; every extracted file hash equals the distribution file |
| Extracted ZIP executable | Launched off-screen and repeated input-driven fork traversal successfully; `style-package-smoke.log` |

The suite intentionally exercises malformed JSON save recovery and an invalid story expression; those expected diagnostics are present in the source test log. They are not native-runtime errors. Earlier rejected runs are retained: banishment produced material errors before the override fix; the first native walkthrough reported one persistent-occlusion failure before anticipatory fading and stale-position timer cleanup. Neither rejected run is presented as the final verification.

All render windows were launched without activation and their owned HWND rectangles verified off-screen at (10000,10000). Only one renderer ran at a time. No user-visible program window was intentionally opened.

## Performance

Machine actually reported by Godot: Intel Iris Xe, Vulkan Forward+, Godot 4.7.2. Final walkthrough: **1600×900, 100% 3D scale, VSync disabled**, 6,465 sampled frames.

| Measure | Final native walkthrough |
|---|---:|
| Mean frame time / FPS equivalent | 14.84 ms / **67.4 fps** |
| Median | 12.99 ms |
| p95 | **21.35 ms** |
| p99 | 31.63 ms |
| Maximum, including capture/loading hitch | 604.01 ms |

This is **not a locked 60 fps result**. Static warmed shots are faster: gate p50/p99 10.356/13.073 ms; piazza 10.252/12.665 ms; wall-walk 11.268/13.795 ms. Do not use static timings to certify combat or conceal tail latency. The scripted walkthrough replenishes player health and is coverage, not balance proof. Dummy audio was used for render QA; this task does not newly certify listening quality.

## Remaining acceptance failures

- Repetitive box-like facades, procedural masonry grids, bare paving and round foliage still look like a method prototype rather than an authored illustrated game.
- The broad street ground plane remains too visible in some frames. Foreground framing and local contrast need stronger, location-specific composition.
- Wall-access supports/parapets and physical visual storytelling need an authored pass; transparency can make the deck appear unsupported.
- Cast individuality, costume fit, demon silhouette, animation/impact feedback, HUD treatment and truly illustrated portraits remain below target.
- A fresh full day/night/burn-state visual acceptance matrix and steady 60 fps performance target remain outstanding.

Phase 1 has usable playable evidence, but its requested beauty/reference-quality gate remains **open**. Phase 2 integration and native packaging are complete as a **candidate**, not a claim that the art brief is fully satisfied.
