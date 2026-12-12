# MERCY level design sheets: MANIFEST

Every planned image, written before generation so work can resume. Source of truth: `_tools/plan.py`; status lives in `_tools/state.json`; this file and `index.html` are rebuilt by `_tools/build_docs.py` after every image.

- Resume: `cd docs/design/level-sheets/_tools && python runner.py` (one Codex generation at a time; skips finished images; create `_tools/STOP` to halt).
- Status: `planned` = not yet made; `generated` = made, not yet reviewed; `ok` = reviewed (no people/creatures, period, no gibberish, nothing cropped); `redo` = rejected, will regenerate; `failed` = two attempts gave no image.
- Rules: no people, animals or monsters; every overview in a NO FLAMES (`_calm`) and WITH FLAMES (`_fire`) version, the fire one made from the calm one as reference. 1300 areas: calm = intact before the raid. Objects: plain light-grey background, front + 3/4 (+ `_fire` for things that burn).
- Sacred images (painted cross, altar cross corpus, Madonna panel) are depicted art, not figures, and follow docs/church-accuracy.md.
- Map labels are drawn in code from the legend below (the generator only places digits).

**Progress: 31 / 453 images** (updated 2026-12-11 23:06).

## 00_town_1295 — Monteriggioni: the whole walled town (1295) (4/4)

Legend: 1 Porta Fiorentina (north gate); 2 Porta Romea (south gate); 3 Main street; 4 Piazza and well; 5 Santa Maria Assunta; 6 Back lanes and cistern; 7 Wall-walk and towers; 8 Castellan's house; 9 Kitchen gardens inside the walls; 10 Fields and farms beyond the north gate.

- [x] `00_town_1295/map_calm.jpg` — Masterplan map of Monteriggioni: the whole walled town (1295) — **ok**
- [x] `00_town_1295/map_fire.jpg` — Masterplan map of Monteriggioni: the whole walled town (1295) — **ok**
- [x] `00_town_1295/aerial_calm.jpg` — Aerial 3/4 view of the whole of Monteriggioni: the whole walled town (1295) — **ok**
- [x] `00_town_1295/aerial_fire.jpg` — Aerial 3/4 view of the whole of Monteriggioni: the whole walled town (1295) — **ok**

## 01_church — Santa Maria Assunta: church, sanctuary, crypt (1295) (14/14)

Legend: 1 West door and holy-water stoup; 2 Nave with wall benches; 3 Lenten veil; 4 Sanctuary and high altar; 5 Wall aumbry and lamp; 6 Sacristy; 7 Bell-tower stair; 8 Crypt stair and crypt; 9 Churchyard.
Fire note: crypt: stone vault cannot burn; the fire version shows torches, candle prickets and a brazier, with smoke and burning debris falling down the stair.

- [x] `01_church/map_calm.jpg` — Masterplan map of Santa Maria Assunta: church, sanctuary, crypt (1295) — **ok**
- [x] `01_church/map_fire.jpg` — Masterplan map of Santa Maria Assunta: church, sanctuary, crypt (1295) — **ok**
- [x] `01_church/elev_a_calm.jpg` — Side elevation panel 1/2: the west door and holy-water stoup, the nave with wall benches and frescoed walls — **ok**
- [x] `01_church/elev_a_fire.jpg` — Side elevation panel 1/2: the west door and holy-water stoup, the nave with wall benches and frescoed walls — **ok**
- [x] `01_church/elev_b_calm.jpg` — Side elevation panel 2/2: the Lenten veil, the sanctuary with the altar and aumbry, the sacristy door and the bell-tower stair; the crypt shown in section below — **ok**
- [x] `01_church/elev_b_fire.jpg` — Side elevation panel 2/2: the Lenten veil, the sanctuary with the altar and aumbry, the sacristy door and the bell-tower stair; the crypt shown in section below — **ok**
- [x] `01_church/aerial_calm.jpg` — Aerial 3/4 view of the whole of Santa Maria Assunta: church, sanctuary, crypt (1295) — **ok**
- [x] `01_church/aerial_fire.jpg` — Aerial 3/4 view of the whole of Santa Maria Assunta: church, sanctuary, crypt (1295) — **ok**
- [x] `01_church/int_nave_calm.jpg` — Interior: nave. The nave seen side-on: timber truss roof, lime-washed walls with faded fresco bands, wall benches, the west door with the stoup, candle prickets — **ok**
- [x] `01_church/int_nave_fire.jpg` — Interior: nave. The nave seen side-on: timber truss roof, lime-washed walls with faded fresco bands, wall benches, the west door with the stoup, candle prickets — **ok**
- [x] `01_church/int_sanctuary_calm.jpg` — Interior: sanctuary. The sanctuary: the violet Lenten veil drawn back, stone altar on a step with three white linen cloths and violet frontal, small altar cross — **ok**
- [x] `01_church/int_sanctuary_fire.jpg` — Interior: sanctuary. The sanctuary: the violet Lenten veil drawn back, stone altar on a step with three white linen cloths and violet frontal, small altar cross — **ok**
- [x] `01_church/int_crypt_calm.jpg` — Interior: crypt. The small Romanesque crypt under the sanctuary: low groin vaults on squat columns with simple cushion capitals, a plain stone altar, niches, wo — **ok**
- [x] `01_church/int_crypt_fire.jpg` — Interior: crypt. The small Romanesque crypt under the sanctuary: low groin vaults on squat columns with simple cushion capitals, a plain stone altar, niches, wo — **ok**

## 02_piazza — The piazza (1295) (6/6)

Legend: 1 Church facade; 2 Wellhead; 3 Market stalls; 4 Main street exit (route 3a); 5 Back-lane exit (route 3b); 6 Stair to the wall-walk (route 3c); 7 Houses round the piazza; 8 Wayside shrine.

- [x] `02_piazza/map_calm.jpg` — Masterplan map of The piazza (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)
- [x] `02_piazza/map_fire.jpg` — Masterplan map of The piazza (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)
- [x] `02_piazza/elev_calm.jpg` — Side elevation panel 1/1: the church facade on the left, the piazza with the wellhead and stalls in the middle, the three route exits on the right — **ok**
- [x] `02_piazza/elev_fire.jpg` — Side elevation panel 1/1: the church facade on the left, the piazza with the wellhead and stalls in the middle, the three route exits on the right — **ok**
- [x] `02_piazza/aerial_calm.jpg` — Aerial 3/4 view of the whole of The piazza (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)
- [x] `02_piazza/aerial_fire.jpg` — Aerial 3/4 view of the whole of The piazza (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)

## 03_main_street — Main street, route 3a (1295) (7/8)

Legend: 1 Piazza end; 2 Shop fronts; 3 Timber balconies; 4 Smithy; 5 Covered passage; 6 Overturned cart; 7 Side door to back lanes; 8 Approach to the Porta Fiorentina.

- [x] `03_main_street/map_calm.jpg` — Masterplan map of Main street, route 3a (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)
- [x] `03_main_street/map_fire.jpg` — Masterplan map of Main street, route 3a (1295) — **generated** — drew a separate wall enclosing the area (it lies inside the round town)
- [x] `03_main_street/elev_a_calm.jpg` — Side elevation panel 1/2: from the piazza end: shop fronts, balconies, the smithy — **ok**
- [x] `03_main_street/elev_a_fire.jpg` — Side elevation panel 1/2: from the piazza end: shop fronts, balconies, the smithy — **ok**
- [x] `03_main_street/elev_b_calm.jpg` — Side elevation panel 2/2: the covered passage, the cart, the last houses and the Porta Fiorentina tower at the right edge — **ok**
- [x] `03_main_street/elev_b_fire.jpg` — Side elevation panel 2/2: the covered passage, the cart, the last houses and the Porta Fiorentina tower at the right edge — **generated**
- [x] `03_main_street/aerial_calm.jpg` — Aerial 3/4 view of the whole of Main street, route 3a (1295) — **generated**
- [ ] `03_main_street/aerial_fire.jpg` — Aerial 3/4 view of the whole of Main street, route 3a (1295) — **planned**

## 04_back_lanes — Back lanes and cistern, route 3b (1295) (0/8)

Legend: 1 Lane from the piazza; 2 Kitchen gardens; 3 Cistern and its cross; 4 Wall shrine; 5 Stepped lane; 6 Ruined shed (secret); 7 Collapsed lane (chisel gate); 8 Exit to the north gate.

- [ ] `04_back_lanes/map_calm.jpg` — Masterplan map of Back lanes and cistern, route 3b (1295) — **planned**
- [ ] `04_back_lanes/map_fire.jpg` — Masterplan map of Back lanes and cistern, route 3b (1295) — **planned**
- [ ] `04_back_lanes/elev_a_calm.jpg` — Side elevation panel 1/2: the lane from the piazza, the kitchen gardens and the cistern with its cross — **planned**
- [ ] `04_back_lanes/elev_a_fire.jpg` — Side elevation panel 1/2: the lane from the piazza, the kitchen gardens and the cistern with its cross — **planned**
- [ ] `04_back_lanes/elev_b_calm.jpg` — Side elevation panel 2/2: the stepped lane, the wall shrine, the ruined shed and the collapsed lane, ending at the north gate — **planned**
- [ ] `04_back_lanes/elev_b_fire.jpg` — Side elevation panel 2/2: the stepped lane, the wall shrine, the ruined shed and the collapsed lane, ending at the north gate — **planned**
- [ ] `04_back_lanes/aerial_calm.jpg` — Aerial 3/4 view of the whole of Back lanes and cistern, route 3b (1295) — **planned**
- [ ] `04_back_lanes/aerial_fire.jpg` — Aerial 3/4 view of the whole of Back lanes and cistern, route 3b (1295) — **planned**

