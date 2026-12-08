# Elias HUD faces

Four moral looks: light, neutral, dark, penitent (the story's `returning` alias maps to penitent). `Appearance.moral_state` uses dark below -0.3 and penitent after `turned_back`; the HUD additionally exposes the documented neutral look between -0.3 and +0.3. Reputation affects the world appearance's wear; it is distinct from the soul meter and must not be treated as moral guilt.

Canon: Elias is **16**, an apprentice mason, youthful and beardless. The demo is the **1295 prologue**. Identity anchor: `docs/character-bible/elias/model_target_approved.png`, plus the young dialogue portrait when available. The main-game adult (about 21, bearded) is a separate future set. Never use the superseded adult Canva portrait for new faces.

Health: healthy >70%; strained 40–70%; distressed 15–<40%; critical <15%. Each has an `_ouch` expression (0.35 seconds). Small scrapes/blood only on lower tiers; no gore. Four sets of eight files, all 256×256 RGBA, live at `assets/portraits/elias/hud/young/<look>/<tier>[_ouch].png`.

## Rebuild (Windows)

Work in a writable scratch directory, not this tracked tool folder. Copy these scripts there; Python 3.12 (`py -3.12`) needs Pillow, numpy, opencv. `cutout.py` is reused from the parent tools directory. The current scripts contain the owner's local repo path; adjust when moving the checkout.

1. `py -3.12 prompts.py` writes 32 prompts. Review canon and reference before spending generation calls.
2. `bash batch_young.sh` sequentially invokes the approved Codex CLI image-generation tool using the owner's existing subscription; no paid API. Wait for other Codex tasks, stop on quota. Do not edit a running shell script: Bash can reread it at a new byte offset and run corrupted fragments. Never restart a killed wrapper until its descendants have exited.
3. Review each original at face zoom. Reject older-looking/stubbled faces, garbled anatomy, or wrong identity. No hands are requested in these tight busts. Max three attempts per image.
4. Record the canonical pupil positions in `eyes.json` (`neutral_healthy`: two [x,y] points). `py -3.12 fit.py` applies alpha cutout, similarity alignment, moderate-value lift and 256px crop. Review `fit/report.json`: insufficient ORB inliers require manual eye points, not silent identity alignment. `eyes.json` can contain absolute eye anchors for any image.
5. Review the fitted images on a medallion background. `py -3.12 matrix.py fit hud_matrix.png` makes the 4×8 contact sheet. Write only approved basenames to `approved.txt`, then run `py -3.12 install_reviewed.py`. Do not install unreviewed originals or test fixtures as production art.
6. Godot headless import, then run `test_hud`, `test_ui`, `test_slice_compile`, `test_dialogue`. Logic tests use separate tiny fixtures; `verify_assets.py` separately checks all 32 production files. Keep `hud.png` and `hud_hurt.png` as youthful neutral fallbacks.

Runtime: `scripts/ui/elias_faces.gd`, `manuscript_vitals.gd`. Dialogue uses `assets/portraits/elias/<look>/<expression>.png` when present and otherwise the existing neutral bust. No new dialogue bust variants are implied by the HUD set.
