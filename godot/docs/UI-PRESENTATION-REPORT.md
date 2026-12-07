# UI presentation handoff — verified state

The renderer-visible dialogue failure, map schema error, polygon failures and forehead-only HUD crop have been repaired. This is a functioning presentation pass, **not a claim that the portrait artwork now matches Belmont's Curse's finished hand-painted quality**.

## Implementation

- `scripts/ui/dialogue_box.gd`: preserved `lines_for`, `play_scene`, `play`, `portrait_path`, `portrait_for`, `voice_path`, VO bus/ducking and mouth-amplitude hooks. Wide illuminated panel; eased opening/closing; letterbox; side-aware half-body portrait slide, breathing, rendered blink variants, expression crossfade; animated name ribbon; punctuation-aware reveal; bobbing continue marker; mouse/touch/keyboard/controller choice support.
- `manuscript_vitals.gd`: clear Elias head/shoulders medallion and simple Latin cross; red vitality and blue stamina; delayed damage segment, hit flash/shake, healing edge/fill, water ampullae. No soul score.
- `mercy_ui.gd`: shared manuscript palette/ornament/type helpers. Polygon boundary sanitizes/deduplicates and triangulates before drawing; zero-area gradients are skipped.
- `button_glyph.gd`, `prompt_row.gd`: keyboard, Xbox, PlayStation, Switch and touch glyph mappings. Semantic `{action}` tokens remain device-adaptive. Legacy literal `[glyph]` text is supported but does not regain semantic information after the caller substitutes it.
- `area_banner.gd`: unfurling ultramarine/gold title scroll. `SliceHud.show_area(title, subtitle, seconds)` is the world-trigger hook. Monteriggioni intro is integrated. **STYLE must call this hook at the actual Porta Fiorentina / church boundaries**; QA displays both but UI does not invent world trigger locations.
- `manuscript_menu.gd`: animated Map, Equipment, Relics, Real History, Lore, System tabs. Map uses actual layout coordinates and player position. Equipment is read-only in this slice; Relics explicitly states none are available. History shows only collected entries, separate from fiction. System has working resume/title actions and session audio sliders.
- `mercy_choice_prompt.gd`: styled Spare/Bind/Strike hints. It does not execute an action or change gameplay hold/cord/justice rules.
- `tutorial_plaque.gd`: lower-screen gilded instruction plaque, glyphs, real-time fade/hold/exit. Gameplay tutorial toasts with bracket/action tokens route here rather than to small sky text.
- OFL fonts and licenses are in `assets/fonts/`, with credits in `CREDITS.md`. UnifrakturMaguntia is disclosed as a modern blackletter interpretation, not an authentic Sienese textualis/rotunda hand.

## Portrait provenance and limits

- Elias, Tomas, Mira, Anselm: 1000×1250 Blender source renders using the existing character portrait source files; multiple expressions and blink variants.
- Corrado and Remnant: actual dressed modular in-game model, rendered in Godot at 1000×1250; neutral/resolve/grief variants (subtle fatigue/hardness shapes, not full bespoke facial acting).
- All delivered portraits use a deterministic Python/Pillow paint-over filter (ink edges, reduced colour/shading patches, brush-like texture, rim accents, bottom fade), then are reduced to 800×1000. No generative-AI imagery.
- **Krita finishing is not complete.** Off-screen Krita export was attempted; it exited `3221225477` without an output. A visible app launch was not attempted because it would violate the no-popups rule. These are renderer-filtered illustrations, not a manual Krita paint-over, and remain visibly below the supplied reference's illustration quality.
- Reproduction scripts: `assets/portraits/tools/`; Godot stage: `scenes/ui/tools/portrait_render.tscn`. Raw renders are outside the repo at the Hermes scratch `portraits_raw/` directory. Existing model/hair/skin attribution remains applicable.

## Verification

Latest complete source gate:

- Headless import: exit 0, zero `SCRIPT ERROR`.
- All-script compile scene: **87 scripts, 0 failed**, zero `SCRIPT ERROR`.
- Full runner: **68 tests, 0 failed, 532 assertions** (61 existing + 7 UI tests). It contains the pre-existing intentional corrupt-JSON fixture's `Parse JSON failed` diagnostic; therefore it is not labelled an entirely error-free log.
- Focused dialogue suite: 3 tests, 0 failed, 33 assertions, zero `ERROR`.
- Isolated Forward+ Vulkan UI capture: exit 0, **zero `ERROR`, `SCRIPT ERROR`, polygon errors or teardown leaks**.
- Real playable-level Forward+ capture: dialogue box, speaker portrait, text, restored HUD, menu and readable tutorial all captured and inspected; **zero script/polygon errors**. It still prints an exit-time leak diagnostic (latest: 33 ObjectDB objects / 30 resources). This has not been attributed or fixed; it is not a clean-shutdown claim.
- Real-level tutorial readback: alpha 1.0. Dialogue name/ribbon/panel readback: alpha 1.0. Dialogue panel rectangle at 1920×1080 is `(260,822), 1060×206`, not negative off-screen coordinates.

Logs are under `docs/ui-verification/`. Runtime scenes and compile gate are under `scenes/ui/tools/`. Run them with the actual project autoloads, not bare `--script` compilation. Use `--position 10000,10000`; no `_console` executable. No export or commit performed.

## Screenshot evidence

- `docs/shots/ui_live/tomas_dialogue_world.png` — actual live level, not a pasted background.
- `docs/shots/ui_live/tutorial_world.png`, `hud_world.png`, `map_world.png`, `after_dialogue_world.png`.
- `docs/shots/ui_round3/`: all six tabs, three area banners, HUD damage/heal, three mercy plaques, six cast portraits, dialogue, tutorial. `review_sheet.png` combines tabs/banner/choices.
- `docs/shots/ui_anim_frames.png` — eight actual rendered opening frames. `ui_dialogue_open.gif` is a montage of those same captures, not a measured-frame-rate recording.
- `docs/shots/ui_vs_bc.png` — repository-safe reference-layout analysis diagram beside the real MERCY capture. **It is explicitly a diagram, not the supplied screenshot.**
- Full source-reference-vs-live comparison is outside the repository at `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/ui_vs_bc_reference_comparison.png`, honoring the instruction never to put reference images in the repo.

Three QA rounds are retained. Round 1 exposed off-screen controls; round 2 verified the first visible panel/portrait; round 3 corrected overlap, entire-head HUD crop, native-safe geometry, tab focus, parchment noise and tutorial hold opacity. Final source captures were re-run after those fixes. These are editor-executable captures, **not native exported PCK proof**. STYLE owns the re-export and must recapture the rebuilt native executable.

## Remaining acceptance gaps

1. Re-export and native re-capture by STYLE; old v0.2c PCK does not contain subsequent source fixes.
2. Manual portrait finishing / authentic-period display-hand selection; the reference's art quality is not reached.
3. Actual gate/church trigger calls to `show_area` in world-owned code.
4. Full-level shutdown leak diagnosis.
5. Existing main title screen was not redesigned; system volume sliders currently adjust this session, not persistent preferences. History is a collected-note list rather than a full authored illustrated codex.
