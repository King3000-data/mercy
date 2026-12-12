# Church v0.6 status (church helper, 11 Dec 2026)

Owner files: `godot/scripts/level/church_level.gd`, `church_drama.gd`, `church_shell.gd`, `stage_actor.gd`, `legion_boss.gd`, `scripts/debug/church_autotest.gd`.
Captures: `C:/Projects/Personal/Games/mercy-workfiles/caps/church_v06/`.
Recovered from the dead helper (deleg_11e50e09): `church_shell.gd` written but NOT wired; black silhouette end boxes still in `church_level.gd`; settings.gd shadow atlas quadrants, light_shaft feathering, painted_core band smoothing patched.

| # | Item | State |
|---|------|-------|
| 0 | Prologue autotest hang after "DRAMA rising" (music helper bug) | PARTIAL: cause 1 fixed (elias_walk wrote `player.u` only; physics re-derived u from the body each frame so the walk never arrived -> `warp_elias`/`placed=false`, time guards on all walks/turns/`_until_still`); cause 2 fixed (P4 knock dropped `_cut` so Tomas's reply was never advanced); autotest watchdog `stall=` (exit 3 + diagnostics) and auto-quit. Full run: see below |
| 1 | West front + apse east end, no black voids, camera clamp | NOT STARTED |
| 2 | Lighting: smooth pools confirmed in code | NOT STARTED |
| 3 | Sanctuary: mensa, linen, violet antependium, dossal, prickets | NOT STARTED |
| 4 | Nave: bell rope/sally, Madonna mount, lamp bracket, bench/stand, Mira kneel, spacing | NOT STARTED |
| 5 | Elias staff socket + facing | NOT STARTED |
| 6 | Drama P5-P13 staging | NOT STARTED |