## 05_wall_walk — Wall-walk and towers, route 3c (1295) (0/10)

Legend: 1 Stair up from the piazza; 2 First tower (climb); 3 Wall-walk; 4 Hoarding; 5 Second tower; 6 Gap in the walkway (vault gate); 7 Tower over the north gate.

- [ ] `05_wall_walk/map_calm.jpg` — Masterplan map of Wall-walk and towers, route 3c (1295) — **planned**
- [ ] `05_wall_walk/map_fire.jpg` — Masterplan map of Wall-walk and towers, route 3c (1295) — **planned**
- [ ] `05_wall_walk/elev_a_calm.jpg` — Side elevation panel 1/2: the stair up, the first open-backed tower with its ladders, the wall-walk — **planned**
- [ ] `05_wall_walk/elev_a_fire.jpg` — Side elevation panel 1/2: the stair up, the first open-backed tower with its ladders, the wall-walk — **planned**
- [ ] `05_wall_walk/elev_b_calm.jpg` — Side elevation panel 2/2: the hoarding, the gap in the walkway, the second tower and the tower over the north gate — **planned**
- [ ] `05_wall_walk/elev_b_fire.jpg` — Side elevation panel 2/2: the hoarding, the gap in the walkway, the second tower and the tower over the north gate — **planned**
- [ ] `05_wall_walk/aerial_calm.jpg` — Aerial 3/4 view of the whole of Wall-walk and towers, route 3c (1295) — **planned**
- [ ] `05_wall_walk/aerial_fire.jpg` — Aerial 3/4 view of the whole of Wall-walk and towers, route 3c (1295) — **planned**
- [ ] `05_wall_walk/int_tower_calm.jpg` — Interior: tower. Inside an open-backed square wall tower: stacked timber floors with ladders and trapdoors, arrow slits, a rope hoist, crossbow racks empty, vie — **planned**
- [ ] `05_wall_walk/int_tower_fire.jpg` — Interior: tower. Inside an open-backed square wall tower: stacked timber floors with ladders and trapdoors, arrow slits, a rope hoist, crossbow racks empty, vie — **planned**

## 06_gate — Porta Fiorentina, gate and gatehouse (1295) (0/8)

Legend: 1 Gate yard; 2 Gate tower; 3 Gate passage and doors; 4 Portcullis; 5 Guardroom (gatehouse); 6 Castellan's key board; 7 Road north outside the gate.

- [ ] `06_gate/map_calm.jpg` — Masterplan map of Porta Fiorentina, gate and gatehouse (1295) — **planned**
- [ ] `06_gate/map_fire.jpg` — Masterplan map of Porta Fiorentina, gate and gatehouse (1295) — **planned**
- [ ] `06_gate/elev_calm.jpg` — Side elevation panel 1/1: the gate yard, the gatehouse, the gate tower with the passage, and the road outside the walls — **planned**
- [ ] `06_gate/elev_fire.jpg` — Side elevation panel 1/1: the gate yard, the gatehouse, the gate tower with the passage, and the road outside the walls — **planned**
- [ ] `06_gate/aerial_calm.jpg` — Aerial 3/4 view of the whole of Porta Fiorentina, gate and gatehouse (1295) — **planned**
- [ ] `06_gate/aerial_fire.jpg` — Aerial 3/4 view of the whole of Porta Fiorentina, gate and gatehouse (1295) — **planned**
- [ ] `06_gate/int_gatehouse_calm.jpg` — Interior: gatehouse. Inside the gatehouse guardroom: stone vault, a hearth, a table and benches, a key board on the wall, the portcullis winch with its drum and — **planned**
- [ ] `06_gate/int_gatehouse_fire.jpg` — Interior: gatehouse. Inside the gatehouse guardroom: stone vault, a hearth, a table and benches, a key board on the wall, the portcullis winch with its drum and — **planned**

## 07_fields — Fields beyond the walls (1295) (0/8)

Legend: 1 Road from the gate; 2 Wayside cross; 3 Vine rows; 4 Haystacks; 5 Farmhouse and barn; 6 Olive grove; 7 Fork in the road (riders vanish).

- [ ] `07_fields/map_calm.jpg` — Masterplan map of Fields beyond the walls (1295) — **planned**
- [ ] `07_fields/map_fire.jpg` — Masterplan map of Fields beyond the walls (1295) — **planned**
- [ ] `07_fields/elev_a_calm.jpg` — Side elevation panel 1/2: the road coming down from the gate, the wayside cross, vine rows — **planned**
- [ ] `07_fields/elev_a_fire.jpg` — Side elevation panel 1/2: the road coming down from the gate, the wayside cross, vine rows — **planned**
- [ ] `07_fields/elev_b_calm.jpg` — Side elevation panel 2/2: the haystacks, the farmhouse and barn, the olive grove and the dark fork in the road — **planned**
- [ ] `07_fields/elev_b_fire.jpg` — Side elevation panel 2/2: the haystacks, the farmhouse and barn, the olive grove and the dark fork in the road — **planned**
- [ ] `07_fields/aerial_calm.jpg` — Aerial 3/4 view of the whole of Fields beyond the walls (1295) — **planned**
- [ ] `07_fields/aerial_fire.jpg` — Aerial 3/4 view of the whole of Fields beyond the walls (1295) — **planned**

## 08_dawn_graves — Dawn: the graves by the church (1295) (0/6)

Legend: 1 Church side door; 2 Two fresh graves; 3 Older graves; 4 Churchyard wall; 5 Cypress; 6 Way to the piazza.
Fire note: calm = peaceful pink dawn, town intact; fire = the same dawn with the town behind still burning and smoking.

- [ ] `08_dawn_graves/map_calm.jpg` — Masterplan map of Dawn: the graves by the church (1295) — **planned**
- [ ] `08_dawn_graves/map_fire.jpg` — Masterplan map of Dawn: the graves by the church (1295) — **planned**
- [ ] `08_dawn_graves/elev_calm.jpg` — Side elevation panel 1/1: the church side wall, the churchyard with the graves and the cypress — **planned**
- [ ] `08_dawn_graves/elev_fire.jpg` — Side elevation panel 1/1: the church side wall, the churchyard with the graves and the cypress — **planned**
- [ ] `08_dawn_graves/aerial_calm.jpg` — Aerial 3/4 view of the whole of Dawn: the graves by the church (1295) — **planned**
- [ ] `08_dawn_graves/aerial_fire.jpg` — Aerial 3/4 view of the whole of Dawn: the graves by the church (1295) — **planned**

## 09_hub — Monteriggioni hub (1300) (0/8)

Legend: 1 Porta Romea (south gate); 2 Porta Fiorentina (north gate); 3 Piazza; 4 Santa Maria Assunta; 5 Smithy and shrine; 6 Castellan's quarters; 7 Burnt houses by the church; 8 Back lanes; 9 Wall-walk; 10 Road to the terraces.

- [ ] `09_hub/map_calm.jpg` — Masterplan map of Monteriggioni hub (1300) — **planned**
- [ ] `09_hub/map_fire.jpg` — Masterplan map of Monteriggioni hub (1300) — **planned**
- [ ] `09_hub/elev_a_calm.jpg` — Side elevation panel 1/2: from the Porta Romea along the main street to the piazza and church — **planned**
- [ ] `09_hub/elev_a_fire.jpg` — Side elevation panel 1/2: from the Porta Romea along the main street to the piazza and church — **planned**
- [ ] `09_hub/elev_b_calm.jpg` — Side elevation panel 2/2: from the church past the smithy shrine and back lanes to the Porta Fiorentina — **planned**
- [ ] `09_hub/elev_b_fire.jpg` — Side elevation panel 2/2: from the church past the smithy shrine and back lanes to the Porta Fiorentina — **planned**
- [ ] `09_hub/aerial_calm.jpg` — Aerial 3/4 view of the whole of Monteriggioni hub (1300) — **planned**
- [ ] `09_hub/aerial_fire.jpg` — Aerial 3/4 view of the whole of Monteriggioni hub (1300) — **planned**

## 10_terraces — Terraces and farms (1300) (0/10)

Legend: 1 Path down from the gate; 2 Terrace walls; 3 Vines; 4 Olive terraces; 5 Farmhouse; 6 Monna Lena's hut; 7 Threshing floor and haystacks; 8 Stream ford (staff vault).

