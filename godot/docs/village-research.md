# Monteriggioni in 1300: research notes (Agent ENVIRONMENT)

**User decisions:**
- The opening village **is Monteriggioni itself**. It is no longer the fictional Valcorvo.
- The church is the **real Santa Maria Assunta**.

Each item below is tagged:
- **[K]** known (sourced)
- **[R]** reconstructed (our decision, can change)
- **[X]** removed because it is later than 1300

## Why Monteriggioni
- Siena founded it in 1213–1219 as a frontier castle against Florence. Guelfo da Porcari was podestà, and it was built on Monte Ala along the Via Francigena. [K]
- The wall circuit survives almost complete: about 570 m on the inner line, and 647 m on the OSM outer trace, way 376812997. [K]
- It has two gates and 14 towers today. [K]
- The house plots inside the walls are still the medieval plots, and the church is 13th century. [K]
- This makes it the best-preserved c.1300 Sienese walled village of the right size for the game.

## Sources
- **OpenStreetMap** (ODbL), fetched 2026-12-06.
  - City wall: way 376812997.
  - Church: way 119205979.
  - 32 building footprints inside the walls.
  - Streets: Via Primo Maggio, Piazza Dante Alighieri (formerly Piazza Roma), Via Matteotti, Via del Tricolore, Vicolo Stretto, Via Ava dei Lambardi.
  - Well head node (man_made=water_well).
- **AWS Terrain Tiles** (SRTM / EU-DEM):
  - Local DEM at a 2 m grid, ±400 m.
  - Horizon DEM at a 120 m grid, ±24 km.
- **Church:**
  - BeWeB/CEI census sheet 5421.
  - it.wikipedia, *Chiesa di Santa Maria Assunta (Monteriggioni)*, which cites Moretti–Stopani.
  - monteriggioniturismo.it; monteriggioni.net.
- **Walls and history:**
  - it/en.wikipedia *Monteriggioni*.
  - Comune di Monteriggioni tourist pages: foundation 1213–19; Florentine assaults 1244 and 1254; carbonaie fire ditches, no moat; towers lowered in the 16th c. and rebuilt in the 1920s–30s.
- **Liturgy:** `docs/design/13-liturgy-and-orthodoxy.md` and `12-liturgical-calendar.md`. The prologue falls in Lent, 10–11 March 1300.

## Layout as built (`assets/environment/monteriggioni_1300_layout.json`)

### Frame and terrain
- **Frame:** origin 43.38998 N, 11.22374 E. Godot x = east, z = −north, y = metres above the piazza (266.7 m a.s.l.).
- **Terrain:** the real hilltop DEM (`assets/environment/terrain/monteriggioni_height.r32`). [K]

### Walls and towers
- **Walls:** 104 six-metre segments follow the real OSM wall line (wall height 10 m + merlons). [K line / R height]
- **Towers:** 14 open-backed ("a gola aperta") rectangular towers, as at Monteriggioni.
  - The number matches today's count. [K]
  - Their spacing is evened out, and they stay more than 18 m from the gates. [R]
  - Towers are 16 m + merlons. Their 1300 heights are not recorded, and today's tops are the 1920s rebuild. [R]

### Gates
Both gates sit at the ends of Via Primo Maggio. [K]
- **Porta Franca / Porta Romea:** ESE end, on the road to Siena and Rome.
- **Porta Fiorentina / Porta San Giovanni:** WNW end, on the road to Florence.
- The western gate's rivellino is not modelled; its date is uncertain. [R]

### Church: Santa Maria Assunta
Placed on its real footprint and orientation: the façade faces SSW onto the piazza. Kit piece: `monteriggioni_church_santa_maria_assunta`.

Known features [K]:
- Single nave plus a square scarsella.
- Gabled façade of golden travertine in regular courses.
- Very slightly pointed portal with a Florentine crescent extrados, a Pisan moulded ring and a bare lunette over the architrave.
- Oculus of carved cotto with a ring.
- Two splayed lights with brick archivolts on each flank, and two side portals on the north flank.
- Cotto corbel cornice with small heads on the flanks and the scarsella.
- Late-13th-c. central light and two niches in the scarsella.
- Presbytery raised three steps behind a pointed brick arch.

Removed [X]:
- 18th-c. campanile.
- 15th-c. tabernacles.
- 16th-c. choir.
- 19th-c. lunette barrel vaults (replaced by open trusses [R]).
- Modern altar.

Reconstructed [R]:
- A bell-gable on the nave's east gable for the Sienese bell of 1298/99.
- Both north portals shown open; the date one was blocked is unknown.

