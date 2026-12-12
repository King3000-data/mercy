# Town v0.6 quality pass — status (town helper #2, 11 Dec 2026)

Brief: docs/agent-briefs/demo-gaps-2026-12-11.md, docs/design/demo-progression.md. Previous helper's log: docs/../godot/docs/TOWN-CHASE-STATUS.md (died on a rate limit mid lighting diagnosis).
Captures: `C:/Projects/Personal/Games/mercy-workfiles/caps/town_v06/` (older diagnosis: `caps/town/diag1/<toggle>/`).
Capture tool: `scratch/town/v06.sh <outdir> <stations> [toggle] [seq]` (HEAVY.lock, --fullscreen, station_shots).

| # | Item | State | Evidence |
|---|------|-------|----------|
| 1 | Blocky / stair-stepped light | IN PROGRESS | Diagnosis (caps/town/diag1, station 141 foreground strip): squares vanish with `noomni` only; `noshadow`, `nofx`, `scale1` keep them. Root cause: shader light() terms not scaled by omni falloff run in every Forward+ cluster tile the omni touches -> flat square tiles. Fixed in painted_core (foreground lip/opening floor, family 13), foliage_card, silhouette_mass, buckler_cel, drawn_cel(+2s). Debug `smooth_light_probe` removed. After capture pending. |
| 2 | Clouds: soft masses, 2-3 parallax layers, wind | NOT STARTED (prev helper edited drift_clouds / painted_backdrop, unverified) | |
| 3 | Fire: windows/roof holes, glow, embers, smoke | NOT STARTED (prev helper rewrote _raid_fires, unverified) | |
| 4 | Night grading | NOT STARTED | |
| 5 | Ground / grass / brick repetition | NOT STARTED | |
| 6 | Set dressing (trees vs houses + test, HUD canopy, pole, windows, foreground) | NOT STARTED | |
| 7 | Actor separation, hound shading/dissolve, UI safe areas | NOT STARTED | |
| 8 | Gate-captain staging | NOT STARTED | |
| 9 | Enemy density/variety | NOT STARTED (only after 1-8) | |
