# GODOT2 — PAUSED for look development

Heavy work is paused. Do not run exports, long Godot/Blender sessions, or the visual QA launcher until explicitly resumed. `scenes/lookdev/` and `shaders/lookdev/` are out of bounds. No commit or push was made. My visible test processes have been stopped.

## Existing mechanics candidate — not visually approved v0.1
- Build: `builds/windows/MERCY.exe` + adjacent `MERCY.pck`; archive `builds/MERCY-windows-v0.1.zip` (591,197,131 bytes). ZIP CRC validated; EXE/PCK/README/CREDITS packaged.
- Native exported walkthrough completed Tomas/sword, Remnant fights, demon break/banish, shrine save, Corrado spared and ending. Exit 0; `COMPLETE=true boss=true`.
- `docs/slice-tests-release.log`: **53 tests, 0 failed, 370 assertions**, 67.0 s.
- `docs/exported-smoke.log`: **594 capsule checks / 0 penetrations; 612 visibility checks / 0 persistent opaque failures**. Visibility allows 0.4 s fades and requires nonzero samples. Sampled checks are not exhaustive proof.
- Walkthrough replenishes HP for coverage; not a balance test. Native shutdown reported **33 leaked ObjectDB instances / 30 resources still in use**; unresolved.
- Intel Iris Xe, Vulkan Forward+, 1600×900: 5,337 frames; mean **18.00 ms**, p50 **16.64**, p95 **17.60**, p99 **25.10**, max **1,801.78 ms**. Mostly 60 fps samples, but dips and capture hitches. Locked 60 fps not established.
- `docs/shots/release/`: 13 exported walkthrough images + `menu-native.png`. Key images: 02 dialogue, 05 fight, 07 demon, 11 Corrado, 13 ending. Native menu captured; manual keyboard interaction was approval-blocked and not bypassed.

## Latest implemented hooks
Eleven ordered Justice & Defense classes; pre-outcome context; defensive kills do not automatically harm Soul. Witness perception/kin resentment separately unit-tested; no invented omniscient witnesses. Yielded men drop weapons; Spare E/RT, Bind F/L3 (2 s, saved cord cost), Strike fresh K/Y hold (0.3 s) after a 1 s safety lock. Buffered combo damage cannot execute. Binding uses abstract custody, not an authority escort.

Sfx autoload; node-bound/stopped demon breath; surface/fall-speed/armour land calls; enemy material metadata/hit calls; road/street ambience and church-space hook. No SFX rebuild. Swept actor/projectile collision, step-up, fade, appearance sockets/save state and VO/localization scaffolding are integrated; no recorded VO.

Controls: A/D/stick move, Space/A jump, J/X light, K/Y heavy, I/LB guard/parry, L/B roll/backdash, Q/RB holy water, E/RT prayer/spare/banish, F/L3 bind, Escape/Menu pause. README contains the complete list.

## Pending light edits — unverified, not in archive
`game_clock.gd` / `slice_level.gd`: warmer late-day light, less flat ambient, ACES, less aerial haze, contrast/saturation. `main_menu.gd` / `slice_hud.gd`: system-serif typography (no bundled font), hidden Soul combat row. These changes have NOT been visually verified or exported.

Headless `probe_materials.gd` confirmed ranger textures exist. An off-screen-position test was stopped because desktop discovery did not prove its window off-screen; `slice-offscreen-grade.log` is not acceptance evidence. `scripts/tools/run_visual_qa.py` was written and syntax-checked to start minimized, place only its own HWND outside the desktop and verify its rectangle. It has NOT been run because work is paused. Future visual checks must be off-screen/minimized and muted, never pop up on Jared's desktop.

## Acceptance gaps
Do not show the old candidate as polished v0.1. Stand-in enemy bodies/weapons, silhouette Tomas portrait, simple wayside cross and plain title background remain. One tested main route; no finished wall/roof/fork routes, dynamic cloth, full secondary physics, complete hybrid DEM/weather/seasons/date-correct lighting, full prologue, complete settings/20-slot UI, hardware-pad validation or human balance pass. Witness/rumor/kin/possession systems are hooks rather than demonstrated scenes. Shutdown leaks and stable 60 fps unresolved. Preserve parallel art/environment/audio ownership.

## Archive hashes (before pending presentation edits)
- EXE `dd630a145db66395c8a9bc0fbf885fb040bce5ea13ff462a3d85d365ce949cdd`
- PCK `9b6cd73671507ba8cc10fac7203d2ba2e214a265f920a5b654bf00c3a481558a`
- ZIP `16147f1320b389b118405a0d3a8ccac5de1aa8dbd7f86aacaea172d2be7f0500`

## Historical notes below — superseded, not current acceptance

- Runtime slice exists and renders; physics now uses CharacterBody3D capsules and real collision.
- Physical traversal found a ~0.21 m gate threshold at u38.4. Adding swept stair handling rather than disabling collision.
- Occluder fade uses alpha-hash and includes enemies, history markers and gameplay_visible nodes. Ground/street/terrain excluded.
- First traversal attempt did NOT pass, so the existing shot names must not be treated as verified gameplay beats yet.
- Unit suite currently: 45 cases, 1 failing SOUND audio quality gate (crossbow.loose 01/05 -19.4 vs -17±1.5 LUFS; swing.medium01 -24.8 vs -23±1.5). Appearance compile diagnostic fixed next; rerun pending.
- Pending before v0.1 export: successful whole-slice run, cleanup of screenshots, physics/occlusion report, launch zip verification.
- Extra branches, full prologue/20 history entries remain later work; not silently represented as shipped.