### Interior (doc 13)
Fixed furnishings (`sacred_furnishings()`):
- Font near the west door.
- Stoup beside the door.
- **No pews.**
- Low tramezzo with a central doorway and a beam for the painted cross.
- Fixed stone altar with a marble mensa.
- **Locked wall aumbry on the Gospel side**, with a lamp bracket.
- Lenten-veil rod before the altar.

Movable sacred props are `SACRED_*` marker nodes for the props owner:
- altar cross
- **exactly 2** candlesticks
- painted cross
- pyx
- lamp
- veil
- antependium

Our own decision [U]: the font stands on the Gospel side, the stoup on the right of the entrance.

### Houses, piazza and yard
- **Houses:** 57 houses on the real OSM plots. Large modern blocks are split into medieval frontages of 5–9 m. [K plots / R types]
  - Every house type follows the 1300 rules: rubble or ashlar walls, small arched doors, few small shuttered windows (no glass), ground-floor bottega arches, external stone stairs, coppi roofs at about 20°, no chimneys, no balconies, no signage.
- **Piazza:** the well at the modern well-head position [R], gardens (orti) in today's open ground inside the walls [R], and the mason's yard next to the mason's house (story). [R]

### Outside the walls
The plot layout is reconstructed [R]. Land use by slope and aspect follows the Sienese contado.
- Dry-stone **terraces** generated along real contour lines, one every 1.6 m of height: 1,858 wall pieces.
  - Olive on them, with vines on stakes in mixed blocks (*coltura promiscua*).
- **Cereal strips** on the gentler ground: 50 strips, green wheat in March or fallow.
- **Woods** of holm oak and chestnut on the north-facing slopes.
- **7 poderi farmhouses**, each with a threshing floor and a haystack.
- **Cypress** lines along the road up to Porta Franca.
- **Broom** at the foot of the walls.

### Season
The prologue is on 10–11 March:
- Chestnuts and vines are **bare** (the default variants; `*_budding` variants exist for late April).
- Broom has not flowered.
- Olive, holm oak and cypress are in full leaf.

## Backdrop: real places only
- The fictional "Count's castle on a crag" is **removed**, together with the Dracula-like noble villain.
- Line of sight was tested from the walls (eye 15 m above the piazza) on the DEM, with curvature and refraction (`data/landmarks.json`):

| Landmark (1300 state) | Distance | Bearing | Visible |
|---|---|---|---|
| Abbadia a Isola: Romanesque abbey (1001), Sigeric's "Burgenove" [K/U] | 2.7 km | 272° | yes |
| Castel Pietraio: tower-house castle | 4.0 km | 247° | yes |
| Strove: hamlet and church | 4.4 km | 254° | yes |
| San Gimignano: dozens of tower-houses; Torre Grossa under construction (finished 1311) | 17.0 km | 300° | **yes** (+18 m) |
| Colle di Val d'Elsa (Colle Alta) | 9.1 km | 293° | no (−5 m, marginal) |
| Siena: Duomo dome 1264. **No** Torre del Mangia (1338), no Duomo Nuovo, campanile unfinished | 11.8 km | 133° | **no** (−57 m) |
| Montemaggio, Chianti ridges, hill of Poggio Bonizio (razed 1270) | — | — | horizon terrain |

Siena is hidden behind the Montarioso ridge, so it is not placed in the view from the walls.

## History collectibles
These are `Marker3D` nodes in group `history_collectible`, in `scenes/env_test/monteriggioni_1300.tscn`:
- `mon_foundation_1213`
- `mon_peace_1235`
- `mon_bell_1299`
- `mon_siege_bolt_1254`
- `mon_carbonaie`
- `mon_jubilee_1300` (bull *Antiquorum habet*, 22 Feb 1300)
- `mon_francigena`
- `mon_grosso_senese`
- `mon_mason_mark`
- `mon_cistern`

Excluded: Dante's line on Monteriggioni (*Inf.* XXXI), written c.1304–08. It cannot be an in-world object in 1300.

## Open points for DESIGN / lead
- **Crucifix nails conflict:** doc 13 §2.6 says the painted *croce dipinta* has **4 nails** (Cimabue, as painted), while carved corpora have **3 nails**. That is consistent internally, but the standing direction "every crucifix: 3 nails" needs to state that it applies to carved corpora only.
- **Orientation:** the real church faces SSW, not west. Doc 13 §2.1 allows terrain exceptions, so "Gospel side" is defined relative to the altar.
- **Village name:** now Monteriggioni; the agent briefs still mention Valcorvo / St Lucy in places.
