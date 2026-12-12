# Character art consistency audit — 11 Dec 2026

Scope: every non-archived sheet in `docs/character-bible/` (46 turnarounds, 46 pose sheets, 56 composite charts, 16 creature sheets). Method: contact sheets of each sheet type side by side, visual review. No files changed.

## What is already consistent
- Art style, parchment background, title banner, caption strip and font: the same on every sheet.
- Turnaround order: front, 3/4, side, 3/4 back, back (+ 6th panel). Feet on one ground line.
- Creature turnarounds: 5 views + grey human scale silhouette. Correct by design (no T-pose).
- Elias 16 vs Elias 21, Mira 6 vs 11, Nuccio 10 vs 15, Corrado vs Corrado 1300: same identity and costume across their sets.

## Problems

### 1. T-pose panel (6th turnaround view) — three different poses
| Pose drawn | Characters |
|---|---|
| True T-pose (arms horizontal) — **the standard** | elias, elias_young, mira, mira_young, nuccio, nuccio_young, cecco_young, corrado, costanza, remnant, tomas, anselm (near-T); corrado_1300 one arm only (sling, correct) |
| "Open arms" A-pose, arms 30–45° down, palms out | acquasparta, agnese, bartolo, bernardo, berta, bindo, giacomina, guidaccio, ruggero, vartan, vieri |
| Arms raised up (V) | chiara |
| No T-pose (6th panel is something else) | azarias (revealed-angel form instead) |

Rigging/modelling needs a true T-pose. **12 humans need their turnaround redone** (the A-pose list + chiara), and azarias needs a 7th/replacement T-pose panel.

### 2. Turnaround canvas / framing outliers
- `elias/turnaround.jpg` (21): decorative illuminated border — the only one.
- `bartolo`, `bernardo`, `vartan`: taller canvas (1672×1162) with a palette strip under the figures.
- `mira`, `mira_young`: cropped canvases (1470×1070, 1450×1068) after the silhouette was removed.
- `guidaccio`: figures drawn larger/closer than everyone else (scale reads wrong next to other sheets).
- Props stand in the T-pose panel on some sheets (staff, spear, polearm, spade) — fine, but not uniform.
- Human turnarounds have no height bar or scale figure, so relative heights between characters can't be read from the sheets (creature sheets do have one).

### 3. Pose sheets — four different grids
| Grid | Characters |
|---|---|
| 4×3 | elias, elias_young, mira, mira_young, nuccio, nuccio_young, corrado, corrado_1300, remnant, tomas |
| 6×2 | most newer cast (acquasparta, agnese, azarias, berta, bindo, cecco_young, chiara, costanza, giacomina, guidaccio, ruggero, vieri) |
| 5×2 | all creatures (correct for creatures) |
| 6×2 + a row of heads | bartolo, bernardo, vartan (compensating for missing expression sheets) |
| Irregular / sparse | anselm |

### 4. Composite charts (56 secondary characters)
Uniform with each other (4–5 views, poses, heads, details, palette, motion notes), but **none has a T-pose** and the view count varies (4 vs 5). They are not usable as modelling references until a T-pose turnaround exists.

### 5. Missing dedicated sheets
- bernardo, bartolo, vartan: no expressions, no details.
- giacomina: no details. fulco: expressions only. pietruccio: nothing.
- Pietro, Fra Guglielmo, Fra Ottone, Guardian Angel, St Michael: shared charts only.

## Proposed standard (for regeneration)
- **Turnaround:** 1672×1089, parchment, no border, no palette strip; 6 panels: front, 3/4, side, 3/4 back, back, **true T-pose (arms horizontal, palms down, feet shoulder-width)**; same camera distance for all humans; a 1.70 m grey scale silhouette at the right edge (as creatures already have).
- **Poses:** 1672×1089, 6×2 grid for humans, 5×2 for creatures, no head rows.
- Expressions and details stay separate sheets.

## Regeneration list (priority)
1. Turnarounds with wrong 6th panel: acquasparta, agnese, azarias, bartolo, bernardo, berta, bindo, chiara, giacomina, guidaccio, ruggero, vartan, vieri (13).
2. Turnaround framing: elias (21) border removal; mira / mira_young re-canvas to 1672×1089 (pad, no regeneration needed).
3. Pose grids: the 4×3 group (10), bartolo/bernardo/vartan, anselm — only if a uniform grid matters more than keeping approved art.
4. T-pose turnarounds for the chart-only cast that will be modelled in 3D (on demand, not all 56).

## Pass 2 — full-resolution anomaly check (11 Dec 2026)
Six read-only reviewers opened every sheet at full size with zoomed crops. Raw findings per group (file, panel, issue, severity):
- `audit-2026-12-11/A.md` Elias 16/21, Mira 6/11
- `audit-2026-12-11/B.md` Nuccio, Cecco 12, Corrado, Costanza, Remnant, Tomas, Anselm (**nuccio, nuccio_young, cecco_young, corrado details/poses, corrado_1300, anselm: findings lost, re-check pending**)
- `audit-2026-12-11/C.md` newer cast + factions (acquasparta turnaround re-check pending)
- `audit-2026-12-11/D.md` creatures
- `audit-2026-12-11/E.md` charts A–L
- `audit-2026-12-11/F.md` charts M–Z

### High severity
- dragon/sheet.jpg: 8 heads (canon 7 heads, 10 horns, 7 circlets).
- noonday/sheet.jpg: casts a shadow and shows a shadow-double (canon: NO shadow).
- berta: turnaround/details/poses read ~75 (canon ~55–60); expressions read ~60.
- nuccio/chart.jpg vs nuccio/turnaround.jpg: conflicting costumes (vest, no hood vs moss-green hood).
- gemma vs corrado_widow (and lena): near-identical widow template.
- elias_young/heater.jpg: sword drawn in hand while still sheathed at hip.

### Recurring medium issues
- Duplicated props (drawn weapon + same weapon still on belt): tomas, baldo, orsini, mugnaio, nuccio chart, bottini_captain (uncertain), lapo faction.
- Floating/unheld props: crucifixes in creature pose sheets (faceless_child, gaoler, harrower, imp, mocking_choir, noonday, smoke_dog), spears/staffs (gualtieri, azarias, bartolo, catalan sergeant, ruffo).
- Disembodied arms entering panels: gemma, jordi, lupino, wild_man, annuccia, giacomina_pietro.
- Heeled/laced modern-looking shoes vs turnshoe rule: acquasparta, agnese, azarias, berta, bindo, ruggero, vieri (+ soldiers' boots: bernardo, guidaccio, vartan — rule scope to decide).
- Gold/heraldry against canon: guidaccio, ruggero; vieri expressions red band.
- Side flips (armbands, surcoat halves, scar): arrigo, cecco chart, nuccio chart, pandolfo, corrado scar vs README.
- Creature scale vs canon: asmodeus, gaoler, hound, legion, palestrina_one, accuser, lying_spirit.
- Look-alikes: clergy (penitentiary, roman_priest, rector, matteo, necromancer, hovhannes not Armenian), Bice vs cortona_people, Guardian Angel vs St Michael faces, smoke_dog vs hound.
- Others: smoke_dog 5–6 legs (crouch pose), ciuto arm attached at lower back, wrong_bird back views drawn as fronts, abaddon locusts missing tail, shadow_elias off-model reference.
