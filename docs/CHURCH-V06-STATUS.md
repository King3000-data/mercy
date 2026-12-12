# Church v0.6 status (church helper, 11 Dec 2026)

Owner files: `godot/scripts/level/church_level.gd`, `church_drama.gd`, `church_shell.gd`, `stage_actor.gd`, `legion_boss.gd`, `scripts/debug/church_autotest.gd`.
Captures: `C:/Projects/Personal/Games/mercy-workfiles/caps/church_v06/`.
Recovered from the dead helper (deleg_11e50e09): `church_shell.gd` written but NOT wired; black silhouette end boxes still in `church_level.gd`; settings.gd shadow atlas quadrants, light_shaft feathering, painted_core band smoothing patched.

| # | Item | State |
|---|------|-------|
| 0 | Prologue autotest hang after "DRAMA rising" | DONE: `caps/church_v06/full6.log`. A full unattended run without skipintro played every beat p2..p13 plus 4 beads and ended `CHURCHTEST done`. Guards: time-bounded walks/turns/waits; autotest watchdog `stall=` (exit 3). |
| 1 | West front + apse east end, no black voids, camera clamp | IN PROGRESS (helper 3, 11 Dec late): set2 reviewed = FAIL. West: raked wall reads as a continuation of the back wall, door is a dark slot at the frame edge (camera clamp kept the camera at u>=4.3). East: the chancel arch stands across the nave edge-on (reads as a pier), the apse is cut by the frame with a black band under the fresco, Elias hidden behind the jamb at u=35. Fix: rake the chancel-arch wall like the west front so arch + apse face the camera; analytic camera clamp from the raked walls' ends; oculus + lantern at the west door. Previous note: `scripts/level/church_ends.gd` (raked west wall + env portal + oak leaves = drama WestDoor; apse, half-dome, fresco on the curved wall, voussoir chancel arch). Black boxes removed (`set1/`). Camera clamp widened to -4..40; ends not yet verified in frame (`set2/` to inspect). DOOR_U 2.0 -> 0.4. |
| 2 | Lighting: smooth pools confirmed in code | NOT VERIFIED this session |
| 3 | Sanctuary: env altar, dossal, candlesticks, prickets | PARTIAL: placed, `set1/church_paint_u33.8.png`; covered by the test below |
| 4 | Nave: env votive stand/stoup/benches/chair/aumbry, lamps on chains with iron brackets | PARTIAL: placed; bell-rope sally, Mira's kneel and spacing NOT STARTED |
| 5 | Elias staff socket + facing | NOT STARTED |
| 6 | Drama P5-P13 staging | NOT STARTED |

Test: `tests/test_church_prologue.gd::test_church_builds_with_lenten_furniture` rewritten for the v0.6 env set. It checks: the env altar is visible; its GLB frontal texture is Lenten violet; the old box frontal is hidden; the dossal is set back behind the mensa; two symmetric low candlesticks; two prickets; crucifix + titulus + corpus; mason's mark; env aumbry; no veils, no flowers. Build fix: duplicate env spawns (candlesticks, prickets) now get unique names, because Godot renamed the second copy to an @-name. Result: PASS, `caps/church_v06/test_church.log` (`RESULT 1 tests, 0 failed, 1164 asserts`).
