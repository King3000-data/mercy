# FIX v0.4b/v0.5 working plan (checkpoint)

Deliverable: builds/MERCY-windows-v0.5-demo.zip (supersedes v0.4b).
Directives (latest win):
- KEEP sky/background look exactly. Brighten town/ground/shadows instead. Target 4 gameplay shots (slices 01/05/06/10): mean lum >= 75, <= 25% px < 30, keep ink+colour.
- Sky: 2-3 cloud layers parallax, slow evolve, same colours.
- Animation audit: pray pose, L/R speed symmetry (step-up overshoot fixed in actor.gd step_credit), foot slide, all states; tests.
- Boss Corrado: fair/readable, telegraphs, punish windows, phase, no glitches; tests.
- Complete demo: wire prologue church (Lent 1300 accurate) etc. Scope found vs shipped.
- MERCY logotype (codex gen, logo.sh running) -> title + end card, shimmer, fade-in, 720p/1080p.
- Smoothness: shader precompile / spawn warm behind loading screen; no hitches.
- Every action L/R in exported build. Power check; perf x3 if AC.

- Buckler (MS I.33, ~32 cm, steel boss, central grip) on left hand; Guard = shield block (frontal, chip/stamina); deflect ~150 ms (spark, clang, hitstop, stagger, punish); unblockable = red flash, dodge. Tests both facings. README/controls/tutorial.
- Sky: 2-3 cloud layers parallax.

Status:
- [x] contrast pass (lum4): a_gate 77.9/23.8%, e_piazza 82.5/19.6%, s06 91.8/19.0%, s10 74.5/18.9% (before 58/42%). Shadow band lifted (painted_core light()), ground flat 1.12, ambient x1.55, fill 0.55, hole emission, bank/hole/frame/cypress/grass pigments lifted, silhouette_mass floor, ink width 1.4 lighter. Sky untouched (adjustment unchanged).
- NOTE: scripts/ui/dialogue_box.gd:931 parse error (not FIX's edit; DRAW in-flight?) breaks compile.
- [x] actor.gd step-up overshoot repaid (step_credit) -> probe L 6.205 / R 6.108 m/s
- [x] logo: logo_a picked (spells MERCY, cross through R) -> assets/ui/title_logo.png via scripts/tools/logo_matte.py; TitleLogo (scripts/ui/title_logo.gd, shaders/ui/gilded_shimmer.gdshader) on menu + SliceHud.end_card; verified 720p/1080p (scratch/fix/v05/title_*.png, end_1080.png). CREDITS pending.
- [x] buckler: Fx.make_buckler (lathed 33 cm dish, steel boss/rim, central grip, shaders/style/buckler_cel.gdshader) on hand_L socket; AnimLayer._guard_ik two-bone IK raises it (face.dot(fwd)=0.97 both facings); PARRY_WINDOW 0.15; block stamina 16+8*(dmg-1), heavy chip 25%; unblockable flag + red flash/tint (Corrado overhead, windup 0.75); Enemy.attack_table() data, min windup 0.45, no move 3x in a row. tests/test_buckler.gd 4/0 (63 asserts). Tutorial/HUD/manuscript strings updated.
