# Character Bible — QA and handoff

## Status (2026-12-08)

Canon per Jared (2026-12-08) and [timeline.md](../design/timeline.md) §3: the **1295 prologue is the demo** (Elias 16 beardless, Mira about 6); the main game is **Lent 1300 to the Easter Vigil** (Elias about 21 with a short real beard, Mira about 11). Mira is a child at both ages. Everything here is a reviewed **draft**, not owner approval.

- Accepted jobs installed: 156. Background queue still pending: **486** jobs (one Codex generation at a time). Jobs that hit the 3-try cap: 0. Produced but not yet reviewed: 2.
- Every Mira image in this pass was zoom-checked at full resolution (torso crops of the 11-year-old turnaround and portrait; the 6-year-old set): flat child's chest, loose child's dress, child proportions. **Pass.**

### Pending queue by group

| Prefix | What | Pending |
|---|---|---|
| `b2_*` | Elias 21 / Mira 6 and 11 sheets | 1 |
| `b3_*` | new revised-story cast (Count Ruggero, Costanza, Guidaccio, Vieri, Monna Berta, Don Bindo, Cecco at 12) | 28 |
| `b5_*` | Tomas at ~40 and Anselm at ~55 (age fix) | 8 |
| `b6_*` | 1300 creature sheets with bearded Elias at 21 as scale figure | 14 |
| `c0_*` | line-ups (1295 prologue, Lent 1300, creatures) | 3 |
| `p05_*` | dedicated creature turnaround/poses/expressions/details | 80 |
| `p1_*` | dedicated sheets: principal/historical/angels | 37 |
| `p2_*` | dedicated sheets: secondary cast | 214 |
| `p4_*` | p4 | 100 |
| `p5_*` | p5 | 1 |

## Lead QA round 2 (Mira ages, Elias b2, Nuccio, Corrado 1300)

