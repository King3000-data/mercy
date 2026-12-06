# MERCY — church and crucifix accuracy (Tuscany, c.1300)

Owner: Agent CHURCH. Rule 9 applies: no pews, no altar tabernacle, no source later than 1300 used as authority.
Later works (Sarum Customary, modern rubrics, Fortescue) appear only as secondary context and are marked that way.

## 1. Crucifixes: the decisions

| Question | Decision | Basis |
|---|---|---|
| Type | **Christus patiens**: dead, eyes closed, head fallen onto His right shoulder, body swung in a curve. | Tuscan painted crosses from Giunta Pisano (c.1250) onward. Cimabue, Arezzo (c.1268–71) and Santa Croce (c.1280s). Giotto, Santa Maria Novella (c.1290–95). |
| Nails: 3 or 4 | **Carved corpora have 3 nails, feet crossed right over left.** The painted cross is Cimabue's real panel, so it keeps the four nails he painted. | The three-nail type came into Tuscan sculpture with Nicola Pisano: Pisa Baptistery pulpit Crucifixion, 1260, and the Lucca Duomo Deposition lunette, c.1270. Giovanni Pisano's wooden crucifixes (1280s–1300s) and Giotto's Santa Maria Novella cross also have 3 nails. By 1300 a newly carved Tuscan corpus would follow the Pisani. Painted crosses of the previous generation still show four nails, often on a suppedaneum (Giunta, Coppo, Cimabue Arezzo). |
| Crown of thorns | **None, on every crucifix.** | It is absent from the Tuscan painted and carved crosses of the 13th c. (Giunta, Coppo, Cimabue, Giotto SMN, the Pisani). It becomes usual on Italian crucifixes later, in the 14th c. |
| Perizoma | Linen loincloth slung low and diagonally, higher on His left hip and knotted on His right, with the loose end hanging down the right thigh. The hem falls above the knees. | Follows the Cimabue/Giotto cloth. Painted white linen with a gilt line, as on polychrome corpora. |
| Side wound | **His right side**, below the right breast, with a short run of blood. | John 19:34 does not say which side; the right side is the constant medieval convention (cf. Ezek 47:1, the *vidi aquam* tradition). All the Tuscan crosses listed above show it there. |
| Titulus | A board above the head reading **HIC EST IHESVS NAZARENVS REX IVDEORVM**. | This is the inscription on Cimabue's Arezzo cross (Matt 27:37 combined with John 19:19). The game uses it rather than the bare abbreviation "INRI", which is much commoner later. |
| Hair | Long hair and beard. | Same as all the models above. |

## 2. Inventory of every cross and crucifix in the game

| # | Where | What it is now | Code | Screenshot |
|---|---|---|---|---|
| 1 | Church triumphal arch (hangs on chains) | Cimabue's Arezzo *croce dipinta*. Real public-domain image (Wikimedia Commons; credited in `game/CREDITS.md`) on a cross-shaped panel with apron and terminals. Four nails, as painted. | `church.js` (existing build, unchanged) | `cr_game_church_family.png` |
| 2 | High altar, on the mensa between the two candlesticks | Gilt-copper altar cross on a lathe foot, with titulus plate, trefoil-square terminals and a **gilt corpus**. The corpus is the same sculpted figure scaled to 0.2 m. | `CRUCIFIX.altar()`, placed in `church.js` (it replaced the earlier bare cross) | `cr_altar.png`, `cr_altar_closeup_ingame.png` |
| 3 | Every checkpoint wayside cross (8 shrines from `act1.js`) | Chestnut post and beam on a two-step stone base, with a painted titulus. Carved polychrome **corpus** (3 nails, perizoma, side wound) under a gabled board roof. | `CRUCIFIX.wayside()`, called from `game.js buildShrine` (the box-and-sphere corpus is gone; the lantern is kept) | `cr_wayside_wood.png`, `cr_game_wayside_road.png` |
| 3b | "the gallows cross" and "the hermit's cross" | Same build in weathered stone (high-country crosses). | `kind:"stone"`, matched on the shrine name | `cr_wayside_stone.png` |
| 4 | Chapel tower and gable (`world.js cross()`) | Plain Latin cross with no corpus. Correct for a roof or bell-cote finial. | `world.js` (WORLD owns placement; unchanged) | — |
| 5 | Churchyard grave markers (`world.js`, 9 crosses) | Plain wooden crosses. Acceptable, though most graves of the poor c.1300 were unmarked or carried only a small wooden cross. | unchanged | — |
| 6 | Memorial in the woods (candle, chalice, small cross) | Plain cross. Acceptable. | unchanged | — |
| 7 | "Calvary at Dawn" summit: three tall plain crosses | **Possible anachronism (flagged, not changed).** Calvary groups and Sacri Monti are 15th–16th c. In 1300 a hilltop would carry one cross. Recommendation for WORLD/lead: keep only the centre cross, or make it a single `CRUCIFIX.wayside({kind:"stone",roof:false,h:5})`. | `world.js:754` | — |
| 8 | Paternoster UI (`game.js` rosary panel) | A small 2D pendant cross. A plain cross at that size is fine; paternoster cords c.1300 often had no cross at all. | unchanged | — |
| — | Anselm's cross / processional cross | **No such object exists in the code yet.** If one is added, use `CRUCIFIX.altar()` on a staff for the processional cross, or `CRUCIFIX.corpus(h,"gilt")`. | — | — |

