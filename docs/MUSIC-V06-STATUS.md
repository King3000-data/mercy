# Music pass v0.6 — status (11 Dec 2026, replacement helper)

Previous helper (deleg_67df7adc) died on a rate limit; its remaining list is the task list below.

| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | Re-import, compile and autotest after the last edits (AMB_DUCK -10, BEATS, scoping, no dialogue duck, fire voice stop, ave) | IN PROGRESS: waiting for HEAVY.lock (another helper's Godot run) | |
| 2 | Full prologue run, church hang | BLOCKED (church code), see "Church hang points" | `music_v06/prologue.log`, `autotest.log` |
| 3 | Chase reaches the gate captain → `boss_captain` | VERIFIED in the 20:11 run (pre-edit mix), to be re-run | `slice.log` L4104: `243.36 scene act1.corrado_gate -> beat/boss_captain`; peaks music -2.4…-7.1 dB vs amb -18…-28 dB; `COMPLETE=true boss=true` |
| 4 | Doc mismatches | DONE | CREDITS.md: ave 33.8 s, ambience duck -10 dB, lament described as an ensemble (violas/cellos/basses, not a solo viola). HANDOFF.md music line fixed |
| 5 | Heavy Heart CC BY 4.0 | DONE | incompetech USUAN1600002 page re-read in the browser: "Licensed under Creative Commons: By Attribution 4.0 License". `licence_check_pages.json` updated |
| 6 | Route-specific chase cues + fields/captain beats | DONE (code); wall-walk not yet heard in a run | music.gd: `chase_main`→`chase_town`, `chase_lanes`→`lane` (Darkling), `chase_wall`→`ridge` (Moonlight Hall); `pro.fields` and `act1.captain_gate` are in SCENE_BEATS. slice_level.gd `_music()` (one line): the zone cue plays `ridge` while `style_fork.active` (wall-walk). There is no separate back-lanes route yet, so `chase_lanes` is unused. Route cues are credited |
| 7 | Lift corrado_turn and lament over ambience; embers +2 dB | DONE (code), to be re-measured | music.gd CUES gain_db: `turn` +3, `lament` +2. fire_ambience.gd smoulder -2 → 0 dB |
| 8 | Ave cut = "Ave Maria … fructus ventris tui" only | DONE: the 33.8 s cut is confirmed | Envelope and pitch track of `ave_src.ogg`: "tui" is held 31.7–33.0 s and decays to -50 dB by 34.1 s. "Je-sus" enters at 34.15 s (+4 semitones). The file ends at 33.8 s, inside the breath, and its last 0.5 s peaks at -26 dB (reverb only). A 30.0 s trial cut chopped "tui" and was reverted |

## Church hang points (for the church helper; music did not cause these)
- **Without skipintro:** the run hangs after `DRAMA rising`: `tomas.rise()` never returns (previous helper's run).
- **First run without skipintro:** `autotest.log` stops after `BEAT p2_vespers`.
- **skipintro run at 20:30, `prologue.log`:** the last beat is `p3_ave` at 33.1 s. `DRAMA say pro.ave` is never logged. Music keeps running to 244 s: ave plays, then hands back to church, with music -7…-9 dB over amb -25…-33 dB. So `church_drama.gd::_ave()` stalls before `_say("pro.ave")`, in `await elias_walk(L.MIRA_U, 0.9)` (likely), `_wait(1.0)` or `mira.turn_done()`. `turn_done` is capped at 3 s, so it is the least likely. The church helper changed `church_drama.gd` and `stage_actor.gd` at 20:44, and this will be re-run.