- **Mira 6 vs 11 redone.** The old b0/b1 pair both read about 8: both used the full-body Mira portrait as identity reference and the shared art-direction line asked for "heroic, slightly stylised proportions". The new `a2_`/`a4_` jobs use a head-only face crop as reference, explicit height cues against an adult, and a child-only art-direction line. [`mira_young/`](mira_young/) (6: ~1.10 m, ~5 heads, baby-round face, gap tooth, short curls with a stubby braid) and [`mira/`](mira/) (11: ~1.40 m, ~6.25 heads, longer face, waist-length braid) now each have portrait, turnaround, poses, expressions and details from the same identity and costume colours. Every image was zoom-checked: flat child's chest, child proportions. **Pass.** The grey scale silhouette was cropped off both turnarounds.
- **Demo busts rebuilt** from the new portraits: `godot/assets/portraits/mira/` (6) and `mira_11/` (neutral, neutral_blink, hud); new `godot/assets/portraits/nuccio/` (10). `tools/build_halfbody.sh` updated; the previous Mira files are kept in `scratch/charts/busts/old_mira6_v1` and `old_mira11_v1`.
- **Elias 21 (b2)**: [expressions](elias/expressions.jpg), [details](elias/details.jpg) and [moral states](elias/moral_states.jpg) were reviewed and installed (beard real in every head, same face as the portrait). `b2_elias_heater` and `b2_elias_shields` were reworded as costume sheets (calm poses and museum-style object views) after Codex refused "combat maneuvers / functional shield-construction studies".
- **Nuccio** (Corrado's son): [`nuccio_young/`](nuccio_young/) at 10 (1295 gate scene) and [`nuccio/`](nuccio/) at 15 (1300), four sheets plus a portrait each, same face (curls, heavy brows, mole under the left eye). His sling is a medieval leather sling (cords and cradle), never a Y-slingshot. Codex refused a "functional sling and ammunition" once, so it is worded as a shepherd's sling like young David's.
- **Corrado 1300**: [`corrado_1300/`](corrado_1300/), four sheets. An old healed crush injury to the right (sword) arm and shoulder: low right shoulder, the arm carried in a leather arm-sling, the sword on the right hip, fights left-handed. No wound and no blood. The first try showed no readable injury and was rejected.

## Earlier pass: installed, archived, re-queued

**Installed**
- [`elias_young/`](elias_young/): the 12 approved Elias-16 sheets plus the portrait (round `p0`/`a0`), re-captioned "Elias at 16 (prologue, c.1295)".
- [`elias/`](elias/): Elias at 21: [portrait](elias/portrait.jpg), [turnaround](elias/turnaround.jpg), [buckler](elias/buckler.jpg), [combat](elias/combat.jpg), [details](elias/details.jpg), [equipment](elias/equipment.jpg). Poses, expressions, heater, shields, weapons and moral states are still queued (`b2_*`).
- [`mira_young/`](mira_young/) (6) and [`mira/`](mira/) (11): portrait + turnaround each. Poses, expressions and details are queued.
- [`acquasparta/`](acquasparta/) (4 sheets) and [`agnese/`](agnese/) (3 sheets; details queued).

**Archived** (see README, "Archived"): the round-1 Elias set ([`_archive/elias_round1_offage/`](_archive/elias_round1_offage/)), Mira at 9 ([`_archive/mira_9/`](_archive/mira_9/)), the round-1 line-ups ([`_archive/lineups_round1/`](_archive/lineups_round1/)) and the legacy Count Ruggero ([`_archive/ruggero_legacy/`](_archive/ruggero_legacy/)).

**Re-queued / new jobs**
- `b5_tomas_*` (about 40, beard just greying) and `b5_anselm_*` (about 55): the installed sheets read about 50–55 and about 65–70. They stay installed and flagged until the replacements pass review.
- `b6_*_sheet` (14 creature sheets): their scale figure is the beardless 16-year-old Elias, but the creatures belong to Lent 1300. Legion (1295) keeps Elias 16. Elias's Shadow is a faceless silhouette and was not re-queued.
- `b3_*`: new revised-story cast, four sheets each: Count Ruggero of Castelselva (about 43, clean-shaven, in mourning; NOT the old possessed legacy boss), Guidaccio (about 40), Vieri di Neri (about 38), Monna Berta (about 60), Don Bindo (about 35), Cecco at 12 (1295) and Costanza (died aged 6; flashback only; a child like Mira, zoom-check required). That makes 28 jobs. The legacy-look `p4_ruggero_*` jobs were removed.
- `p2_cecco_*` re-aged to 17 (1300) and `p2_ugolino_*` to about 50; `c0_lineup_prologue` re-aged Tomas to 40 and Anselm to 55.
- Codex refuses explicit "strike into an opponent" or weapon-technique instructions (`b2_elias_combat` failed twice before passing; `b2_elias_buckler` passed on its 3rd try). Its refusals still exit with rc=0, so the runner detects them from the missing image, not the exit code.

## Timeline re-check (timeline.md §3 is the single source)

| Character | Timeline | Bible before | Action |
|---|---|---|---|
| Elias | 16 (1295) / 21 (1300) | single age 16 | Split into `elias_young/` + `elias/` |
| Mira | 6 / 11 | 9 | Split into `mira_young/` + `mira/`; Mira-9 archived |
| Tomas | about 40, dies 1295 | about 45; sheets read 50–55 | Re-queued `b5_tomas_*` |
| Anselm | about 55, dies 1295 | 60–65; sheets read 65–70 | Re-queued `b5_anselm_*` |
| Count Ruggero of Castelselva | about 38 / 43; the antagonist behind the antagonists; consents, not possessed | legacy cut boss, about 50, bearded | Old sheet archived; new `b3_ruggero_*` |
| Costanza | died 2 Feb 1295 aged 6 | absent | New record + `b3_costanza_*` |
| Guidaccio, Vieri, Monna Berta, Don Bindo | 35/40, 33/38, 55/60, 35 (1300) | absent | New records + `b3_*` |
| Cecco | 12 / 17, Vieri's nephew | 14 | `b3_cecco_young_*` (12); `p2_cecco_*` re-aged to 17 |
| Pietro | 6 / 11 | 11 | 1300 age unchanged; 1295 age noted |
| Bernardo | 39 (offstage 1295) / 44; bound to the Count by debt | 44 | Role text updated; sheets consistent |
| Corrado / Nuccio | 33/38, 10/15 | 38 / 15 | No change |
| Ugolino | about 45 / 50; the Count's apostate chaplain | about 45, preacher | `p2_ugolino_*` re-aged to 50; role updated |

## Consistency verdicts (side-by-side contact sheets)

| Character | Sheets | Verdict |
|---|---|---|
| Elias 16 | 13 + approved model | **Consistent**: same face, curly dark hair, beardless, brick-red/woad-blue. The buckler and equipment sheets show the gambeson kit by design. The shields sheet has a decorative border (cosmetic only). |
| Elias 21 | 6 | **Consistent**: the same face grown up with a real short beard. The turnaround has a decorative border (cosmetic only). The buckler sheet shows kit stage 2 (gambeson + kettle hat) and no cloak. |
| Mira 6 / Mira 11 | 2 + 2 | **Consistent** with each other (auburn braid, blue ribbon, kerchief, red dress). Both read as the right ages. Zoom check passed. |
| Tomas | 4 | **Off-age**: reads 50–55 against a canon of about 40. Re-queued (`b5`). |
| Anselm | 4 | **Off-age**: reads 65–70 against a canon of about 55. Re-queued (`b5`). |
| Corrado, Bernardo, Bartolo, Vartan | 4 / 2 / 2 / 2 | **Consistent** within each set. |
| Nuccio | 1 chart | Consistent. His curly dark hair resembles Elias's: keep the costume distinct in game. |
| Creature sheets | 15 | The scale figure is Elias 16. That is only correct for Legion; the rest are re-queued (`b6`). |
| Line-ups | — | Round-1 line-ups archived. The new 1295 / 1300 / creature line-ups are queued (`c0`). |

Overview image: [_lineups/consistency_overview.jpg](_lineups/consistency_overview.jpg).

## Portrait busts (game assets, not bible sheets)

- Demo busts: `godot/assets/portraits/elias/` (Elias 16) and `godot/assets/portraits/mira/` (Mira 6), each with `neutral`, `neutral_blink` and `hud` (Elias also `hud_hurt`). They use the same framing as the other busts (eye line about 20% from the top, crop about 9.5× and HUD about 3.55× the eye distance).
- Later-game variants: `godot/assets/portraits/elias_adult/` (21) and `mira_11/` (11). Built by `godot/assets/portraits/tools/build_halfbody.sh` and credited in `godot/CREDITS.md`. Blink frames were zoom-checked (eyes closed, no smears).

## Process notes

- **STOP file created at 03:10.** Two `runner2.sh` instances were running (PIDs 39552 and 29272, started 02:28 and 02:36). Each picks a job, then waits for `tasklist` to show no codex, so they start together: at 03:09:20–21 they ran `b2_elias_details` (try 2) and `b2_elias_expressions` at the same time, which breaks the one-generation-at-a-time rule. Both exit after their current job. **The lead should restart exactly one runner** by deleting `STOP` and launching one `runner2.sh`; the queue resumes where it stopped. The reason is logged in `stop_reason.txt`.
- Review rule: max 3 tries per job; outliers are re-queued under a new job name so the runner's skip logic is not defeated.

## Remaining work

- Review every newly produced image before adding it to `accepted.txt`, then run `install_sel.py <jobs>`, `index_bible.py`, `qa_md.py`, `overview.py` and `verify_bible.py` (scratch `charts/`).
- After the `b5`/`b6` replacements pass review, archive the old Tomas, Anselm and creature sheets.
- Historical/theological review gates listed in the README still stand.
