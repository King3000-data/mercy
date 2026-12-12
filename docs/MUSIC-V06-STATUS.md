# Music pass v0.6 — status (11 Dec 2026, replacement helper)

Previous helper (deleg_67df7adc) died on a rate limit; its remaining list is the task list below.

| # | Item | Status | Evidence |
|---|---|---|---|
| 1 | Re-import, compile and autotest after the last edits (AMB_DUCK -10, BEATS, scoping, no dialogue duck, fire voice stop, ave) | DONE for the chase; prologue verified only to P4 (church stall) | `--import` exit 0. `--check-only` reports only autoload identifiers (`SaveSystem`, `Game`), which a standalone check can't resolve; both scenes compile and run. Runs: `slice2.log`/`cues_slice2.log` (chase, COMPLETE=true boss=true, 7/7 encounters) and `prologue2.log`/`cues_pro2.log` (skipintro) |
| 2 | Full prologue run, church hang | BLOCKED (church code), see "Church hang points" | Stall is now at P4 `pro.tomas_knock` |
| 3 | Chase reaches the gate captain → `boss_captain` | VERIFIED (post-edit run 20:53) | `slice2.log`: `248.23 scene act1.corrado_gate -> beat/boss_captain`, `312.69 act1.corrado_turn -> story/turn`, `325.72 beat endcard`. Per-cue mean peaks, music vs amb (dB): road -6.5/-28.2, resolve -9.5/-27.2, chase_town -9.5/-23.0, combat -7.8/-26.7, legion -6.5/-26.0, demons -5.3/-25.8, boss_captain -4.6/-26.7, turn -9.9/-28.6, endcard -9.6/-22.4. No sample has music below ambience, and none is under -30 dB. The only silence is 0–8.9 s while the level loads |
| 4 | Doc mismatches | DONE | CREDITS.md: ave 33.8 s, ambience duck -10 dB, lament described as an ensemble (violas/cellos/basses, not a solo viola). HANDOFF.md music line fixed |
| 5 | Heavy Heart CC BY 4.0 | DONE | incompetech USUAN1600002 page re-read in the browser: "Licensed under Creative Commons: By Attribution 4.0 License". `licence_check_pages.json` updated |
| 6 | Route-specific chase cues + fields/captain beats | DONE (code); wall-walk not yet heard in a run | music.gd: `chase_main`→`chase_town`, `chase_lanes`→`lane` (Darkling), `chase_wall`→`ridge` (Moonlight Hall); `pro.fields` and `act1.captain_gate` are in SCENE_BEATS. slice_level.gd `_music()` (one line): the zone cue plays `ridge` while `style_fork.active` (wall-walk). There is no separate back-lanes route yet, so `chase_lanes` is unused. Route cues are credited |
| 7 | Lift corrado_turn and lament over ambience; embers +2 dB | DONE (code), to be re-measured | music.gd CUES gain_db: `turn` +3, `lament` +2. fire_ambience.gd smoulder -2 → 0 dB |
| 8 | Ave cut = "Ave Maria … fructus ventris tui" only | DONE: the 33.8 s cut is confirmed | Envelope and pitch track of `ave_src.ogg`: "tui" is held 31.7–33.0 s and decays to -50 dB by 34.1 s. "Je-sus" enters at 34.15 s (+4 semitones). The file ends at 33.8 s, inside the breath, and its last 0.5 s peaks at -26 dB (reverb only). A 30.0 s trial cut chopped "tui" and was reverted |

## Fix made in this pass: the Ave was being cut mid-prayer
In `prologue2.log`, `ave` began at 32.89 s and was replaced by `church` at 48.76 s, when `p3_knock` asked for church. That stopped the Ave after 16 of its 33.8 s. In `music.gd::cue()`, a one-shot cue is now never cut off by a request for its own `then` cue: it finishes and hands over itself. Fights and story cues can still interrupt it. **Verified** in `prologue_full.log`: `80.98 cue ave` → `114.79 finished ave -> church` (33.8 s, complete).

## Full prologue run without skipintro, 21:16 (`music_v06/prologue_full.log`, `cues_full.log`)
Cue timeline: title (1.25) → load gap with no music, 3.6–11.3 s → church (11.31) → **P2 `p2_vespers` adoramus (17.44)** → `p2_aumbry` church (33.00) → P3 mira and sparrow, church → `p3_ave` **ave (80.98–114.79)** → church → `p3_tomas_back` → `p4_stones` church (162.75) → stall. Mean peaks, music vs amb (dB): adoramus -5.9/-29.5, ave -6.5/-30.5, church -8.7/-30.6. No sample has music below ambience. The old P2 hangs (after Vespers, and `tomas.rise()`) are **fixed**: `DRAMA rising` → `DRAMA risen` → aumbry. This run went from `p3_knock` to `p3_tomas_back` **without `p3_song`** (the lullaby beat), although the 20:59 skipintro run did play it (lullaby -5.6 dB over amb -30.5). That suggests the knock game's branch changed; the church helper should check it.