- [ ] `10_terraces/map_calm.jpg` — Masterplan map of Terraces and farms (1300) — **planned**
- [ ] `10_terraces/map_fire.jpg` — Masterplan map of Terraces and farms (1300) — **planned**
- [ ] `10_terraces/elev_a_calm.jpg` — Side elevation panel 1/2: the path down from the walls, terrace walls, vines and the farmhouse — **planned**
- [ ] `10_terraces/elev_a_fire.jpg` — Side elevation panel 1/2: the path down from the walls, terrace walls, vines and the farmhouse — **planned**
- [ ] `10_terraces/elev_b_calm.jpg` — Side elevation panel 2/2: the olive terraces, Monna Lena's hut, the threshing floor and the ford — **planned**
- [ ] `10_terraces/elev_b_fire.jpg` — Side elevation panel 2/2: the olive terraces, Monna Lena's hut, the threshing floor and the ford — **planned**
- [ ] `10_terraces/aerial_calm.jpg` — Aerial 3/4 view of the whole of Terraces and farms (1300) — **planned**
- [ ] `10_terraces/aerial_fire.jpg` — Aerial 3/4 view of the whole of Terraces and farms (1300) — **planned**
- [ ] `10_terraces/int_hut_calm.jpg` — Interior: hut. Inside Monna Lena's poor one-room stone hut: hearth on the floor, cooking pot, a straw pallet, a chest, a loom, hanging herbs, a small wooden cro — **planned**
- [ ] `10_terraces/int_hut_fire.jpg` — Interior: hut. Inside Monna Lena's poor one-room stone hut: hearth on the floor, cooking pot, a straw pallet, a chest, a loom, hanging herbs, a small wooden cro — **planned**

## 11_mill — Mill on the Staggia (1300) (0/10)

Legend: 1 Ford (from the terraces); 2 Mill yard (boss arena); 3 Mill house; 4 Waterwheel; 5 Mill race and sluice; 6 Weir; 7 Granary; 8 Path to the woods.

- [ ] `11_mill/map_calm.jpg` — Masterplan map of Mill on the Staggia (1300) — **planned**
- [ ] `11_mill/map_fire.jpg` — Masterplan map of Mill on the Staggia (1300) — **planned**
- [ ] `11_mill/elev_a_calm.jpg` — Side elevation panel 1/2: the ford with stepping stones, willows and reeds, and the riverbank path — **planned**
- [ ] `11_mill/elev_a_fire.jpg` — Side elevation panel 1/2: the ford with stepping stones, willows and reeds, and the riverbank path — **planned**
- [ ] `11_mill/elev_b_calm.jpg` — Side elevation panel 2/2: the mill yard, the mill house, the waterwheel and the race — **planned**
- [ ] `11_mill/elev_b_fire.jpg` — Side elevation panel 2/2: the mill yard, the mill house, the waterwheel and the race — **planned**
- [ ] `11_mill/aerial_calm.jpg` — Aerial 3/4 view of the whole of Mill on the Staggia (1300) — **planned**
- [ ] `11_mill/aerial_fire.jpg` — Aerial 3/4 view of the whole of Mill on the Staggia (1300) — **planned**
- [ ] `11_mill/int_mill_calm.jpg` — Interior: mill. Inside the mill: the great wooden gear wheels and the shaft from the waterwheel, two millstones with the hopper and grain chute, sacks, a ladder — **planned**
- [ ] `11_mill/int_mill_fire.jpg` — Interior: mill. Inside the mill: the great wooden gear wheels and the shaft from the waterwheel, two millstones with the hopper and grain chute, sacks, a ladder — **planned**

## 12_charcoal_woods — Charcoal woods of the Montagnola (1300) (0/8)

Legend: 1 Path from the hub; 2 Charcoal platforms and kilns; 3 Lupino's hut; 4 Wood stacks; 5 Ridge wall (climb gate); 6 Ridge path; 7 Bear's den; 8 Path to the gorge.

- [ ] `12_charcoal_woods/map_calm.jpg` — Masterplan map of Charcoal woods of the Montagnola (1300) — **planned**
- [ ] `12_charcoal_woods/map_fire.jpg` — Masterplan map of Charcoal woods of the Montagnola (1300) — **planned**
- [ ] `12_charcoal_woods/elev_a_calm.jpg` — Side elevation panel 1/2: the path into the woods, the charcoal platforms, Lupino's hut — **planned**
- [ ] `12_charcoal_woods/elev_a_fire.jpg` — Side elevation panel 1/2: the path into the woods, the charcoal platforms, Lupino's hut — **planned**
- [ ] `12_charcoal_woods/elev_b_calm.jpg` — Side elevation panel 2/2: the ridge wall, the rocky outcrops and the bear's den cave mouth — **planned**
- [ ] `12_charcoal_woods/elev_b_fire.jpg` — Side elevation panel 2/2: the ridge wall, the rocky outcrops and the bear's den cave mouth — **planned**
- [ ] `12_charcoal_woods/aerial_calm.jpg` — Aerial 3/4 view of the whole of Charcoal woods of the Montagnola (1300) — **planned**
- [ ] `12_charcoal_woods/aerial_fire.jpg` — Aerial 3/4 view of the whole of Charcoal woods of the Montagnola (1300) — **planned**

## 13_abbey — Abbadia a Isola (1300) (0/14)

