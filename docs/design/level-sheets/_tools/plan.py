# MERCY level-sheet plan: every planned image (areas + Meshy object sheets).
# Single source of truth for MANIFEST.md, index.html and the generation runner.
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATE = os.path.join(ROOT, "_tools", "state.json")

NOPEOPLE = ("Absolutely no people, no human figures or silhouettes, no animals, no horses, no birds, "
            "no creatures, no monsters anywhere in the image. ")
NOTEXT = "No text, no lettering, no captions, no signature, no watermark. "
PERIOD = ("Historically accurate Tuscany in the late 13th century (c.1295-1300): Romanesque and early Gothic "
          "stone architecture, square towers with simple merlons, terracotta roof tiles, timber balconies, "
          "small round-arched windows with wooden shutters; nothing Renaissance or modern, no domes, no glass "
          "shop windows, no chimney pots, no street lamps. ")
STYLE = ("Richly detailed hand-painted gothic game concept painting: confident fine ink linework, painterly "
         "brushwork, 3-4 clear value bands, warm amber fire and lamp light against cool blue-violet shadows, "
         "mid-value coloured shadows (no crushed blacks, moderate contrast), weathered honey-ochre and grey "
         "Tuscan stone, terracotta roofs, olive-green and sage vegetation, layered atmospheric depth. ")

VIEW = {
 "map": ("Top-down orthographic MASTERPLAN MAP of the ENTIRE area seen from directly overhead (true plan view, "
         "no perspective), painted like an illustrated game level map / architectural site plan: roofs, streets, "
         "courtyards, walls, paths, water and trees all shown from above, the whole area fits inside the frame "
         "with a margin, clear readable layout. Mark the key places with small parchment-coloured round markers "
         "containing ONLY the plain digits listed below (each number exactly once); no words anywhere. "),
 "elev": ("Full-length SIDE ELEVATION of the playable level exactly as the 2.5D side-scrolling game camera sees "
          "it: true side-on, low eye line, the walkable ground lane running continuously from the left edge to "
          "the right edge in the lower third, dark foreground silhouette band at the very bottom, play lane, "
          "mid-ground buildings and painted background layers up to the sky, like a wide level-design strip. "),
 "aerial": ("Aerial three-quarter bird's-eye ESTABLISHING VIEW of the ENTIRE area from about 40 degrees above, "
            "everything visible and nothing cropped: the full extent of the area with its surroundings. "),
 "int": ("INTERIOR view from INSIDE the room, side-on like a 2.5D side-scroller room: the camera stands inside, "
         "the room fills the entire frame edge to edge (floor lane in the bottom third, the far wall facing the camera, "
         "ceiling vault or roof timbers along the top). No exterior, no sky, no outside walls or roofs, NOT a cutaway "
         "section of the whole building; only this one room, seen close. "),
}

# Mood per era
M1295_CALM = ("Calm: everything intact and peaceful on a cold clear moonlit March night in Lent, warm lamplight "
              "in a few shutters, silvery moonlight on stone, no fire anywhere, no smoke. ")
M1295_FIRE = ("Burning: the night raid of 10 March 1295. Roofs, timber balconies, haystacks and doors ablaze with "
              "tall layered orange-yellow flames, thick grey-brown smoke drifting south on a cold north wind, glowing "
              "embers and sparks in the air, strong firelight on stone, moonlit sky stained with smoke. ")
M1300_CALM = ("Calm: the place intact BEFORE the raid, peaceful, on a grey overcast March day in Lent 1300, soft "
              "diffuse light, budding trees, no fire, no smoke. ")
M1300_FIRE = ("Burning: the raid night of 10 March 1300. Roofs, timbers, haystacks, vines and hedges ablaze with tall "
              "layered orange-yellow flames, thick smoke, glowing embers and sparks, strong firelight on stone "
              "under a dark overcast night sky. ")

def area(id, title, era, summary, legend, elev_panels, interiors=(), extra=(), fire_note=None):
    return dict(id=id, title=title, era=era, summary=summary, legend=legend,
                elev=elev_panels, interiors=list(interiors), extra=list(extra), fire_note=fire_note)

TOWN = ("Monteriggioni, the Sienese walled hill castle on Monte Ala: an almost circular ring of crenellated stone "
        "curtain wall about 570 m round with 14 tall square towers spaced evenly around it, two gates (the Porta "
        "Fiorentina on the north, the Porta Romea on the south) joined by one straight main street, a broad "
        "piazza near the middle with the small Romanesque church of Santa Maria Assunta (plain stone facade, one "
        "round-arched portal, small rose oculus, a small square bell tower), two- and three-storey stone and "
        "plastered houses with terracotta roofs, timber balconies, kitchen gardens and orchards filling much of "
        "the space inside the walls, a stone well in the piazza, a cistern in the back lanes; outside the walls the "
        "hill slopes with olive groves, vine rows, terraces, cypresses and farm fields, wooded Montagnola hills "
        "to the west. ")

INSIDE = ("This area is only one part of the small round walled town: do NOT draw a wall or towers enclosing just this area; "
          "the surrounding town houses, roofs and gardens simply continue to the edges of the frame; the town wall appears only where stated. ")