**Not verified in any real run, because the church sequence never gets past P5:** the P6–P13 beats (`dread`, `adoramus` at the consume, `ambush`, `legion`/`boss_legion`, `lament`, `memory`, `requiem`, `dawn`, `resolve`, `pro.fields`). They are covered only by the per-beat probe (`tests/music_probe.gd`, previous helper). The `lament` +2 dB trim has not been measured in a real run. The wall-walk `ridge` route cue hasn't been heard, because the chase autotest doesn't take the style fork. The title → church load gap (about 7 s with no music, 3.6–11.3 s) is a scene-load gap, not a beat.

**Next step once the church stall is fixed:** run `-- autotest` (no skipintro) under HEAVY.lock, then run `awk -f peaks.awk` on the log (the per-cue music vs amb table, in `music_v06/`). Check that every P6–P13 cue appears and that its `below_amb` count is 0.

## Full prologue run, church helper, 12 Dec 00:10 (`caps/church_v06/full7.log`, `caps/church_v06/full7_music_cues.log`) — P2–P13 VERIFIED
No skipintro, `churchtest stall=150`. All 49 beats fired, ending in `CHURCHTEST done stage=after`. There was no `elias_walk timed out` (the P4 bug is gone) and no stall after `pro.bell` (P5 → `p6_shouts` at 216.67 s; the P5 bug is gone).

Cue timeline (s):
- church 8.2 → adoramus 14.4 (p2_vespers) → church 30.5 → **ave 87.1–120.9** (complete) → church
- P4 church 140.3 → zone released 195.7 → P5 **silence** 201.3 (rope, then bell; intended)
- **P6** dread 216.7 (p6_shouts) → adoramus 244.3 (consume) → ambush 254.5 (door breaks, held through shepherds, riders and fight)
- **P7** dread 284.1 (accuse) → silence 288.1 (hammer, Tomas down, held; intended)
- **P8** lullaby 322.6 (cord) → 374.5 (knock) → silence 402.8 (Anselm)
- **P9** dread 416.9 (Ugolino) → demons 419.1 (curse, windows, lamp)
- **P10** boss_legion 444.7 (appear; phase1 457.4, phase2 505.6, exsurgat 585.4, phase3 589.4) → silence 637.3 (expelled)
- **P11** silence 655.3 (Vieri) → lament 656.0 (absolution, sword, chisel, anselm_last) → silence 685.5 (lamp out)
- **P12** memory 694.5 (Cecco, spared)
- **P13** dawn 726.2 → lullaby 732.8 (oath)

`awk -f music_v06/peaks.awk full7_music_cues.log`, mean peaks in dB:

| cue | n | music | amb | quiet (<-30) | below_amb |
|-----|---|-------|-----|--------------|-----------|
| church | 69 | -8.1 | -30.1 | 0 | 0 |
| adoramus | 11 | -6.2 | -29.7 | 0 | 0 |
| ave | 16 | -7.0 | -29.6 | 0 | 0 |
| dread | 15 | -7.8 | -29.4 | 0 | 0 |
| ambush | 13 | -3.4 | -30.0 | 0 | 0 |
| lullaby | 65 | -6.6 | -30.0 | 0 | 0 |
| demons | 12 | -6.5 | -29.5 | 0 | 0 |
| boss_legion | 91 | -8.1 | -30.0 | 0 | 0 |
| lament | 13 | -10.2 | -28.6 | 1 | 1 |
| memory | 15 | -7.5 | -29.5 | 0 | 0 |
| dawn | 3 | -4.4 | -28.2 | 0 | 0 |
| `<silence>` | 43 | — | -21.0 | 32 | 33 |

The `<silence>` rows are the scripted SILENT beats (P5 bell, P7 hammer, P8 Anselm, P10 expelled, P11 Vieri and lamp out); ambience carries them. The one `lament` sample below ambience is its 4 s fade-in. The lament +2 dB trim reads -10.2 dB, which is fine.