### How the sculpted corpus is built (`game/v3/crucifix.js`)
- **Rig:** the UAL "SuperHero" base body, the same rig and model as every actor (credits are already in CREDITS.md). It is posed bone by bone in world axes:
  - pelvis swings to His right, chest comes back to centre;
  - arms are levelled on the beam by a small solver, palms turned out, fingers curled;
  - head falls forward onto the right shoulder;
  - knees bent, right leg crossed over the left, feet pointed down and laid one on the other.
- **Bake:** the pose is CPU-skinned **once** into static geometry. The long hair and beard are driven by the body's skeleton, so they fit the head.
- **Perizoma:** a cloth shell wrapped over the posed hips (radii sampled from the body itself), with folds, an uneven hem and the hanging knot end.
- **Cost:** about 12.4k vertices, baked in ~50 ms on first use. Every crucifix shares the one geometry and one material set (wood, stone or gilt). Each costs 3–4 draws plus tiny nail and blood meshes. There are no per-frame updates.

## 3. Sources

**Pre-1300 primary sources**
- Innocent III, *De sacro altaris mysterio*, II.21 (c.1198), *PL* 217: cross between two candles on the altar.
- Lateran IV (1215), canon 20: Eucharist and chrism kept *sub fideli custodia clavibus adhibitis* (under lock).
- Durandus, *Rationale divinorum officiorum* (c.1286–91), 1.3 (images, veils) and 6.27 (Lent).
  - Secondary summary: New Liturgical Movement, "Durandus on Lenten veils" (2018), newliturgicalmovement.org/2018/02/durandus-on-lenten-veils.html.

**Works of art (all pre-1300)**
- Giunta Pisano, crucifixes (S. Domenico, Bologna; S. Maria degli Angeli, Assisi), c.1250.
- Coppo di Marcovaldo, Crucifix, San Gimignano, c.1261.
- Nicola Pisano, Pisa Baptistery pulpit (1260), Crucifixion relief, with three nails.
- Cimabue, Crucifix, San Domenico, Arezzo, c.1268–71: titulus text, four nails.
- Giotto, Crucifix, Santa Maria Novella, Florence, c.1290–95: three nails, feet crossed, no crown of thorns.

**Images**
- The only bitmap used is `game/v3/art/church/cross_cimabue.jpg`. It is public domain (Wikimedia Commons) and already credited in `game/CREDITS.md`.
- The wayside and altar corpora use no images; their textures are procedural canvas noise.

**Verification limits**
- `web_extract` was unavailable in this session, so the source checks rest on search snippets and standard art-historical references.
- I read the Arezzo titulus, the curve and the four nails directly off the bundled photograph.

## 4. Still open in this document
Not yet written: the furnishings and liturgical-night section (Host and reservation, lamp, veils, bell portent, font and stoup, screens).
- See the Agent CHURCH report for status.
- Leaning: Lent, before Passion Sunday. Images veiled per Durandus, the Lenten veil before the sanctuary, the Host reserved in the locked wall aumbry with its lamp. The bells are **not** silent then (they fall silent only from the Gloria of Holy Thursday), so story.js:199 / game.js:1091 have to change.