AREAS = [
 area("00_town_1295", "Monteriggioni: the whole walled town (1295)", 1295, TOWN,
      ["Porta Fiorentina (north gate)", "Porta Romea (south gate)", "Main street", "Piazza and well",
       "Santa Maria Assunta", "Back lanes and cistern", "Wall-walk and towers", "Castellan's house",
       "Kitchen gardens inside the walls", "Fields and farms beyond the north gate"], []),
 area("01_church", "Santa Maria Assunta: church, sanctuary, crypt (1295)", 1295,
      ("The small Romanesque parish church of Santa Maria Assunta in Monteriggioni, 1295, standing on the piazza "
       "with its small churchyard: single-nave stone church, timber truss roof, semicircular apse, sacristy on "
       "the side, small square bell tower with a stair, a small vaulted crypt under the sanctuary reached by "
       "stairs. Lenten weekday: inside, lime-washed walls with faded fresco bands, NO pews (only stone benches "
       "along the walls), a violet Lenten veil hung before the sanctuary, a free-standing stone altar on a step "
       "with white linen cloths and a violet frontal, a small altar cross between two candles, a locked wall "
       "aumbry with a burning oil lamp, a painted Tuscan croce dipinta hanging in the triumphal arch, a "
       "gold-ground Madonna panel, a holy-water stoup by the door, no baptismal font. "),
      ["West door and holy-water stoup", "Nave with wall benches", "Lenten veil", "Sanctuary and high altar",
       "Wall aumbry and lamp", "Sacristy", "Bell-tower stair", "Crypt stair and crypt", "Churchyard"],
      [("a", "the west door and holy-water stoup, the nave with wall benches and frescoed walls"),
       ("b", "the Lenten veil, the sanctuary with the altar and aumbry, the sacristy door and the bell-tower stair; the crypt shown in section below the sanctuary")],
      interiors=[("nave", "The nave seen side-on: timber truss roof, lime-washed walls with faded fresco bands, wall benches, the west door with the stoup, candle prickets, the painted cross in the triumphal arch at the far end."),
                 ("sanctuary", "The sanctuary: the violet Lenten veil drawn back, stone altar on a step with three white linen cloths and violet frontal, small altar cross with corpus between two candlesticks, missal on a cushion, the wall aumbry with its burning lamp, gold-ground Madonna panel, painted croce dipinta (Christus patiens, eyes closed, no crown of thorns) above in the arch."),
                 ("crypt", "The small Romanesque crypt under the sanctuary: low groin vaults on squat columns with simple cushion capitals, a plain stone altar, niches, worn stone floor, stair down from the church, a narrow passage blocked by fallen masonry.")],
      fire_note="crypt: stone vault cannot burn; the fire version shows torches, candle prickets and a brazier, with smoke and burning debris falling down the stair."),
 area("02_piazza", "The piazza (1295)", 1295,
      ("The piazza of Monteriggioni in 1295: an irregular open square paved in packed earth and stone, the facade "
       "of the small Romanesque church of Santa Maria Assunta on one side, two- and three-storey stone and "
       "plastered houses with timber balconies and terracotta roofs around it, a stone wellhead with an iron "
       "pulley frame in the middle, wooden market stalls with awnings, carts, barrels and crates, the main street "
       "leaving north, a narrow lane to the back lanes, a stair up toward the wall-walk. " + INSIDE),
      ["Church facade", "Wellhead", "Market stalls", "Main street exit (route 3a)", "Back-lane exit (route 3b)",
       "Stair to the wall-walk (route 3c)", "Houses round the piazza", "Wayside shrine"],
      [("a", "the church facade on the left, the piazza with the wellhead and stalls in the middle, the three route exits on the right")]),
 area("03_main_street", "Main street, route 3a (1295)", 1295,
      ("The straight main street of Monteriggioni from the piazza to the north gate in 1295: packed earth and stone "
       "street, continuous rows of two- and three-storey stone and plastered houses on both sides, overhanging "
       "timber balconies and shop fronts with wide arched openings and wooden counters, a cart, barrels and "
       "crates, a smithy, a covered passage, the Porta Fiorentina tower visible at the far end. " + INSIDE),
      ["Piazza end", "Shop fronts", "Timber balconies", "Smithy", "Covered passage", "Overturned cart",
       "Side door to back lanes", "Approach to the Porta Fiorentina"],
      [("a", "from the piazza end: shop fronts, balconies, the smithy"),
       ("b", "the covered passage, the cart, the last houses and the Porta Fiorentina tower at the right edge")]),
 area("04_back_lanes", "Back lanes and cistern, route 3b (1295)", 1295,
      ("The back lanes of Monteriggioni in 1295: narrow stepped lanes between the backs of houses and the kitchen "
       "gardens and small orchards inside the walls, dry-stone garden walls, wattle fences, almond trees in "
       "blossom, a stone cistern wellhead with a small stone cross, a wall shrine niche, wood stacks, a chicken "
       "coop, a ruinous shed, the inside face of the town wall behind. " + INSIDE),
      ["Lane from the piazza", "Kitchen gardens", "Cistern and its cross", "Wall shrine", "Stepped lane",
       "Ruined shed (secret)", "Collapsed lane (chisel gate)", "Exit to the north gate"],
      [("a", "the lane from the piazza, the kitchen gardens and the cistern with its cross"),
       ("b", "the stepped lane, the wall shrine, the ruined shed and the collapsed lane, ending at the north gate")]),
 area("05_wall_walk", "Wall-walk and towers, route 3c (1295)", 1295,
      ("The wall-walk of Monteriggioni in 1295: a wooden and stone walkway behind the crenellated curtain wall, "
       "square towers open at the back with timber floors and ladders inside, merlons, wooden hoardings, the town "
       "roofs on one side and the moonlit Tuscan countryside, olive groves and fields far below on the other. "),
      ["Stair up from the piazza", "First tower (climb)", "Wall-walk", "Hoarding", "Second tower",
       "Gap in the walkway (vault gate)", "Tower over the north gate"],
      [("a", "the stair up, the first open-backed tower with its ladders, the wall-walk"),
       ("b", "the hoarding, the gap in the walkway, the second tower and the tower over the north gate")],
      interiors=[("tower", "Inside an open-backed square wall tower: stacked timber floors with ladders and trapdoors, arrow slits, a rope hoist, crossbow racks empty, view out over the walls.")]),
 area("06_gate", "Porta Fiorentina, gate and gatehouse (1295)", 1295,
      ("The Porta Fiorentina, the north gate of Monteriggioni in 1295: a tall square gate tower in the curtain "
       "wall with a round-arched passage, iron-bound oak doors, a portcullis slot, a guardroom gatehouse beside "
       "it, a small yard inside the gate with a water trough, a hitching rail and a hay pile, the road leaving "
       "north down the hill between olive trees. "),
      ["Gate yard", "Gate tower", "Gate passage and doors", "Portcullis", "Guardroom (gatehouse)",
       "Castellan's key board", "Road north outside the gate"],
      [("a", "the gate yard, the gatehouse, the gate tower with the passage, and the road outside the walls")],
      interiors=[("gatehouse", "Inside the gatehouse guardroom: stone vault, a hearth, a table and benches, a key board on the wall, the portcullis winch with its drum and chains, a ladder to the upper floor.")]),
 area("07_fields", "Fields beyond the walls (1295)", 1295,
      ("The fields below the north walls of Monteriggioni in 1295: the road from the Porta Fiorentina winding "
       "downhill, haystacks, vine rows on stakes, olive groves, a stone farmhouse with an outside stair and a barn, "
       "a wayside cross, low dry-stone walls, ditches, the walled town on its hill behind. "),
      ["Road from the gate", "Wayside cross", "Vine rows", "Haystacks", "Farmhouse and barn", "Olive grove",
       "Fork in the road (riders vanish)"],
      [("a", "the road coming down from the gate, the wayside cross, vine rows"),
       ("b", "the haystacks, the farmhouse and barn, the olive grove and the dark fork in the road")]),
 area("08_dawn_graves", "Dawn: the graves by the church (1295)", 1295,
      ("The small churchyard beside Santa Maria Assunta in Monteriggioni at dawn after the raid of 1295: two fresh "
       "earth graves with simple wooden crosses, older grave mounds, a low churchyard wall, a cypress, the church's "
       "side wall and apse, the town wall and a tower behind. Dawn light. "),
      ["Church side door", "Two fresh graves", "Older graves", "Churchyard wall", "Cypress", "Way to the piazza"],
      [("a", "the church side wall, the churchyard with the graves and the cypress")],
      fire_note="calm = peaceful pink dawn, town intact; fire = the same dawn with the town behind still burning and smoking."),
 area("09_hub", "Monteriggioni hub (1300)", 1300, TOWN.replace("1295", "1300") +
      "It is the hub of Act 1 in 1300: a smithy with a small shrine, the castellan's quarters, the church. ",
      ["Porta Romea (south gate)", "Porta Fiorentina (north gate)", "Piazza", "Santa Maria Assunta",
       "Smithy and shrine", "Castellan's quarters", "Burnt houses by the church", "Back lanes",
       "Wall-walk", "Road to the terraces"],
      [("a", "from the Porta Romea along the main street to the piazza and church"),
       ("b", "from the church past the smithy shrine and back lanes to the Porta Fiorentina")]),
 area("10_terraces", "Terraces and farms (1300)", 1300,
      ("The terraced slopes below the walls of Monteriggioni in 1300: dry-stone terrace walls stepping down the hill, "
       "vine rows on chestnut stakes, olive trees, a small farmhouse, Monna Lena's poor stone hut with a thatched "
       "lean-to, a threshing floor, haystacks, a stream ford at the bottom with stepping stones, the walls above. "),
      ["Path down from the gate", "Terrace walls", "Vines", "Olive terraces", "Farmhouse",
       "Monna Lena's hut", "Threshing floor and haystacks", "Stream ford (staff vault)"],
      [("a", "the path down from the walls, terrace walls, vines and the farmhouse"),
       ("b", "the olive terraces, Monna Lena's hut, the threshing floor and the ford")],
      interiors=[("hut", "Inside Monna Lena's poor one-room stone hut: hearth on the floor, cooking pot, a straw pallet, a chest, a loom, hanging herbs, a small wooden cross on the wall.")]),
 area("11_mill", "Mill on the Staggia (1300)", 1300,
      ("A medieval water mill on the little river Staggia in 1300: a stone mill house with a timber upper floor "
       "and terracotta roof, a large wooden undershot waterwheel, a mill race and sluice, a stone weir, a yard with "
       "grain sacks, carts and a millstone, the ford with stepping stones, willows and reeds along the bank. "),
      ["Ford (from the terraces)", "Mill yard (boss arena)", "Mill house", "Waterwheel", "Mill race and sluice",
       "Weir", "Granary", "Path to the woods"],
      [("a", "the ford with stepping stones, willows and reeds, and the riverbank path"),
       ("b", "the mill yard, the mill house, the waterwheel and the race")],
      interiors=[("mill", "Inside the mill: the great wooden gear wheels and the shaft from the waterwheel, two millstones with the hopper and grain chute, sacks, a ladder to the loft, timber floor.")]),
 area("12_charcoal_woods", "Charcoal woods of the Montagnola (1300)", 1300,
      ("Charcoal-burners' woods on the Montagnola hills in 1300: mixed woods of bare March oaks, chestnuts and holm "
       "oaks with broom and ferns, earth-covered charcoal kilns (metati, round mounds) on cleared platforms, a "
       "charcoal-burner's conical hut of poles and turf, wood stacks, a ridge with an old dry-stone wall to climb, "
       "rocky outcrops, a cave mouth (the bear's den) in the rocks. "),
      ["Path from the hub", "Charcoal platforms and kilns", "Lupino's hut", "Wood stacks", "Ridge wall (climb gate)",
       "Ridge path", "Bear's den", "Path to the gorge"],
      [("a", "the path into the woods, the charcoal platforms, Lupino's hut"),
       ("b", "the ridge wall, the rocky outcrops and the bear's den cave mouth")]),
 area("13_abbey", "Abbadia a Isola (1300)", 1300,
      ("The real Abbadia a Isola on the Via Francigena in 1300: a Romanesque abbey church of the 11th century with "
       "a three-arched stone facade and a small square bell tower, a cloister with round arches, monastic buildings "
       "with a scriptorium, a walled enclosure with a gatehouse and a small postern, an herb garden, a guest house "
       "for pilgrims, a well, surrounded by the marshy plain and fields. "),
      ["Gatehouse on the Via Francigena", "Abbey church", "Cloister", "Scriptorium", "Guest house (refugees)",
       "Herb garden", "Postern (monk's trust)", "Well"],
      [("a", "the Via Francigena road, the gatehouse and the guest house"),
       ("b", "the abbey church facade and side, the cloister, the herb garden and the postern")],
      interiors=[("cloister", "The abbey cloister: round-arched arcade on paired columns, the cloister garth with a well, timber lean-to roofs."),
                 ("church", "Inside the Romanesque abbey church: nave with round arches on piers, timber roof, apse with stone altar on steps with linen cloths and violet Lenten frontal, altar cross with corpus between two candles, no pews, wall benches."),
                 ("scriptorium", "The scriptorium: sloped writing desks under round-arched windows, book chests, inkhorns and quills, a lectern, parchment drying on frames.")]),
 area("14_cave", "Cave by the chestnuts (1300)", 1300,
      ("A hiding cave in a limestone slope among old chestnut trees above flooded fields in 1300: the approach path "
       "along a ditch and flooded meadow, pollard willows, an old chestnut grove, a low cave mouth under an "
       "overhang, inside a dry cave chamber with a back passage. Rain night. "),
      ["Flooded fields (will-o'-wisps)", "Ditch path", "Chestnut grove", "Cave mouth", "Cave chamber",
       "Back passage"],
      [("a", "the flooded fields and the ditch path"),
       ("b", "the chestnut grove and the cave mouth, with the cave chamber in section")],
      interiors=[("cave", "Inside the hiding cave: dry limestone chamber with low ceiling, straw bedding piles, sacks, a water jar, a small wooden cross propped in a niche, a narrow back passage.")],
      fire_note="cave interior and the flooded fields cannot burn in the rain; the fire versions show torches, a brazier and lanterns lit in the rain with smoke and embers, and the chestnut grove's dry undergrowth burning near the mouth."),
 area("15_rocca", "Rocca Vecchia camp (1300)", 1300,
      ("The ruined Rocca Vecchia fortress on a wooded height in 1300, used as an outlaw camp: broken curtain walls "
       "and a roofless square keep, a ruined hall with a timber lean-to roof, tents of canvas and hides, cart "
       "track, carts, a horse picket line (empty), campfire rings, a stair down into a vaulted undercroft. "),
      ["Cart track", "Outer ruined wall", "Camp with tents", "Picket line", "Ruined keep", "Hall",
       "Undercroft stair", "Lookout"],
      [("a", "the cart track, the outer ruined wall and the camp with tents"),
       ("b", "the keep, the hall and the undercroft in section, the lookout")],
      interiors=[("hall", "The ruined Rocca hall used as a camp: half-collapsed timber roof, big hearth, trestle tables, weapon racks with plain spears, sacks, barrels."),
                 ("undercroft", "The undercroft beneath the Rocca: barrel vault, stone piers, damp floor, old barrels, chains, a chest, debris.")],
      fire_note="undercroft: stone vault cannot burn; fire version shows torches and a brazier with smoke."),
 area("16_gorge", "The gorge (1300)", 1300,
      ("A narrow limestone gorge on the Montagnola in 1300 with a rushing stream, rocky ledges, a few burnt charcoal "
       "kilns (metati) and a charcoal-burner's hut on a ledge, twisted holm oaks and junipers on the cliffs, a "
       "flat stony arena by the stream. Fog at dawn. "),
      ["Entry path", "Burnt kilns", "Ledge hut", "Stream", "Stony arena (boss)", "Cliff ledges"],
      [("a", "the entry path, the burnt kilns and the ledge hut"),
       ("b", "the stream and the stony arena below the cliffs")],
      fire_note="the gorge cannot really burn in the fog; the fire version shows the charcoal kilns smouldering and glowing, a burning hut and watch braziers, with smoke mixing into the fog."),
 area("17_burial", "Burial and the road to Siena (1300)", 1300,
      ("The churchyard of Santa Maria Assunta in Monteriggioni in 1300: two five-year-old graves with weathered "
       "wooden crosses, new graves dug for the raid's dead, the church apse and side door, the churchyard wall, a "
       "cypress, the Porta Romea at the end of the street and the road south to Siena through olive groves. "),
      ["Church side door", "Old graves (1295)", "New graves", "Churchyard wall", "Porta Romea",
       "Road to Siena"],
      [("a", "the churchyard and graves, the street to the Porta Romea and the road south")]),
]

