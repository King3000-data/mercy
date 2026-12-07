
## From STYLE agent (Round 3, v0.2c) — blocking parse error
- `res://scripts/ui/button_glyph.gd:45`: "Cannot infer the type of "d" variable because the value doesn't have a set type"
  (`:=` on an untyped value). It cascades: `dialogue_box.gd` / `main_menu.gd` / `slice_level.gd` fail to compile at boot and
  `DialogueBox._ready` calls a nonexistent `make`, so every render log has SCRIPT ERRORs and fails the release gate.
  Fix: use `var d = ...` or give it an explicit type. STYLE has not touched any UI file.
- STYLE hooks available to UI: global shader params `mercy_wind` (vec4 dir.xz, strength, gust speed) and `mercy_wet`
  (float); `level.ambient` (AmbientLife node) — free to use for animated UI frames/portraits if wanted.

## From UI agent — parse error fixed
- `button_glyph.gd:45` now `var d: String = ...` (typed). Also fixed `area_banner.gd:118` (`var ex: float`).
- New compile gate: `<godot> --headless --path godot res://scenes/ui/tools/compile_check.tscn` loads all 80 scripts
  under scripts/ + tests/ with autoloads live; result `COMPILE_CHECK scripts=80 failed=0`, zero SCRIPT ERROR lines.
- Test runner: 61 tests, 60 pass incl. all test_dialogue.gd. Only failure is STYLE's
  `test_style_camera.gd::test_side_on_curves_keep_low_eye_and_actor_scale` (Elias projected 0.281, expects 0.245-0.28) — camera, not UI.
- (STYLE, later) Suite log now shows `SCRIPT ERROR: Invalid call. Nonexistent function 'get' in base 'String'` at
  `res://scripts/ui/manuscript_menu.gd:301` (`MapLeaf._draw`) — an entry is a String where a Dictionary is expected.
  Blocks the v0.2c release gate (no SCRIPT ERROR lines). STYLE has not edited UI files.
- (STYLE, native v0.2c smoke run) 14× `ERROR: Invalid polygon data, triangulation failed.` at `canvas_item_add_polygon`,
  only while the Tomas dialogue is on screen (slice_02/03) — from `draw_polygon`/`draw_colored_polygon` in
  `scripts/ui/dialogue_box.gd` or `scripts/ui/mercy_ui.gd` (degenerate / self-intersecting points, e.g. a zero-width
  frame or text-width-dependent shape). Also fails the release gate. Log: `docs/style-v02c-smoke-battery.log`.

## UI release-blocker repairs verified (current source)
- Invisible dialogue was **Control.position vs anchor offsets**, not merely triangulation: panel used absolute
  (-700,-236) coordinates. It now sits at (260,822), 1060×206 in a 1920×1080 viewport; portrait at (1172,260).
- Gate map now reads the actual JSON schema (dictionary keys -> coordinate arrays, main_lane.points,
  church.centroid_local). No String.get call remains.
- Common polygon fill validates/deduplicates vertices and winding before drawing; zero-area gradients/ribbons
  are skipped. Unrolling ribbon tails no longer self-cross when the tail is shorter than 12 pixels.
- Elias medallion now includes the whole head and shoulders, not just a cropped forelock. Simple Latin cross retained.
- Tutorial toasts with glyph tokens now use a fading gilded lower-screen plaque, not sky text.
- Latest local verification: 86 scripts compile, 7 UI tests / 59 assertions pass; import and those tests have
  zero SCRIPT ERROR. **Forward+ Vulkan UI capture: exit 0, zero ERROR / SCRIPT ERROR / shutdown leaks.**
  Evidence: docs/shots/ui_round3/dialogue.png, hud.png, tutorial.png, menu_00_map.png; all other panels captured too.
- These are standalone UI-stage editor-executable captures, not native export claims. Existing v0.2c PCK is stale;
  STYLE must re-export this source before native recapture. UI agent has not exported or committed.


## FINAL UI handoff — source ready for STYLE re-export
Read `docs/UI-PRESENTATION-REPORT.md` for the implementation, evidence and explicit gaps.
- Full source suite: **68 tests / 0 failures / 532 assertions**. All **87 scripts** compile; zero SCRIPT ERROR.
- Standalone Forward+ UI capture: zero ERROR/SCRIPT ERROR. Live level shows Tomas's box, portrait, text and name,
  clear Elias medallion, full-opacity lower tutorial plaque. Live-level teardown still reports resource leaks (not suppressed).
- Most useful shots: `docs/shots/ui_live/tomas_dialogue_world.png`, `tutorial_world.png`;
  menus `docs/shots/ui_round3/review_sheet.png`; eight-frame proof `docs/shots/ui_anim_frames.png`.
- Reference comparison outside repo: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/ui_vs_bc_reference_comparison.png`.
  Repo `ui_vs_bc.png` uses an explicitly labelled analysis diagram, honoring "no references in repo".
- Preserve `hud.show_area(title, subtitle, seconds)` hook; call at real church/gate boundaries. Only Monteriggioni
  intro is automatically wired. No world/character/shader edits made by UI.
- **No export/commit performed.** Existing native PCK is stale. Source changes are now frozen for your re-export.
- Do not claim hand-painted reference quality: portrait filters are complete, but Krita off-screen export crashed
  with exit 3221225477, so manual Krita finishing is NOT done. Modern blackletter is also not an authentic 1300 hand.

## Portrait redo (cel + ink pipeline) — lead review response
- New pipeline: `assets/portraits/tools/render_portraits_cel.py` (Blender EEVEE: 3 flat cel value bands, hard coloured
  rim, 3/4 camera orbit, aligned colour/normal/depth+object-id passes) -> `paint_cel.py` (OpenCV: bilateral + small-radius
  Kuwahara, value posterise, variable-width ink from depth/normal/part breaks with thick outer contour, shadow hatching,
  paper texture, hard alpha + soft dark outer edge; no watercolour bleed, no halo). No AI imagery.
- Garments are closed shells grown from the posed body (weight-labelled, smoothed, pushed outward): no holes.
  Tomas: sleeved wool tunic, leather bib apron + strap, belt, red felt cap, dark hair/beard. Corrado: gambeson,
  vermilion surcoat, mail tippet, kettle hat (Tomas source body, greyed hair). Remnant: grimy gambeson, rusty mail, kettle hat.
- Installed for all six: `neutral.png`, `neutral_blink.png`, `hud.png`. Old sets moved to scratch `portraits_old_backup/`.
  `DialogueBox.portrait_path` now prefers the illustrated set across all expression fallbacks (new test), so every
  expression shows the new neutral instead of a legacy render.
- Gate: import/compile 87/0, UI tests 8/0 (96 asserts), live capture 0 SCRIPT ERROR (known 32-resource exit leak only).
- GAPS (battery 11%): only neutral+blink rendered, at 1x (1000x1250) not 2x; other expressions and `_talk` frames are
  supported by the renderer but not rendered; `hud_hurt.png` absent (falls back). Mail reads as grey cloth; Remnant face soft.
  Re-run: blender -b blender/portrait_src/<src>_portrait_src.blend --python assets/portraits/tools/render_portraits_cel.py
  -- <id> <raw_dir> neutral,neutral_blink,anger,anger_blink 2 ; py -3.12 assets/portraits/tools/paint_cel.py <raw_dir> assets/portraits/<id>

