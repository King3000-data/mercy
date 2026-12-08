# FIX v0.5 report

Deliverable: `builds/MERCY-windows-v0.5.zip`: 699,147,062 B, SHA256 `43489be1800d15fc6ce109c7a1c0c10dd5a656b7c9f85bd1d061cd47c5b61680` (exe `8f8ac7f3…eaa61`, pck `d51f26ea…bfbc7`). Zip test OK. Extracted copy launches and runs autotest with 0 errors. Not committed.

## Verified
- compile_check: 113 scripts, 0 failed.
- Suite: 78 tests, 0 failed (1347 asserts). After that: `test_church_prologue` 1/0 (299 asserts) and `test_buckler` 4/0 (63 asserts).
- Export: 0 errors.
- Exported build, full autotest (`docs/visual-v05.log`): church prologue → street → Corrado → end card. `COMPLETE=true boss=true`, 628 physics checks with 0 penetrations, 613 occlusion checks with 0 failures.
- Perf on AC (1600×900, scale 0.77): avg 10.42 ms, p95 13.34 ms. Target was ≤16.6 / <18.
- Shots: `docs/shots/release-v05/` (9 church shots, 14 slice shots).

## Done
- **Buckler** (Jared: "Elias needs a shield to deflect attacks with")
  - Model: c.1300 sword-and-buckler as in MS I.33. Lathed 33 cm dish with a steel boss and rolled rim, plus a central grip bar. Drawn-cel shader (`shaders/style/buckler_cel.gdshader`). Held on the `hand_L` socket.
  - Guard pose: generic two-bone arm IK (`AnimLayer._guard_ik`, needs only upperarm_l/lowerarm_l/hand_l). It raises the buckler in front of the chest with the face toward the enemy. Measured face·fwd = 0.97 facing both left and right.
  - Block: frontal hits only. Costs 16 + 8·(dmg−1) stamina. Heavy blows chip 25% of their damage and can never deal the killing blow. Running out of stamina breaks the guard.
  - Deflect: guard raised ≤150 ms before the hit. Spark, clang, 110 ms hitstop and a buckler flash; the attacker staggers and a punish window opens.
  - Unblockable attacks: data flag, plus a red flash/tint and a red spark burst during the wind-up. Corrado's overhead is unblockable with a 0.75 s wind-up.
  - Applies to every enemy via `Enemy.attack_table()`.
  - Tests: `tests/test_buckler.gd` covers attachment and size; block, chip, deflect, late-guard-is-block, unblockable and from-behind cases, each run against a spearman and Corrado facing L and R; Corrado's telegraph; the guard pose facing L and R.
  - Text updated: tutorial toasts, the HUD controls card, the manuscript menu and the README.
- **Corrado fairness:** attacks are now data. Wind-ups ≥0.45 s, recovery ≥0.55 s, and no move three times in a row.
- **Church prologue** (`scenes/church/church_level.tscn`, `scripts/level/church_level.gd`):
  - Opens on "New game". Thursday 10 March 1300, before Passiontide, so nothing is veiled.
  - Beats: the Mass ends with "Benedicamus Domino" → Mira at her mother's votive candle → Tomas and the mason's mark → optional confession (no box, which matches 1300) → prayer before the altar → the bell → two Remnant thieves (buckler tutorial) → Anselm → out the door to the street slice.
  - Furniture: violet frontal, hanging crucifix with corpus and INRI titulus, aumbry with a burning lamp, holy-water stoup.
  - Dialogue keys `pro.*` are in `data/dialogue/en/slice.json`.
  - Autotest: `scripts/debug/church_autotest.gd`.
- **Clouds:** `painted_backdrop.gdshader` splits the painting into a near-static gradient and cloud detail. The detail sits in 3 height bands at 0.45×, 1× and 1.8× speed, with slow value-noise opacity breathing.
  - Colour check against the v0.4 frame: mean RGB within 0.4 at t = 0 / 120 / 600 / 1800 s; histogram distance ≤0.018; no seam column jump (max 7.9 vs 6.0 in the reference). Vision review: same palette, no banding or ghosting.
- **Town brightening, lum4:**
  - Mean luminance 74–92 (v0.4: 40–61).
  - Pixels below 30: 19–24% (v0.4: 37–52%).
  - The sky's colours are untouched.
- **Also:** logotype (menu and end card), CREDITS entries, removed the temporary `steps` meta from `actor.gd`, and README `docs/fix-v05-README.txt`.

## Open / not done
- v0.4b carry-overs not re-measured this pass: stride probe, slide metric, prayer animation polish, shader warm-up hitch. Single `proc` spikes of about 300 ms appear in the log at area transitions; p99 is 18.4 ms.
- Church art is procedural geometry with the painted look. Mira and Tomas use the 3D NPC models (DRAW owns the portraits).
- The buckler is checked in idle and guard only. Attack, roll and run were not checked for clipping by eye.