def overview_jobs():
    jobs = []
    for a in AREAS:
        calm = M1295_CALM if a["era"] == 1295 else M1300_CALM
        fire = M1295_FIRE if a["era"] == 1295 else M1300_FIRE
        base = os.path.join(a["id"])
        def add(kind, name, desc, view_txt, legend=None):
            for v in ("calm", "fire"):
                jobs.append(dict(id=f"{a['id']}/{name}_{v}", folder=a["id"], file=f"{name}_{v}.jpg",
                                 area=a["id"], kind=kind, variant=v, aspect="landscape 3:2",
                                 desc=desc, view=view_txt, legend=legend,
                                 mood=calm if v == "calm" else fire,
                                 ref=(f"{a['id']}/{name}_calm") if v == "fire" else None))
        leg = "".join(f"marker {i+1} = {t}; " for i, t in enumerate(a["legend"]))
        add("map", "map", f"Masterplan map of {a['title']}", VIEW["map"] + "Markers: " + leg, a["legend"])
        n = len(a["elev"])
        for i, (p, what) in enumerate(a["elev"]):
            name = f"elev_{p}" if n > 1 else "elev"
            cont = (f"Panel {i+1} of {n} of one continuous strip; this panel shows {what}. " +
                    ("The right edge continues into the next panel. " if i < n-1 else "") +
                    ("The left edge continues from the previous panel. " if i > 0 else ""))
            add("elev", name, f"Side elevation panel {i+1}/{n}: {what}", VIEW["elev"] + cont)
        add("aerial", "aerial", f"Aerial 3/4 view of the whole of {a['title']}", VIEW["aerial"])
        for (nm, d) in a["interiors"]:
            add("int", f"int_{nm}", f"Interior: {nm}. {d}", VIEW["int"] + d + " ")
    return jobs

