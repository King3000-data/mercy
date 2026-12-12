# Town chase + Corrado pass (helper, 11 Dec 2026) — status checklist

Brief: docs/agent-briefs/demo-gaps-2026-12-11.md + Jared's later note (contrast, fluidity, feet, length).
Captures: C:/Projects/Personal/Games/mercy-workfiles/caps/town/

Layout approved: docs/design/demo-progression.md. The 1295 gate boss is the masked Captain; Corrado's fight moves to the 1300 mill (keep the code and make it relocatable). Route geometry comes AFTER the quality finish.

| # | Item | State | Evidence |
|---|------|-------|----------|
| 1 | Sky: 3 parallax cloud layers, one wind, boiling shapes, moon tops / fire bellies | IN PROGRESS: v2 seq showed thin streaks; retuned to broader masses | clouds1/, clouds2/ (seq 1 s apart) |
| 1b | Roof fire + smoke (FireFX house/smoulder, ray-placed far side of lane) | IN PROGRESS: 7/14 placed; dark shimmer rectangle removed | clouds1/slice_st_150*.png |
| 2 | Buildings/layout audit per station | NOT STARTED (route geometry held) | before/, after1/ |
| 3 | Gauntlet: 7 encounters, waves, 6 kinds incl. torchbearer + fire-pot, shieldbearer, hound (wolf.glb native rig), Legion eyes | CODE DONE, UNVERIFIED in play | auto1/ (pre-new-kinds) |
| 4 | Corrado relocatable to the 1300 mill; Captain at the 1295 gate | NOT STARTED | |
| 5 | Contrast: env 1.0/1.0, mood contrast_damp 0.45, ink 0.62, softer bands | DONE: dark% 20-30 -> 8-13 | after1_sheet.png |
| 5b | Shared lighting (settings.gd): soft-shadow filter per preset, finer fog froxels + filter + temporal reprojection, shadow blur/normal bias | CODE DONE, UNVERIFIED | |
| 6 | Hitches (600-1450 ms spikes at encounter starts; town 26-34 fps on battery) | NOT STARTED | auto1.log |
| 7 | Feet (test_foot_contact) | NOT STARTED | |
| 8 | Length / set pieces | HELD for route layout | |
| 9 | Final autotest walkthrough + tests/runner.tscn | NOT STARTED | |