Legend: 1 Gatehouse on the Via Francigena; 2 Abbey church; 3 Cloister; 4 Scriptorium; 5 Guest house (refugees); 6 Herb garden; 7 Postern (monk's trust); 8 Well.

- [ ] `13_abbey/map_calm.jpg` — Masterplan map of Abbadia a Isola (1300) — **planned**
- [ ] `13_abbey/map_fire.jpg` — Masterplan map of Abbadia a Isola (1300) — **planned**
- [ ] `13_abbey/elev_a_calm.jpg` — Side elevation panel 1/2: the Via Francigena road, the gatehouse and the guest house — **planned**
- [ ] `13_abbey/elev_a_fire.jpg` — Side elevation panel 1/2: the Via Francigena road, the gatehouse and the guest house — **planned**
- [ ] `13_abbey/elev_b_calm.jpg` — Side elevation panel 2/2: the abbey church facade and side, the cloister, the herb garden and the postern — **planned**
- [ ] `13_abbey/elev_b_fire.jpg` — Side elevation panel 2/2: the abbey church facade and side, the cloister, the herb garden and the postern — **planned**
- [ ] `13_abbey/aerial_calm.jpg` — Aerial 3/4 view of the whole of Abbadia a Isola (1300) — **planned**
- [ ] `13_abbey/aerial_fire.jpg` — Aerial 3/4 view of the whole of Abbadia a Isola (1300) — **planned**
- [ ] `13_abbey/int_cloister_calm.jpg` — Interior: cloister. The abbey cloister: round-arched arcade on paired columns, the cloister garth with a well, timber lean-to roofs. — **planned**
- [ ] `13_abbey/int_cloister_fire.jpg` — Interior: cloister. The abbey cloister: round-arched arcade on paired columns, the cloister garth with a well, timber lean-to roofs. — **planned**
- [ ] `13_abbey/int_church_calm.jpg` — Interior: church. Inside the Romanesque abbey church: nave with round arches on piers, timber roof, apse with stone altar on steps with linen cloths and violet  — **planned**
- [ ] `13_abbey/int_church_fire.jpg` — Interior: church. Inside the Romanesque abbey church: nave with round arches on piers, timber roof, apse with stone altar on steps with linen cloths and violet  — **planned**
- [ ] `13_abbey/int_scriptorium_calm.jpg` — Interior: scriptorium. The scriptorium: sloped writing desks under round-arched windows, book chests, inkhorns and quills, a lectern, parchment drying on frames — **planned**
- [ ] `13_abbey/int_scriptorium_fire.jpg` — Interior: scriptorium. The scriptorium: sloped writing desks under round-arched windows, book chests, inkhorns and quills, a lectern, parchment drying on frames — **planned**

## 14_cave — Cave by the chestnuts (1300) (0/10)

Legend: 1 Flooded fields (will-o'-wisps); 2 Ditch path; 3 Chestnut grove; 4 Cave mouth; 5 Cave chamber; 6 Back passage.
Fire note: cave interior and the flooded fields cannot burn in the rain; the fire versions show torches, a brazier and lanterns lit in the rain with smoke and embers, and the chestnut grove's dry undergrowth burning near the mouth.

- [ ] `14_cave/map_calm.jpg` — Masterplan map of Cave by the chestnuts (1300) — **planned**
- [ ] `14_cave/map_fire.jpg` — Masterplan map of Cave by the chestnuts (1300) — **planned**
- [ ] `14_cave/elev_a_calm.jpg` — Side elevation panel 1/2: the flooded fields and the ditch path — **planned**
- [ ] `14_cave/elev_a_fire.jpg` — Side elevation panel 1/2: the flooded fields and the ditch path — **planned**
- [ ] `14_cave/elev_b_calm.jpg` — Side elevation panel 2/2: the chestnut grove and the cave mouth, with the cave chamber in section — **planned**
- [ ] `14_cave/elev_b_fire.jpg` — Side elevation panel 2/2: the chestnut grove and the cave mouth, with the cave chamber in section — **planned**
- [ ] `14_cave/aerial_calm.jpg` — Aerial 3/4 view of the whole of Cave by the chestnuts (1300) — **planned**
- [ ] `14_cave/aerial_fire.jpg` — Aerial 3/4 view of the whole of Cave by the chestnuts (1300) — **planned**
- [ ] `14_cave/int_cave_calm.jpg` — Interior: cave. Inside the hiding cave: dry limestone chamber with low ceiling, straw bedding piles, sacks, a water jar, a small wooden cross propped in a niche — **planned**
- [ ] `14_cave/int_cave_fire.jpg` — Interior: cave. Inside the hiding cave: dry limestone chamber with low ceiling, straw bedding piles, sacks, a water jar, a small wooden cross propped in a niche — **planned**

## 15_rocca — Rocca Vecchia camp (1300) (0/12)

Legend: 1 Cart track; 2 Outer ruined wall; 3 Camp with tents; 4 Picket line; 5 Ruined keep; 6 Hall; 7 Undercroft stair; 8 Lookout.
Fire note: undercroft: stone vault cannot burn; fire version shows torches and a brazier with smoke.

- [ ] `15_rocca/map_calm.jpg` — Masterplan map of Rocca Vecchia camp (1300) — **planned**
- [ ] `15_rocca/map_fire.jpg` — Masterplan map of Rocca Vecchia camp (1300) — **planned**
- [ ] `15_rocca/elev_a_calm.jpg` — Side elevation panel 1/2: the cart track, the outer ruined wall and the camp with tents — **planned**
- [ ] `15_rocca/elev_a_fire.jpg` — Side elevation panel 1/2: the cart track, the outer ruined wall and the camp with tents — **planned**
- [ ] `15_rocca/elev_b_calm.jpg` — Side elevation panel 2/2: the keep, the hall and the undercroft in section, the lookout — **planned**
- [ ] `15_rocca/elev_b_fire.jpg` — Side elevation panel 2/2: the keep, the hall and the undercroft in section, the lookout — **planned**
- [ ] `15_rocca/aerial_calm.jpg` — Aerial 3/4 view of the whole of Rocca Vecchia camp (1300) — **planned**
- [ ] `15_rocca/aerial_fire.jpg` — Aerial 3/4 view of the whole of Rocca Vecchia camp (1300) — **planned**
- [ ] `15_rocca/int_hall_calm.jpg` — Interior: hall. The ruined Rocca hall used as a camp: half-collapsed timber roof, big hearth, trestle tables, weapon racks with plain spears, sacks, barrels. — **planned**
- [ ] `15_rocca/int_hall_fire.jpg` — Interior: hall. The ruined Rocca hall used as a camp: half-collapsed timber roof, big hearth, trestle tables, weapon racks with plain spears, sacks, barrels. — **planned**
- [ ] `15_rocca/int_undercroft_calm.jpg` — Interior: undercroft. The undercroft beneath the Rocca: barrel vault, stone piers, damp floor, old barrels, chains, a chest, debris. — **planned**
- [ ] `15_rocca/int_undercroft_fire.jpg` — Interior: undercroft. The undercroft beneath the Rocca: barrel vault, stone piers, damp floor, old barrels, chains, a chest, debris. — **planned**

## 16_gorge — The gorge (1300) (0/8)

Legend: 1 Entry path; 2 Burnt kilns; 3 Ledge hut; 4 Stream; 5 Stony arena (boss); 6 Cliff ledges.
Fire note: the gorge cannot really burn in the fog; the fire version shows the charcoal kilns smouldering and glowing, a burning hut and watch braziers, with smoke mixing into the fog.

- [ ] `16_gorge/map_calm.jpg` — Masterplan map of The gorge (1300) — **planned**
- [ ] `16_gorge/map_fire.jpg` — Masterplan map of The gorge (1300) — **planned**
- [ ] `16_gorge/elev_a_calm.jpg` — Side elevation panel 1/2: the entry path, the burnt kilns and the ledge hut — **planned**
- [ ] `16_gorge/elev_a_fire.jpg` — Side elevation panel 1/2: the entry path, the burnt kilns and the ledge hut — **planned**
- [ ] `16_gorge/elev_b_calm.jpg` — Side elevation panel 2/2: the stream and the stony arena below the cliffs — **planned**
- [ ] `16_gorge/elev_b_fire.jpg` — Side elevation panel 2/2: the stream and the stony arena below the cliffs — **planned**
- [ ] `16_gorge/aerial_calm.jpg` — Aerial 3/4 view of the whole of The gorge (1300) — **planned**
- [ ] `16_gorge/aerial_fire.jpg` — Aerial 3/4 view of the whole of The gorge (1300) — **planned**

## 17_burial — Burial and the road to Siena (1300) (0/6)

Legend: 1 Church side door; 2 Old graves (1295); 3 New graves; 4 Churchyard wall; 5 Porta Romea; 6 Road to Siena.

- [ ] `17_burial/map_calm.jpg` — Masterplan map of Burial and the road to Siena (1300) — **planned**
- [ ] `17_burial/map_fire.jpg` — Masterplan map of Burial and the road to Siena (1300) — **planned**
- [ ] `17_burial/elev_calm.jpg` — Side elevation panel 1/1: the churchyard and graves, the street to the Porta Romea and the road south — **planned**
- [ ] `17_burial/elev_fire.jpg` — Side elevation panel 1/1: the churchyard and graves, the street to the Porta Romea and the road south — **planned**
- [ ] `17_burial/aerial_calm.jpg` — Aerial 3/4 view of the whole of Burial and the road to Siena (1300) — **planned**
- [ ] `17_burial/aerial_fire.jpg` — Aerial 3/4 view of the whole of Burial and the road to Siena (1300) — **planned**

## objects — Meshy-ready isolated objects (0/295)

- [ ] `objects/house_tower_front.png` — front view: a narrow three-storey Tuscan tower-house (casatorre) of coursed honey-coloured stone, smal — **planned**
- [ ] `objects/house_tower_34.png` — 34 view: a narrow three-storey Tuscan tower-house (casatorre) of coursed honey-coloured stone, smal — **planned**
- [ ] `objects/house_tower_fire.png` — fire view: a narrow three-storey Tuscan tower-house (casatorre) of coursed honey-coloured stone, smal — **planned**
- [ ] `objects/house_stone_2storey_front.png` — front view: a two-storey Tuscan town house of rough stone, round-arched ground-floor door, two upper w — **planned**
- [ ] `objects/house_stone_2storey_34.png` — 34 view: a two-storey Tuscan town house of rough stone, round-arched ground-floor door, two upper w — **planned**
- [ ] `objects/house_stone_2storey_fire.png` — fire view: a two-storey Tuscan town house of rough stone, round-arched ground-floor door, two upper w — **planned**
- [ ] `objects/house_plaster_balcony_front.png` — front view: a two-storey town house with ochre lime-plastered upper floor over a stone ground floor, a — **planned**
- [ ] `objects/house_plaster_balcony_34.png` — 34 view: a two-storey town house with ochre lime-plastered upper floor over a stone ground floor, a — **planned**
- [ ] `objects/house_plaster_balcony_fire.png` — fire view: a two-storey town house with ochre lime-plastered upper floor over a stone ground floor, a — **planned**
- [ ] `objects/house_shopfront_front.png` — front view: a two-storey stone town house with a wide round-arched shop opening on the ground floor fi — **planned**
- [ ] `objects/house_shopfront_34.png` — 34 view: a two-storey stone town house with a wide round-arched shop opening on the ground floor fi — **planned**
- [ ] `objects/house_shopfront_fire.png` — fire view: a two-storey stone town house with a wide round-arched shop opening on the ground floor fi — **planned**
- [ ] `objects/house_small_cottage_front.png` — front view: a small one-storey rough-stone cottage with a single wooden door, one small window and a t — **planned**
- [ ] `objects/house_small_cottage_34.png` — 34 view: a small one-storey rough-stone cottage with a single wooden door, one small window and a t — **planned**
- [ ] `objects/house_small_cottage_fire.png` — fire view: a small one-storey rough-stone cottage with a single wooden door, one small window and a t — **planned**
- [ ] `objects/house_corner_passage_front.png` — front view: a two-storey stone house bridging a lane with a round-arched covered passage (sottopasso)  — **planned**
- [ ] `objects/house_corner_passage_34.png` — 34 view: a two-storey stone house bridging a lane with a round-arched covered passage (sottopasso)  — **planned**
- [ ] `objects/house_corner_passage_fire.png` — fire view: a two-storey stone house bridging a lane with a round-arched covered passage (sottopasso)  — **planned**
- [ ] `objects/smithy_front.png` — front view: a medieval village smithy: low stone building with an open front under a timber lean-to ro — **planned**
- [ ] `objects/smithy_34.png` — 34 view: a medieval village smithy: low stone building with an open front under a timber lean-to ro — **planned**
- [ ] `objects/smithy_fire.png` — fire view: a medieval village smithy: low stone building with an open front under a timber lean-to ro — **planned**
- [ ] `objects/farmhouse_front.png` — front view: a 13th-century Tuscan stone farmhouse with an outside stone stair to the upper living floo — **planned**
- [ ] `objects/farmhouse_34.png` — 34 view: a 13th-century Tuscan stone farmhouse with an outside stone stair to the upper living floo — **planned**
- [ ] `objects/farmhouse_fire.png` — fire view: a 13th-century Tuscan stone farmhouse with an outside stone stair to the upper living floo — **planned**
- [ ] `objects/barn_front.png` — front view: a rustic stone and timber barn with a wide wooden door and a terracotta roof, hay visible  — **planned**
- [ ] `objects/barn_34.png` — 34 view: a rustic stone and timber barn with a wide wooden door and a terracotta roof, hay visible  — **planned**
- [ ] `objects/barn_fire.png` — fire view: a rustic stone and timber barn with a wide wooden door and a terracotta roof, hay visible  — **planned**
- [ ] `objects/hut_poor_stone_front.png` — front view: a poor peasant's one-room stone hut with a thatched lean-to and a low wooden door — **planned**
- [ ] `objects/hut_poor_stone_34.png` — 34 view: a poor peasant's one-room stone hut with a thatched lean-to and a low wooden door — **planned**
- [ ] `objects/hut_poor_stone_fire.png` — fire view: a poor peasant's one-room stone hut with a thatched lean-to and a low wooden door — **planned**
- [ ] `objects/charcoal_hut_front.png` — front view: a charcoal-burner's conical hut of leaning poles covered with turf and bark, low doorway — **planned**
- [ ] `objects/charcoal_hut_34.png` — 34 view: a charcoal-burner's conical hut of leaning poles covered with turf and bark, low doorway — **planned**
- [ ] `objects/charcoal_hut_fire.png` — fire view: a charcoal-burner's conical hut of leaning poles covered with turf and bark, low doorway — **planned**
- [ ] `objects/castellan_house_front.png` — front view: a fortified stone house of the castellan with a small square tower, round-arched door with — **planned**
- [ ] `objects/castellan_house_34.png` — 34 view: a fortified stone house of the castellan with a small square tower, round-arched door with — **planned**
- [ ] `objects/castellan_house_fire.png` — fire view: a fortified stone house of the castellan with a small square tower, round-arched door with — **planned**
- [ ] `objects/granary_shed_front.png` — front view: a small timber granary shed raised on stone mushroom posts, plank walls, tiled roof — **planned**
- [ ] `objects/granary_shed_34.png` — 34 view: a small timber granary shed raised on stone mushroom posts, plank walls, tiled roof — **planned**
- [ ] `objects/granary_shed_fire.png` — fire view: a small timber granary shed raised on stone mushroom posts, plank walls, tiled roof — **planned**
- [ ] `objects/wall_tower_front.png` — front view: a tall square medieval curtain-wall tower of grey-ochre stone, open at the back with timbe — **planned**
- [ ] `objects/wall_tower_34.png` — 34 view: a tall square medieval curtain-wall tower of grey-ochre stone, open at the back with timbe — **planned**
- [ ] `objects/wall_section_front.png` — front view: a straight modular section of a medieval stone curtain wall with rectangular merlons and a — **planned**
- [ ] `objects/wall_section_34.png` — 34 view: a straight modular section of a medieval stone curtain wall with rectangular merlons and a — **planned**
- [ ] `objects/wall_section_hoarding_front.png` — front view: a section of medieval crenellated stone curtain wall with a wooden hoarding gallery built  — **planned**
- [ ] `objects/wall_section_hoarding_34.png` — 34 view: a section of medieval crenellated stone curtain wall with a wooden hoarding gallery built  — **planned**
- [ ] `objects/wall_section_hoarding_fire.png` — fire view: a section of medieval crenellated stone curtain wall with a wooden hoarding gallery built  — **planned**
- [ ] `objects/wall_corner_front.png` — front view: a curved corner section of a medieval stone curtain wall with merlons and a wall-walk — **planned**
- [ ] `objects/wall_corner_34.png` — 34 view: a curved corner section of a medieval stone curtain wall with merlons and a wall-walk — **planned**
- [ ] `objects/town_gate_front.png` — front view: a medieval Tuscan town gate tower (like the Porta Fiorentina of Monteriggioni): square sto — **planned**
- [ ] `objects/town_gate_34.png` — 34 view: a medieval Tuscan town gate tower (like the Porta Fiorentina of Monteriggioni): square sto — **planned**
- [ ] `objects/gatehouse_front.png` — front view: a small stone guardroom gatehouse built against a town wall, one door, small window, tiled — **planned**
- [ ] `objects/gatehouse_34.png` — 34 view: a small stone guardroom gatehouse built against a town wall, one door, small window, tiled — **planned**
- [ ] `objects/gatehouse_fire.png` — fire view: a small stone guardroom gatehouse built against a town wall, one door, small window, tiled — **planned**
- [ ] `objects/portcullis_front.png` — front view: a medieval iron-shod oak portcullis grid with pointed bottom spikes — **planned**
- [ ] `objects/portcullis_34.png` — 34 view: a medieval iron-shod oak portcullis grid with pointed bottom spikes — **planned**
- [ ] `objects/gate_doors_front.png` — front view: a pair of iron-bound oak gate doors with large strap hinges and a wicket door — **planned**
- [ ] `objects/gate_doors_34.png` — 34 view: a pair of iron-bound oak gate doors with large strap hinges and a wicket door — **planned**
- [ ] `objects/gate_doors_fire.png` — fire view: a pair of iron-bound oak gate doors with large strap hinges and a wicket door — **planned**
- [ ] `objects/ruined_keep_front.png` — front view: a roofless ruined square stone keep with broken upper walls, empty window openings and ivy — **planned**
- [ ] `objects/ruined_keep_34.png` — 34 view: a roofless ruined square stone keep with broken upper walls, empty window openings and ivy — **planned**
- [ ] `objects/ruined_wall_front.png` — front view: a broken section of ruined medieval curtain wall with collapsed rubble at its foot — **planned**
- [ ] `objects/ruined_wall_34.png` — 34 view: a broken section of ruined medieval curtain wall with collapsed rubble at its foot — **planned**
- [ ] `objects/timber_walkway_front.png` — front view: a wooden wall-walk section of planks on beams with a simple rail — **planned**
- [ ] `objects/timber_walkway_34.png` — 34 view: a wooden wall-walk section of planks on beams with a simple rail — **planned**
- [ ] `objects/timber_walkway_fire.png` — fire view: a wooden wall-walk section of planks on beams with a simple rail — **planned**
- [ ] `objects/church_whole_front.png` — front view: the small Romanesque parish church of Santa Maria Assunta, Monteriggioni, c.1295: plain st — **planned**
- [ ] `objects/church_whole_34.png` — 34 view: the small Romanesque parish church of Santa Maria Assunta, Monteriggioni, c.1295: plain st — **planned**
- [ ] `objects/church_whole_fire.png` — fire view: the small Romanesque parish church of Santa Maria Assunta, Monteriggioni, c.1295: plain st — **planned**
- [ ] `objects/church_facade_front.png` — front view: a plain Romanesque Tuscan church facade module of coursed stone with a round-arched portal — **planned**
- [ ] `objects/church_facade_34.png` — 34 view: a plain Romanesque Tuscan church facade module of coursed stone with a round-arched portal — **planned**
- [ ] `objects/church_apse_front.png` — front view: a semicircular Romanesque stone apse module with a narrow round-arched window and a half-c — **planned**
- [ ] `objects/church_apse_34.png` — 34 view: a semicircular Romanesque stone apse module with a narrow round-arched window and a half-c — **planned**
- [ ] `objects/bell_tower_front.png` — front view: a small square Romanesque stone bell tower with round-arched belfry openings and a low pyr — **planned**
- [ ] `objects/bell_tower_34.png` — 34 view: a small square Romanesque stone bell tower with round-arched belfry openings and a low pyr — **planned**
- [ ] `objects/bell_tower_fire.png` — fire view: a small square Romanesque stone bell tower with round-arched belfry openings and a low pyr — **planned**
- [ ] `objects/church_door_front.png` — front view: a pair of Romanesque oak church doors with iron straps in a round-arched stone portal — **planned**
- [ ] `objects/church_door_34.png` — 34 view: a pair of Romanesque oak church doors with iron straps in a round-arched stone portal — **planned**
- [ ] `objects/church_door_fire.png` — fire view: a pair of Romanesque oak church doors with iron straps in a round-arched stone portal — **planned**
- [ ] `objects/church_window_front.png` — front view: a narrow round-arched Romanesque splayed stone window with greenish clear glass in lead ca — **planned**
- [ ] `objects/church_window_34.png` — 34 view: a narrow round-arched Romanesque splayed stone window with greenish clear glass in lead ca — **planned**
- [ ] `objects/timber_truss_front.png` — front view: a single medieval timber roof truss (king-post truss) of oak beams for a church nave — **planned**
- [ ] `objects/timber_truss_34.png` — 34 view: a single medieval timber roof truss (king-post truss) of oak beams for a church nave — **planned**
- [ ] `objects/timber_truss_fire.png` — fire view: a single medieval timber roof truss (king-post truss) of oak beams for a church nave — **planned**
- [ ] `objects/abbey_church_front.png` — front view: the Romanesque abbey church of Abbadia a Isola: stone facade with three round arches, smal — **planned**
- [ ] `objects/abbey_church_34.png` — 34 view: the Romanesque abbey church of Abbadia a Isola: stone facade with three round arches, smal — **planned**
- [ ] `objects/cloister_arcade_front.png` — front view: a modular section of a Romanesque cloister arcade: round arches on paired slender columns  — **planned**
- [ ] `objects/cloister_arcade_34.png` — 34 view: a modular section of a Romanesque cloister arcade: round arches on paired slender columns  — **planned**
- [ ] `objects/cloister_arcade_fire.png` — fire view: a modular section of a Romanesque cloister arcade: round arches on paired slender columns  — **planned**
- [ ] `objects/altar_front.png` — front view: a free-standing stone altar (mensa on a block base) on one step, covered with three white  — **planned**
- [ ] `objects/altar_34.png` — 34 view: a free-standing stone altar (mensa on a block base) on one step, covered with three white  — **planned**
- [ ] `objects/altar_fire.png` — fire view: a free-standing stone altar (mensa on a block base) on one step, covered with three white  — **planned**
- [ ] `objects/altar_cross_front.png` — front view: a small gilt-copper medieval altar cross on a round foot with a gilt corpus (Christus pati — **planned**
- [ ] `objects/altar_cross_34.png` — 34 view: a small gilt-copper medieval altar cross on a round foot with a gilt corpus (Christus pati — **planned**
- [ ] `objects/pricket_candlestick_front.png` — front view: a tall medieval iron pricket candlestick on three feet with a beeswax candle — **planned**
- [ ] `objects/pricket_candlestick_34.png` — 34 view: a tall medieval iron pricket candlestick on three feet with a beeswax candle — **planned**
- [ ] `objects/altar_candlestick_front.png` — front view: a medieval bronze altar candlestick with a beeswax candle — **planned**
- [ ] `objects/altar_candlestick_34.png` — 34 view: a medieval bronze altar candlestick with a beeswax candle — **planned**
- [ ] `objects/holy_water_stoup_front.png` — front view: a Romanesque carved stone holy-water stoup bowl on a short column — **planned**
- [ ] `objects/holy_water_stoup_34.png` — 34 view: a Romanesque carved stone holy-water stoup bowl on a short column — **planned**
- [ ] `objects/church_bell_front.png` — front view: a medieval bronze church bell, tall 'sugarloaf' profile, hung from a wooden headstock yoke — **planned**
- [ ] `objects/church_bell_34.png` — 34 view: a medieval bronze church bell, tall 'sugarloaf' profile, hung from a wooden headstock yoke — **planned**
- [ ] `objects/wall_aumbry_front.png` — front view: a stone wall aumbry (sacrament niche) with a carved stone frame, a locked iron-bound woode — **planned**
- [ ] `objects/wall_aumbry_34.png` — 34 view: a stone wall aumbry (sacrament niche) with a carved stone frame, a locked iron-bound woode — **planned**
- [ ] `objects/sanctuary_lamp_front.png` — front view: a medieval hanging glass oil lamp in a bronze holder on chains — **planned**
- [ ] `objects/sanctuary_lamp_34.png` — 34 view: a medieval hanging glass oil lamp in a bronze holder on chains — **planned**
- [ ] `objects/croce_dipinta_front.png` — front view: a Tuscan painted wooden crucifix panel (croce dipinta) of c.1290 in the style of Cimabue:  — **planned**
- [ ] `objects/croce_dipinta_34.png` — 34 view: a Tuscan painted wooden crucifix panel (croce dipinta) of c.1290 in the style of Cimabue:  — **planned**
- [ ] `objects/croce_dipinta_fire.png` — fire view: a Tuscan painted wooden crucifix panel (croce dipinta) of c.1290 in the style of Cimabue:  — **planned**
- [ ] `objects/madonna_panel_front.png` — front view: a gold-ground Sienese panel painting of the Madonna and Child in a simple gabled gilt fram — **planned**
- [ ] `objects/madonna_panel_34.png` — 34 view: a gold-ground Sienese panel painting of the Madonna and Child in a simple gabled gilt fram — **planned**
- [ ] `objects/madonna_panel_fire.png` — fire view: a gold-ground Sienese panel painting of the Madonna and Child in a simple gabled gilt fram — **planned**
- [ ] `objects/lenten_veil_front.png` — front view: a violet Lenten veil cloth hung on a wooden rod with rings across a sanctuary — **planned**
- [ ] `objects/lenten_veil_34.png` — 34 view: a violet Lenten veil cloth hung on a wooden rod with rings across a sanctuary — **planned**
- [ ] `objects/lenten_veil_fire.png` — fire view: a violet Lenten veil cloth hung on a wooden rod with rings across a sanctuary — **planned**
- [ ] `objects/lectern_front.png` — front view: a medieval wooden lectern with a sloped top and a closed book — **planned**
- [ ] `objects/lectern_34.png` — 34 view: a medieval wooden lectern with a sloped top and a closed book — **planned**
- [ ] `objects/lectern_fire.png` — fire view: a medieval wooden lectern with a sloped top and a closed book — **planned**
- [ ] `objects/processional_cross_front.png` — front view: a medieval processional cross: small gilt cross with corpus on a long wooden staff — **planned**
- [ ] `objects/processional_cross_34.png` — 34 view: a medieval processional cross: small gilt cross with corpus on a long wooden staff — **planned**
- [ ] `objects/wall_bench_front.png` — front view: a plain medieval stone bench built along a wall — **planned**
- [ ] `objects/wall_bench_34.png` — 34 view: a plain medieval stone bench built along a wall — **planned**
- [ ] `objects/wooden_bench_front.png` — front view: a plain medieval wooden bench — **planned**
- [ ] `objects/wooden_bench_34.png` — 34 view: a plain medieval wooden bench — **planned**
- [ ] `objects/wooden_bench_fire.png` — fire view: a plain medieval wooden bench — **planned**
- [ ] `objects/missal_cushion_front.png` — front view: a medieval missal book with leather binding and clasps resting on a red cushion — **planned**
- [ ] `objects/missal_cushion_34.png` — 34 view: a medieval missal book with leather binding and clasps resting on a red cushion — **planned**
- [ ] `objects/missal_cushion_fire.png` — fire view: a medieval missal book with leather binding and clasps resting on a red cushion — **planned**
- [ ] `objects/wellhead_front.png` — front view: a medieval Tuscan stone wellhead (vera da pozzo) with an iron arch frame, pulley and woode — **planned**
- [ ] `objects/wellhead_34.png` — 34 view: a medieval Tuscan stone wellhead (vera da pozzo) with an iron arch frame, pulley and woode — **planned**
- [ ] `objects/cistern_cross_front.png` — front view: a stone cistern wellhead with a small plain stone cross on a short pillar beside it — **planned**
- [ ] `objects/cistern_cross_34.png` — 34 view: a stone cistern wellhead with a small plain stone cross on a short pillar beside it — **planned**
- [ ] `objects/market_stall_front.png` — front view: a medieval wooden market stall with trestle counter and a striped linen awning on poles — **planned**
- [ ] `objects/market_stall_34.png` — 34 view: a medieval wooden market stall with trestle counter and a striped linen awning on poles — **planned**
- [ ] `objects/market_stall_fire.png` — fire view: a medieval wooden market stall with trestle counter and a striped linen awning on poles — **planned**
- [ ] `objects/cart_twowheel_front.png` — front view: a medieval two-wheeled wooden farm cart with spoked wheels and plank sides — **planned**
- [ ] `objects/cart_twowheel_34.png` — 34 view: a medieval two-wheeled wooden farm cart with spoked wheels and plank sides — **planned**
- [ ] `objects/cart_twowheel_fire.png` — fire view: a medieval two-wheeled wooden farm cart with spoked wheels and plank sides — **planned**
- [ ] `objects/hay_cart_front.png` — front view: a medieval two-wheeled wooden cart loaded with hay — **planned**
- [ ] `objects/hay_cart_34.png` — 34 view: a medieval two-wheeled wooden cart loaded with hay — **planned**
- [ ] `objects/hay_cart_fire.png` — fire view: a medieval two-wheeled wooden cart loaded with hay — **planned**
- [ ] `objects/barrel_front.png` — front view: a medieval oak barrel bound with wooden hoops — **planned**
- [ ] `objects/barrel_34.png` — 34 view: a medieval oak barrel bound with wooden hoops — **planned**
- [ ] `objects/barrel_fire.png` — fire view: a medieval oak barrel bound with wooden hoops — **planned**
- [ ] `objects/crate_front.png` — front view: a rough medieval wooden crate of planks — **planned**
- [ ] `objects/crate_34.png` — 34 view: a rough medieval wooden crate of planks — **planned**
- [ ] `objects/crate_fire.png` — fire view: a rough medieval wooden crate of planks — **planned**
- [ ] `objects/sack_pile_front.png` — front view: a pile of coarse hemp grain sacks — **planned**
- [ ] `objects/sack_pile_34.png` — 34 view: a pile of coarse hemp grain sacks — **planned**
- [ ] `objects/sack_pile_fire.png` — fire view: a pile of coarse hemp grain sacks — **planned**
- [ ] `objects/orcio_jar_front.png` — front view: a large Tuscan terracotta oil jar (orcio) — **planned**
- [ ] `objects/orcio_jar_34.png` — 34 view: a large Tuscan terracotta oil jar (orcio) — **planned**
- [ ] `objects/water_trough_front.png` — front view: a long stone water trough — **planned**
- [ ] `objects/water_trough_34.png` — 34 view: a long stone water trough — **planned**
- [ ] `objects/hitching_rail_front.png` — front view: a wooden hitching rail with a small hay pile — **planned**
- [ ] `objects/hitching_rail_34.png` — 34 view: a wooden hitching rail with a small hay pile — **planned**
- [ ] `objects/hitching_rail_fire.png` — fire view: a wooden hitching rail with a small hay pile — **planned**
- [ ] `objects/woodpile_front.png` — front view: a neat stack of split firewood logs under a small plank roof — **planned**
- [ ] `objects/woodpile_34.png` — 34 view: a neat stack of split firewood logs under a small plank roof — **planned**
- [ ] `objects/woodpile_fire.png` — fire view: a neat stack of split firewood logs under a small plank roof — **planned**
- [ ] `objects/haystack_front.png` — front view: a Tuscan haystack built around a central pole (pagliaio) — **planned**
- [ ] `objects/haystack_34.png` — 34 view: a Tuscan haystack built around a central pole (pagliaio) — **planned**
- [ ] `objects/haystack_fire.png` — fire view: a Tuscan haystack built around a central pole (pagliaio) — **planned**
- [ ] `objects/ladder_front.png` — front view: a rough medieval wooden ladder — **planned**
- [ ] `objects/ladder_34.png` — 34 view: a rough medieval wooden ladder — **planned**
- [ ] `objects/ladder_fire.png` — fire view: a rough medieval wooden ladder — **planned**
- [ ] `objects/wattle_fence_front.png` — front view: a woven wattle hurdle fence section of hazel rods — **planned**
- [ ] `objects/wattle_fence_34.png` — 34 view: a woven wattle hurdle fence section of hazel rods — **planned**
- [ ] `objects/wattle_fence_fire.png` — fire view: a woven wattle hurdle fence section of hazel rods — **planned**
- [ ] `objects/drystone_wall_front.png` — front view: a section of Tuscan dry-stone terrace wall — **planned**
- [ ] `objects/drystone_wall_34.png` — 34 view: a section of Tuscan dry-stone terrace wall — **planned**
- [ ] `objects/anvil_front.png` — front view: a medieval blacksmith's anvil on a tree-stump block — **planned**
- [ ] `objects/anvil_34.png` — 34 view: a medieval blacksmith's anvil on a tree-stump block — **planned**
- [ ] `objects/forge_bellows_front.png` — front view: a pair of medieval leather forge bellows on a wooden frame — **planned**
- [ ] `objects/forge_bellows_34.png` — 34 view: a pair of medieval leather forge bellows on a wooden frame — **planned**
- [ ] `objects/forge_bellows_fire.png` — fire view: a pair of medieval leather forge bellows on a wooden frame — **planned**
- [ ] `objects/wall_shrine_front.png` — front view: a small wall shrine niche with a painted Madonna image, a little roof and an oil lamp — **planned**
- [ ] `objects/wall_shrine_34.png` — 34 view: a small wall shrine niche with a painted Madonna image, a little roof and an oil lamp — **planned**
- [ ] `objects/wayside_cross_front.png` — front view: a Tuscan wayside cross c.1300: chestnut post and crossbeam on a two-step stone base, small — **planned**
- [ ] `objects/wayside_cross_34.png` — 34 view: a Tuscan wayside cross c.1300: chestnut post and crossbeam on a two-step stone base, small — **planned**
- [ ] `objects/wayside_cross_fire.png` — fire view: a Tuscan wayside cross c.1300: chestnut post and crossbeam on a two-step stone base, small — **planned**
- [ ] `objects/grave_cross_front.png` — front view: a simple wooden grave cross over an earth grave mound — **planned**
- [ ] `objects/grave_cross_34.png` — 34 view: a simple wooden grave cross over an earth grave mound — **planned**
- [ ] `objects/grave_cross_fire.png` — fire view: a simple wooden grave cross over an earth grave mound — **planned**
- [ ] `objects/tent_front.png` — front view: a medieval canvas ridge tent on wooden poles — **planned**
- [ ] `objects/tent_34.png` — 34 view: a medieval canvas ridge tent on wooden poles — **planned**
- [ ] `objects/tent_fire.png` — fire view: a medieval canvas ridge tent on wooden poles — **planned**
- [ ] `objects/campfire_ring_front.png` — front view: a ring of stones around a campfire with a cooking tripod and pot — **planned**
- [ ] `objects/campfire_ring_34.png` — 34 view: a ring of stones around a campfire with a cooking tripod and pot — **planned**
- [ ] `objects/brazier_front.png` — front view: a medieval iron brazier on three legs — **planned**
- [ ] `objects/brazier_34.png` — 34 view: a medieval iron brazier on three legs — **planned**
- [ ] `objects/torch_bracket_front.png` — front view: a wall torch in an iron bracket — **planned**
- [ ] `objects/torch_bracket_34.png` — 34 view: a wall torch in an iron bracket — **planned**
- [ ] `objects/lantern_front.png` — front view: a medieval horn-paned iron lantern — **planned**
- [ ] `objects/lantern_34.png` — 34 view: a medieval horn-paned iron lantern — **planned**
- [ ] `objects/weapon_rack_front.png` — front view: a wooden rack holding plain spears — **planned**
- [ ] `objects/weapon_rack_34.png` — 34 view: a wooden rack holding plain spears — **planned**
- [ ] `objects/weapon_rack_fire.png` — fire view: a wooden rack holding plain spears — **planned**
- [ ] `objects/trestle_table_front.png` — front view: a medieval trestle table with a bench — **planned**
- [ ] `objects/trestle_table_34.png` — 34 view: a medieval trestle table with a bench — **planned**
- [ ] `objects/trestle_table_fire.png` — fire view: a medieval trestle table with a bench — **planned**
- [ ] `objects/chest_front.png` — front view: an iron-bound medieval wooden chest — **planned**
- [ ] `objects/chest_34.png` — 34 view: an iron-bound medieval wooden chest — **planned**
- [ ] `objects/chest_fire.png` — fire view: an iron-bound medieval wooden chest — **planned**
- [ ] `objects/mill_house_front.png` — front view: a medieval stone water-mill house with a timber upper floor and terracotta roof, mill race — **planned**
- [ ] `objects/mill_house_34.png` — 34 view: a medieval stone water-mill house with a timber upper floor and terracotta roof, mill race — **planned**
- [ ] `objects/mill_house_fire.png` — fire view: a medieval stone water-mill house with a timber upper floor and terracotta roof, mill race — **planned**
- [ ] `objects/mill_wheel_front.png` — front view: a large wooden undershot waterwheel with paddles, on its axle — **planned**
- [ ] `objects/mill_wheel_34.png` — 34 view: a large wooden undershot waterwheel with paddles, on its axle — **planned**
- [ ] `objects/mill_wheel_fire.png` — fire view: a large wooden undershot waterwheel with paddles, on its axle — **planned**
- [ ] `objects/millstone_front.png` — front view: a pair of medieval millstones with a wooden hopper — **planned**
- [ ] `objects/millstone_34.png` — 34 view: a pair of medieval millstones with a wooden hopper — **planned**
- [ ] `objects/mill_gears_front.png` — front view: medieval wooden mill gearing: a pit wheel with wooden pegs meshing with a lantern pinion — **planned**
- [ ] `objects/mill_gears_34.png` — 34 view: medieval wooden mill gearing: a pit wheel with wooden pegs meshing with a lantern pinion — **planned**
- [ ] `objects/mill_gears_fire.png` — fire view: medieval wooden mill gearing: a pit wheel with wooden pegs meshing with a lantern pinion — **planned**
- [ ] `objects/sluice_gate_front.png` — front view: a wooden sluice gate in a stone channel — **planned**
- [ ] `objects/sluice_gate_34.png` — 34 view: a wooden sluice gate in a stone channel — **planned**
- [ ] `objects/sluice_gate_fire.png` — fire view: a wooden sluice gate in a stone channel — **planned**
- [ ] `objects/footbridge_front.png` — front view: a simple medieval plank footbridge on timber trestles over a stream — **planned**
- [ ] `objects/footbridge_34.png` — 34 view: a simple medieval plank footbridge on timber trestles over a stream — **planned**
- [ ] `objects/footbridge_fire.png` — fire view: a simple medieval plank footbridge on timber trestles over a stream — **planned**
- [ ] `objects/stepping_stones_front.png` — front view: a row of flat stepping stones for a stream ford — **planned**
- [ ] `objects/stepping_stones_34.png` — 34 view: a row of flat stepping stones for a stream ford — **planned**
- [ ] `objects/charcoal_kiln_front.png` — front view: a medieval charcoal kiln (carbonaia): a round dome of stacked wood covered with earth and  — **planned**
- [ ] `objects/charcoal_kiln_34.png` — 34 view: a medieval charcoal kiln (carbonaia): a round dome of stacked wood covered with earth and  — **planned**
- [ ] `objects/charcoal_kiln_fire.png` — fire view: a medieval charcoal kiln (carbonaia): a round dome of stacked wood covered with earth and  — **planned**
- [ ] `objects/wood_stack_charcoal_front.png` — front view: a stack of cut oak and chestnut billets for charcoal making — **planned**
- [ ] `objects/wood_stack_charcoal_34.png` — 34 view: a stack of cut oak and chestnut billets for charcoal making — **planned**
- [ ] `objects/wood_stack_charcoal_fire.png` — fire view: a stack of cut oak and chestnut billets for charcoal making — **planned**
- [ ] `objects/rock_boulder_front.png` — front view: a large weathered grey limestone boulder with lichen — **planned**
- [ ] `objects/rock_boulder_34.png` — 34 view: a large weathered grey limestone boulder with lichen — **planned**
- [ ] `objects/rock_outcrop_front.png` — front view: a limestone rock outcrop with ledges — **planned**
- [ ] `objects/rock_outcrop_34.png` — 34 view: a limestone rock outcrop with ledges — **planned**
- [ ] `objects/rock_cliff_front.png` — front view: a tall limestone cliff face module with cracks and ledges — **planned**
- [ ] `objects/rock_cliff_34.png` — 34 view: a tall limestone cliff face module with cracks and ledges — **planned**
- [ ] `objects/rock_small_cluster_front.png` — front view: a cluster of small rocks and pebbles — **planned**
- [ ] `objects/rock_small_cluster_34.png` — 34 view: a cluster of small rocks and pebbles — **planned**
- [ ] `objects/cave_mouth_front.png` — front view: a low limestone cave mouth under a rocky overhang — **planned**
- [ ] `objects/cave_mouth_34.png` — 34 view: a low limestone cave mouth under a rocky overhang — **planned**
- [ ] `objects/olive_tree_front.png` — front view: an old gnarled Tuscan olive tree with a twisted split trunk and silvery-green crown — **planned**
- [ ] `objects/olive_tree_34.png` — 34 view: an old gnarled Tuscan olive tree with a twisted split trunk and silvery-green crown — **planned**
- [ ] `objects/olive_tree_fire.png` — fire view: an old gnarled Tuscan olive tree with a twisted split trunk and silvery-green crown — **planned**
- [ ] `objects/cypress_front.png` — front view: a tall slender Italian cypress tree — **planned**
- [ ] `objects/cypress_34.png` — 34 view: a tall slender Italian cypress tree — **planned**
- [ ] `objects/cypress_fire.png` — fire view: a tall slender Italian cypress tree — **planned**
- [ ] `objects/umbrella_pine_front.png` — front view: an Italian stone pine (umbrella pine) with a flat spreading crown — **planned**
- [ ] `objects/umbrella_pine_34.png` — 34 view: an Italian stone pine (umbrella pine) with a flat spreading crown — **planned**
- [ ] `objects/umbrella_pine_fire.png` — fire view: an Italian stone pine (umbrella pine) with a flat spreading crown — **planned**
- [ ] `objects/oak_bare_front.png` — front view: a large downy oak tree in early March, bare branches with last brown leaves — **planned**
- [ ] `objects/oak_bare_34.png` — 34 view: a large downy oak tree in early March, bare branches with last brown leaves — **planned**
- [ ] `objects/oak_bare_fire.png` — fire view: a large downy oak tree in early March, bare branches with last brown leaves — **planned**
- [ ] `objects/holm_oak_front.png` — front view: a dark evergreen holm oak tree with a dense rounded crown — **planned**
- [ ] `objects/holm_oak_34.png` — 34 view: a dark evergreen holm oak tree with a dense rounded crown — **planned**
- [ ] `objects/holm_oak_fire.png` — fire view: a dark evergreen holm oak tree with a dense rounded crown — **planned**
- [ ] `objects/chestnut_bare_front.png` — front view: an old sweet chestnut tree in early March with a massive spiral-barked trunk and bare bran — **planned**
- [ ] `objects/chestnut_bare_34.png` — 34 view: an old sweet chestnut tree in early March with a massive spiral-barked trunk and bare bran — **planned**
- [ ] `objects/chestnut_bare_fire.png` — fire view: an old sweet chestnut tree in early March with a massive spiral-barked trunk and bare bran — **planned**
- [ ] `objects/grapevine_stake_front.png` — front view: a pruned grapevine in March tied to a chestnut stake — **planned**
- [ ] `objects/grapevine_stake_34.png` — 34 view: a pruned grapevine in March tied to a chestnut stake — **planned**
- [ ] `objects/grapevine_stake_fire.png` — fire view: a pruned grapevine in March tied to a chestnut stake — **planned**
- [ ] `objects/vine_row_front.png` — front view: a short row of pruned grapevines on stakes and a wire-free willow-tied pole line — **planned**
- [ ] `objects/vine_row_34.png` — 34 view: a short row of pruned grapevines on stakes and a wire-free willow-tied pole line — **planned**
- [ ] `objects/vine_row_fire.png` — fire view: a short row of pruned grapevines on stakes and a wire-free willow-tied pole line — **planned**
- [ ] `objects/broom_shrub_front.png` — front view: a Spanish broom shrub, green rush-like stems — **planned**
- [ ] `objects/broom_shrub_34.png` — 34 view: a Spanish broom shrub, green rush-like stems — **planned**
- [ ] `objects/broom_shrub_fire.png` — fire view: a Spanish broom shrub, green rush-like stems — **planned**
- [ ] `objects/dry_grass_tuft_front.png` — front view: a tuft of dry winter grass — **planned**
- [ ] `objects/dry_grass_tuft_34.png` — 34 view: a tuft of dry winter grass — **planned**
- [ ] `objects/dry_grass_tuft_fire.png` — fire view: a tuft of dry winter grass — **planned**
- [ ] `objects/ivy_patch_front.png` — front view: a patch of climbing ivy hanging as if on a wall — **planned**
- [ ] `objects/ivy_patch_34.png` — 34 view: a patch of climbing ivy hanging as if on a wall — **planned**
- [ ] `objects/ivy_patch_fire.png` — fire view: a patch of climbing ivy hanging as if on a wall — **planned**
- [ ] `objects/reeds_front.png` — front view: a clump of tall reeds and rushes — **planned**
- [ ] `objects/reeds_34.png` — 34 view: a clump of tall reeds and rushes — **planned**
- [ ] `objects/reeds_fire.png` — fire view: a clump of tall reeds and rushes — **planned**
- [ ] `objects/willow_pollard_front.png` — front view: a pollarded riverside willow with new thin shoots — **planned**
- [ ] `objects/willow_pollard_34.png` — 34 view: a pollarded riverside willow with new thin shoots — **planned**
- [ ] `objects/willow_pollard_fire.png` — fire view: a pollarded riverside willow with new thin shoots — **planned**
- [ ] `objects/almond_blossom_front.png` — front view: a small almond tree in white-pink blossom — **planned**
- [ ] `objects/almond_blossom_34.png` — 34 view: a small almond tree in white-pink blossom — **planned**
- [ ] `objects/almond_blossom_fire.png` — fire view: a small almond tree in white-pink blossom — **planned**
- [ ] `objects/blackthorn_bush_front.png` — front view: a blackthorn bush in white blossom — **planned**
- [ ] `objects/blackthorn_bush_34.png` — 34 view: a blackthorn bush in white blossom — **planned**
- [ ] `objects/blackthorn_bush_fire.png` — fire view: a blackthorn bush in white blossom — **planned**
- [ ] `objects/juniper_front.png` — front view: a twisted juniper bush — **planned**
- [ ] `objects/juniper_34.png` — 34 view: a twisted juniper bush — **planned**
- [ ] `objects/juniper_fire.png` — fire view: a twisted juniper bush — **planned**
- [ ] `objects/fern_clump_front.png` — front view: a clump of bracken ferns — **planned**
- [ ] `objects/fern_clump_34.png` — 34 view: a clump of bracken ferns — **planned**
- [ ] `objects/fern_clump_fire.png` — fire view: a clump of bracken ferns — **planned**
- [ ] `objects/bramble_front.png` — front view: a bramble thicket without fruit (March) — **planned**
- [ ] `objects/bramble_34.png` — 34 view: a bramble thicket without fruit (March) — **planned**
- [ ] `objects/bramble_fire.png` — fire view: a bramble thicket without fruit (March) — **planned**
- [ ] `objects/fig_tree_front.png` — front view: a small fig tree with bare pale grey branches in March — **planned**
- [ ] `objects/fig_tree_34.png` — 34 view: a small fig tree with bare pale grey branches in March — **planned**
- [ ] `objects/fig_tree_fire.png` — fire view: a small fig tree with bare pale grey branches in March — **planned**