# ---------------- Objects (Meshy-ready) ----------------
# (name, description, burns, aspect)
OBJ = [
 # buildings
 ("house_tower", "a narrow three-storey Tuscan tower-house (casatorre) of coursed honey-coloured stone, small round-arched windows with wooden shutters, a timber balcony on beams at the top floor, low terracotta tile roof", True, "portrait 2:3"),
 ("house_stone_2storey", "a two-storey Tuscan town house of rough stone, round-arched ground-floor door, two upper windows with shutters, terracotta pitched tile roof", True, "square"),
 ("house_plaster_balcony", "a two-storey town house with ochre lime-plastered upper floor over a stone ground floor, a projecting timber balcony (ballatoio) on wooden brackets, terracotta roof", True, "square"),
 ("house_shopfront", "a two-storey stone town house with a wide round-arched shop opening on the ground floor fitted with a hinged wooden counter shutter, upper windows, terracotta roof", True, "square"),
 ("house_small_cottage", "a small one-storey rough-stone cottage with a single wooden door, one small window and a terracotta roof", True, "square"),
 ("house_corner_passage", "a two-storey stone house bridging a lane with a round-arched covered passage (sottopasso) through its ground floor, terracotta roof", True, "square"),
 ("smithy", "a medieval village smithy: low stone building with an open front under a timber lean-to roof, stone forge hearth with leather bellows, an anvil on a log, a small wall shrine niche beside it", True, "square"),
 ("farmhouse", "a 13th-century Tuscan stone farmhouse with an outside stone stair to the upper living floor, a small loggia, a barn door on the ground floor, terracotta roof", True, "square"),
 ("barn", "a rustic stone and timber barn with a wide wooden door and a terracotta roof, hay visible in the loft", True, "square"),
 ("hut_poor_stone", "a poor peasant's one-room stone hut with a thatched lean-to and a low wooden door", True, "square"),
 ("charcoal_hut", "a charcoal-burner's conical hut of leaning poles covered with turf and bark, low doorway", True, "square"),
 ("castellan_house", "a fortified stone house of the castellan with a small square tower, round-arched door with a carved lintel, shuttered windows, terracotta roof", True, "square"),
 ("granary_shed", "a small timber granary shed raised on stone mushroom posts, plank walls, tiled roof", True, "square"),
 # fortifications
 ("wall_tower", "a tall square medieval curtain-wall tower of grey-ochre stone, open at the back with timber floors visible, crenellated top with simple rectangular merlons, arrow slits", False, "portrait 2:3"),
 ("wall_section", "a straight modular section of a medieval stone curtain wall with rectangular merlons and a wall-walk behind on corbels, about 10 m long, 8 m high", False, "landscape 3:2"),
 ("wall_section_hoarding", "a section of medieval crenellated stone curtain wall with a wooden hoarding gallery built out on beams at the top", True, "landscape 3:2"),
 ("wall_corner", "a curved corner section of a medieval stone curtain wall with merlons and a wall-walk", False, "square"),
 ("town_gate", "a medieval Tuscan town gate tower (like the Porta Fiorentina of Monteriggioni): square stone tower with a tall round-arched passage, iron-bound oak double doors, portcullis slot, merlons on top", False, "portrait 2:3"),
 ("gatehouse", "a small stone guardroom gatehouse built against a town wall, one door, small window, tiled roof", True, "square"),
 ("portcullis", "a medieval iron-shod oak portcullis grid with pointed bottom spikes", False, "square"),
 ("gate_doors", "a pair of iron-bound oak gate doors with large strap hinges and a wicket door", True, "square"),
 ("ruined_keep", "a roofless ruined square stone keep with broken upper walls, empty window openings and ivy", False, "portrait 2:3"),
 ("ruined_wall", "a broken section of ruined medieval curtain wall with collapsed rubble at its foot", False, "landscape 3:2"),
 ("timber_walkway", "a wooden wall-walk section of planks on beams with a simple rail", True, "landscape 3:2"),
 # church parts
 ("church_whole", "the small Romanesque parish church of Santa Maria Assunta, Monteriggioni, c.1295: plain stone gabled facade with one round-arched portal and small oculus, single nave, semicircular apse, small square bell tower, terracotta roof", True, "landscape 3:2"),
 ("church_facade", "a plain Romanesque Tuscan church facade module of coursed stone with a round-arched portal with plain moulded archivolt, wooden doors, small round oculus window, gable", False, "square"),
 ("church_apse", "a semicircular Romanesque stone apse module with a narrow round-arched window and a half-cone terracotta roof", False, "square"),
 ("bell_tower", "a small square Romanesque stone bell tower with round-arched belfry openings and a low pyramidal tiled roof, a bronze bell visible inside", True, "portrait 2:3"),
 ("church_door", "a pair of Romanesque oak church doors with iron straps in a round-arched stone portal", True, "square"),
 ("church_window", "a narrow round-arched Romanesque splayed stone window with greenish clear glass in lead cames", False, "portrait 2:3"),
 ("timber_truss", "a single medieval timber roof truss (king-post truss) of oak beams for a church nave", True, "landscape 3:2"),
 ("abbey_church", "the Romanesque abbey church of Abbadia a Isola: stone facade with three round arches, small square bell tower, apses, terracotta roof", False, "landscape 3:2"),
 ("cloister_arcade", "a modular section of a Romanesque cloister arcade: round arches on paired slender columns with simple capitals, lean-to tiled roof", True, "landscape 3:2"),
 # church furnishings
 ("altar", "a free-standing stone altar (mensa on a block base) on one step, covered with three white linen cloths and a violet Lenten frontal, a small gilt altar cross with corpus (Christus patiens, three nails, no crown of thorns) between two candlesticks", True, "landscape 3:2"),
 ("altar_cross", "a small gilt-copper medieval altar cross on a round foot with a gilt corpus (Christus patiens, head on right shoulder, three nails, feet crossed, no crown of thorns), titulus plate", False, "portrait 2:3"),
 ("pricket_candlestick", "a tall medieval iron pricket candlestick on three feet with a beeswax candle", False, "portrait 2:3"),
 ("altar_candlestick", "a medieval bronze altar candlestick with a beeswax candle", False, "portrait 2:3"),
 ("holy_water_stoup", "a Romanesque carved stone holy-water stoup bowl on a short column", False, "portrait 2:3"),
 ("church_bell", "a medieval bronze church bell, tall 'sugarloaf' profile, hung from a wooden headstock yoke", False, "square"),
 ("wall_aumbry", "a stone wall aumbry (sacrament niche) with a carved stone frame, a locked iron-bound wooden door and a small hanging oil lamp burning before it", False, "portrait 2:3"),
 ("sanctuary_lamp", "a medieval hanging glass oil lamp in a bronze holder on chains", False, "portrait 2:3"),
 ("croce_dipinta", "a Tuscan painted wooden crucifix panel (croce dipinta) of c.1290 in the style of Cimabue: cross-shaped gilded panel with apron, Christus patiens with eyes closed, head fallen to His right, body curving, no crown of thorns", True, "portrait 2:3"),
 ("madonna_panel", "a gold-ground Sienese panel painting of the Madonna and Child in a simple gabled gilt frame, c.1290", True, "portrait 2:3"),
 ("lenten_veil", "a violet Lenten veil cloth hung on a wooden rod with rings across a sanctuary", True, "landscape 3:2"),
 ("lectern", "a medieval wooden lectern with a sloped top and a closed book", True, "portrait 2:3"),
 ("processional_cross", "a medieval processional cross: small gilt cross with corpus on a long wooden staff", False, "portrait 2:3"),
 ("wall_bench", "a plain medieval stone bench built along a wall", False, "landscape 3:2"),
 ("wooden_bench", "a plain medieval wooden bench", True, "landscape 3:2"),
 ("missal_cushion", "a medieval missal book with leather binding and clasps resting on a red cushion", True, "square"),
 # town props
 ("wellhead", "a medieval Tuscan stone wellhead (vera da pozzo) with an iron arch frame, pulley and wooden bucket on a rope", False, "portrait 2:3"),
 ("cistern_cross", "a stone cistern wellhead with a small plain stone cross on a short pillar beside it", False, "square"),
 ("market_stall", "a medieval wooden market stall with trestle counter and a striped linen awning on poles", True, "square"),
 ("cart_twowheel", "a medieval two-wheeled wooden farm cart with spoked wheels and plank sides", True, "landscape 3:2"),
 ("hay_cart", "a medieval two-wheeled wooden cart loaded with hay", True, "landscape 3:2"),
 ("barrel", "a medieval oak barrel bound with wooden hoops", True, "square"),
 ("crate", "a rough medieval wooden crate of planks", True, "square"),
 ("sack_pile", "a pile of coarse hemp grain sacks", True, "square"),
 ("orcio_jar", "a large Tuscan terracotta oil jar (orcio)", False, "portrait 2:3"),
 ("water_trough", "a long stone water trough", False, "landscape 3:2"),
 ("hitching_rail", "a wooden hitching rail with a small hay pile", True, "landscape 3:2"),
 ("woodpile", "a neat stack of split firewood logs under a small plank roof", True, "square"),
 ("haystack", "a Tuscan haystack built around a central pole (pagliaio)", True, "portrait 2:3"),
 ("ladder", "a rough medieval wooden ladder", True, "portrait 2:3"),
 ("wattle_fence", "a woven wattle hurdle fence section of hazel rods", True, "landscape 3:2"),
 ("drystone_wall", "a section of Tuscan dry-stone terrace wall", False, "landscape 3:2"),
 ("anvil", "a medieval blacksmith's anvil on a tree-stump block", False, "square"),
 ("forge_bellows", "a pair of medieval leather forge bellows on a wooden frame", True, "landscape 3:2"),
 ("wall_shrine", "a small wall shrine niche with a painted Madonna image, a little roof and an oil lamp", False, "portrait 2:3"),
 ("wayside_cross", "a Tuscan wayside cross c.1300: chestnut post and crossbeam on a two-step stone base, small gabled board roof, carved painted corpus (Christus patiens, three nails, feet crossed, no crown of thorns), titulus board", True, "portrait 2:3"),
 ("grave_cross", "a simple wooden grave cross over an earth grave mound", True, "square"),
 ("tent", "a medieval canvas ridge tent on wooden poles", True, "square"),
 ("campfire_ring", "a ring of stones around a campfire with a cooking tripod and pot", False, "square"),
 ("brazier", "a medieval iron brazier on three legs", False, "portrait 2:3"),
 ("torch_bracket", "a wall torch in an iron bracket", False, "portrait 2:3"),
 ("lantern", "a medieval horn-paned iron lantern", False, "portrait 2:3"),
 ("weapon_rack", "a wooden rack holding plain spears", True, "square"),
 ("trestle_table", "a medieval trestle table with a bench", True, "landscape 3:2"),
 ("chest", "an iron-bound medieval wooden chest", True, "square"),
 # mill
 ("mill_house", "a medieval stone water-mill house with a timber upper floor and terracotta roof, mill race arch at its base", True, "square"),
 ("mill_wheel", "a large wooden undershot waterwheel with paddles, on its axle", True, "square"),
 ("millstone", "a pair of medieval millstones with a wooden hopper", False, "square"),
 ("mill_gears", "medieval wooden mill gearing: a pit wheel with wooden pegs meshing with a lantern pinion", True, "square"),
 ("sluice_gate", "a wooden sluice gate in a stone channel", True, "square"),
 ("footbridge", "a simple medieval plank footbridge on timber trestles over a stream", True, "landscape 3:2"),
 ("stepping_stones", "a row of flat stepping stones for a stream ford", False, "landscape 3:2"),
 # charcoal
 ("charcoal_kiln", "a medieval charcoal kiln (carbonaia): a round dome of stacked wood covered with earth and leaves, with small vent holes", True, "square"),
 ("wood_stack_charcoal", "a stack of cut oak and chestnut billets for charcoal making", True, "landscape 3:2"),
 # rocks & terrain
 ("rock_boulder", "a large weathered grey limestone boulder with lichen", False, "square"),
 ("rock_outcrop", "a limestone rock outcrop with ledges", False, "landscape 3:2"),
 ("rock_cliff", "a tall limestone cliff face module with cracks and ledges", False, "portrait 2:3"),
 ("rock_small_cluster", "a cluster of small rocks and pebbles", False, "square"),
 ("cave_mouth", "a low limestone cave mouth under a rocky overhang", False, "landscape 3:2"),
 # plants
 ("olive_tree", "an old gnarled Tuscan olive tree with a twisted split trunk and silvery-green crown", True, "square"),
 ("cypress", "a tall slender Italian cypress tree", True, "portrait 2:3"),
 ("umbrella_pine", "an Italian stone pine (umbrella pine) with a flat spreading crown", True, "portrait 2:3"),
 ("oak_bare", "a large downy oak tree in early March, bare branches with last brown leaves", True, "square"),
 ("holm_oak", "a dark evergreen holm oak tree with a dense rounded crown", True, "square"),
 ("chestnut_bare", "an old sweet chestnut tree in early March with a massive spiral-barked trunk and bare branches", True, "square"),
 ("grapevine_stake", "a pruned grapevine in March tied to a chestnut stake", True, "portrait 2:3"),
 ("vine_row", "a short row of pruned grapevines on stakes and a wire-free willow-tied pole line", True, "landscape 3:2"),
 ("broom_shrub", "a Spanish broom shrub, green rush-like stems", True, "square"),
 ("dry_grass_tuft", "a tuft of dry winter grass", True, "square"),
 ("ivy_patch", "a patch of climbing ivy hanging as if on a wall", True, "square"),
 ("reeds", "a clump of tall reeds and rushes", True, "portrait 2:3"),
 ("willow_pollard", "a pollarded riverside willow with new thin shoots", True, "square"),
 ("almond_blossom", "a small almond tree in white-pink blossom", True, "square"),
 ("blackthorn_bush", "a blackthorn bush in white blossom", True, "square"),
 ("juniper", "a twisted juniper bush", True, "square"),
 ("fern_clump", "a clump of bracken ferns", True, "square"),
 ("bramble", "a bramble thicket without fruit (March)", True, "square"),
 ("fig_tree", "a small fig tree with bare pale grey branches in March", True, "square"),
]