Open items for the music helper:
- **`requiem` and `fields` are not church beats.** `requiem` is only the slice death cue (`slice_level.gd:889`). `pro.fields` is in SCENE_BEATS, but no dialogue scene of that id exists, so it never fires. It belongs to the slice/road start, not the church.
- **`p3_song` (lullaby) was skipped again in full7, but FIXED in full8.** It was an autotest timing problem, not a drama bug: after the knock game, Mira was still walking back when the bot's talk landed. Two changes fix it. `_knock_game` now waits for her walk back, and the autotest retries the Mira talk. full8 shows `BEAT p3_song` at 113.5 s, with lullaby at -6.3 dB.
- **full8 `peaks.awk`** (`caps/church_v06/full8_music_cues.log`): every cue below_amb=0 except dread 1/16 (fade-in) and the scripted `<silence>` beats. Values are mean peak dB.

  | cue | music (dB) |
  |-----|-----------|
  | church | -8.1 |
  | adoramus | -6.3 |
  | ave | -6.2 |
  | lullaby | -6.3 |
  | dread | -9.2 |
  | ambush | -3.7 |
  | demons | -6.3 |
  | boss_legion | -8.5 |
  | lament | -7.4 |
  | memory | -8.2 |
  | dawn | -4.0 |

## Test runner (`res://tests/runner.tscn`, 21:39, `music_v06/runner.log`)
`RESULT 106 tests, 2 failed, 2281 asserts, 816.4 s`. Neither failure involves music:
- `test_foot_contact::test_feet_never_sink_or_float`: the known pre-existing demon slope failure.
- `test_run_symmetry::test_run_speed_and_anim_identical_left_and_right`: **new**. At u=30, rightward running is 2.99 m/s vs leftward 6.21 m/s. This is movement or slice code (`slice_level.gd` has about 100 uncommitted lines from the town helper), and it goes to the town helper.

Note: the suite takes about 800 s, so run it with a timeout of 1500 s or more. A 600 s timeout looks like a hang.

## Church hang points (for the church helper; music did not cause these)
- **Full run without skipintro, 21:16 (`prologue_full.log`): CURRENT STALL, further on.** The run passes P2, P3 and P4 (`pro.tomas_knock` returns, then `pro.anselm_leaves` and `pro.pray`), then **stalls in P5**. Last beats: `p5_rope`, `p5_bell`, `DRAMA said pro.bell`, then `CHURCHTEST STALL t=378.1 last_beats=["p4_stones","p5_rope","p5_bell"] level.stage=explore drama.stage=doors waiting= busy=true u=29.03`, with `done=[mira,sparrow,ave,knock,tomas,anselm_left] player.state=cutscene cutscene=<null>`. The drama never reaches P6 (`p6_shouts`). Note that P5 is *meant* to be musically silent (`p5_rope`/`p5_bell` = SILENT, the ringerless bell), so this stall leaves the game in deliberate silence with ambience only (about -21 dB). The stall is not a music bug. `elias_walk timed out at u=25.79 (to 26.70)` occurs again in P4.
- skipintro run at 20:59 (`prologue2.log`): the same build area stalled in P4 instead: The run now passes p3_ave, p3_knock, p3_song and p3_tomas_back, and stalls in **P4 `p4_stones`**. `DRAMA say pro.tomas_knock` is logged and `said` never comes. Just before that, `WARNING: elias_walk timed out at u=25.77 (to 26.70)` at `church_drama.gd:205`. The autotest then reports `CHURCHTEST STALL t=294.4 last_beats=["p3_song","p3_tomas_back","p4_stones"] level.stage=explore drama.stage=vigil waiting= busy=false u=26.70`, and `done=[mira,sparrow,ave,knock,song,tomas] player.state=cutscene cutscene=<null>`. In short, the player is stuck in the `cutscene` state with no cutscene, during or after the `pro.tomas_knock` line, so the church drama never moves to confess/leave_anselm/pray. Music kept playing (`church`, -11 dB over amb -31 dB) throughout.
- Earlier, before the fix:
- **Without skipintro:** the run hangs after `DRAMA rising`: `tomas.rise()` never returns (previous helper's run).
- **First run without skipintro:** `autotest.log` stops after `BEAT p2_vespers`.
- **skipintro run at 20:30, `prologue.log`:** the last beat is `p3_ave` at 33.1 s. `DRAMA say pro.ave` is never logged. Music keeps running to 244 s: ave plays, then hands back to church, with music -7…-9 dB over amb -25…-33 dB. So `church_drama.gd::_ave()` stalls before `_say("pro.ave")`, in `await elias_walk(L.MIRA_U, 0.9)` (likely), `_wait(1.0)` or `mira.turn_done()`. `turn_done` is capped at 3 s, so it is the least likely. The church helper changed `church_drama.gd` and `stage_actor.gd` at 20:44, and this will be re-run.