OBJ_STYLE = ("Single isolated game asset for image-to-3D modelling: the entire object fully visible and centred with a "
             "generous margin, nothing cropped, standing on nothing, on a plain flat uniform light-grey background "
             "(#c8c8c8), even soft diffuse studio lighting from the front, only a faint soft contact shadow, no scene, "
             "no ground plane, no other objects. Hand-painted realistic texture detail matching a gothic Tuscan c.1300 "
             "game (weathered honey stone, terracotta, aged oak, iron), period accurate. ")

def object_jobs():
    jobs = []
    for (nm, d, burns, asp) in OBJ:
        jobs.append(dict(id=f"objects/{nm}_front", folder="objects", file=f"{nm}_front.png", area="objects",
                         kind="obj_front", variant="calm", aspect=asp, desc=d, obj=nm,
                         view="Orthographic FRONT elevation, straight-on, no perspective. ", ref=None))
        jobs.append(dict(id=f"objects/{nm}_34", folder="objects", file=f"{nm}_34.png", area="objects",
                         kind="obj_34", variant="calm", aspect=asp, desc=d, obj=nm,
                         view="Three-quarter view from the front-left and slightly above (about 25 degrees), "
                              "the SAME object as the reference image, same design, materials and proportions, rotated. ",
                         ref=f"objects/{nm}_front"))
        if burns:
            jobs.append(dict(id=f"objects/{nm}_fire", folder="objects", file=f"{nm}_fire.png", area="objects",
                             kind="obj_fire", variant="fire", aspect=asp, desc=d, obj=nm,
                             view="Same three-quarter view as the reference image. ", ref=f"objects/{nm}_34"))
    return jobs

def all_jobs():
    ov = overview_jobs()
    ob = object_jobs()
    pro = [j for j in ov if j["area"] < "09"]
    act = [j for j in ov if j["area"] >= "09"]
    # order: prologue overviews, all objects, act 1 overviews
    return pro + ob + act

REVIEW = os.path.join(ROOT, "_tools", "review.json")

def load_raw(path):
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    return {}

def load_state(merge=True):
    """state.json (written only by runner) with review.json (written only by review.py) applied
    when the review refers to the same generated file (src)."""
    st = load_raw(STATE)
    if merge:
        for k, r in load_raw(REVIEW).items():
            s = st.get(k)
            if s and s.get("status") == "generated" and s.get("src") == r.get("src"):
                st[k] = dict(s, status=r["status"], note=r.get("note", ""))
    return st

def save_state(s):
    tmp = STATE + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(s, f, indent=1)
    os.replace(tmp, STATE)

def prompt_for(j):
    if j["kind"].startswith("obj"):
        if j["kind"] == "obj_fire":
            return ("Use your image generation tool to create exactly one " + j["aspect"] + " image. Do not write code to draw it. "
                    "Edit the attached reference image: keep the IDENTICAL object, design, viewpoint, framing and plain "
                    "light-grey background, but now the object is BURNING: layered orange-yellow flames, charring, "
                    "rising grey smoke and glowing embers, the object still fully visible and recognisable. "
                    + j["view"] + "Object: " + j["desc"] + ". " + OBJ_STYLE + NOPEOPLE + NOTEXT)
        return ("Use your image generation tool to create exactly one " + j["aspect"] + " image. Do not write code to draw it. "
                + ("Use the attached reference image as the exact design of the object. " if j["ref"] else "")
                + j["view"] + "Object: " + j["desc"] + ". " + OBJ_STYLE + NOPEOPLE + NOTEXT)
    a = next(x for x in AREAS if x["id"] == j["area"])
    extra = ("Fire note: " + a["fire_note"] + " ") if (a.get("fire_note") and j["variant"] == "fire") else ""
    if j["variant"] == "fire":
        return ("Use your image generation tool to create exactly one " + j["aspect"] + " image. Do not write code to draw it. "
                "Edit the attached reference image: keep the IDENTICAL composition, viewpoint, layout, buildings, trees "
                "and every numbered marker in the same place, but change the mood. " + j["mood"] + extra
                + "Subject: " + a["summary"] + j["view"] + PERIOD + STYLE + NOPEOPLE + NOTEXT.replace("No text", "No other text"))
    return ("Use your image generation tool to create exactly one " + j["aspect"] + " image. Do not write code to draw it. "
            + j["view"] + "Subject: " + a["summary"] + j["mood"] + PERIOD + STYLE + NOPEOPLE
            + (NOTEXT.replace("No text", "Apart from the numbered markers, no text") if j["kind"] == "map" else NOTEXT))

if __name__ == "__main__":
    js = all_jobs()
    from collections import Counter
    print(len(js), Counter(j["area"] for j in js))
