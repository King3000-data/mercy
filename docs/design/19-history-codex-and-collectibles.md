# 19 — Real History Codex and Collectibles

Status: **canon draft**. This document defines the codex's **two separate collections**, the findable objects that unlock them, and the full entry list.

## 1. Two collections, never mixed

| | **Real History** | **Lore** |
|---|---|---|
| What it is | Verified historical fact about the real places, people, objects, customs and laws the game uses | The game's fiction: Elias, the Remnant, the demons' doings, invented villagers, invented objects |
| Menu tab | **REAL HISTORY** (small flavour subtitle *Historia*) | **LORE** |
| Look | Parchment page, black and red ink, a **wax seal** icon (Siena's black-and-white *balzana*) at the top corner | Gold-leaf border, illuminated initial, no seal |
| First line of every entry | ***This is real history.*** | — |
| Content rule | **Only verified fact**, stated plainly. Nothing invented, no game characters, no "in the game…". If historians disagree, the entry says so. If a thing dates from after 1300, the header carries **"After 1300"** | Fiction. Where a Lore entry draws on a real fact it ends with a small link: *Based on real history: see Real History RH-005.* |
| Footer | **Sources:** line, always | none |
| Mixed entries | **Not allowed.** No fact/fiction split inside Real History | Allowed only as the "Based on real history" link |

**Why.** The user wants the real history to be unmistakable. A player should be able to trust every Real History page as a short, sourced history lesson.

**Writing rule for agents.** Every Real History entry must carry at least one source from §6 or a citation in its row. An unverified claim is cut, not flagged: [U] never appears on a player-facing Real History page. (In this design doc, [U] marks items still to be checked before the text ships.)

## 2. Collectible objects

Each Real History entry is unlocked by picking up a **findable object**. The object's 3D model and description are part of the entry.

| Object type | Examples | Typical hiding places |
|---|---|---|
| Letters and documents | A merchant's letter, a castellan's order, a pilgrim's safe-conduct | Desks, satchels, dead couriers, chests |
| Coins | Sienese denaro and grosso, the Florentine florin, the papal *provisino* of the Senate of Rome | Purses, broken jars, under floorboards |
| Seals and seal matrices | The Commune of Siena's seal, a guild seal, a bishop's seal | Notaries' rooms, the castellan's chest |
| Statute excerpts | The Sienese Constitutum of 1262, a guild statute | Town halls, notaries |
| Chronicle pages | A leaf in the manner of a city chronicle (Villani's account of the Jubilee: flagged After 1300) | Monastery libraries, inns |
| Maps and itineraries | Sigeric's itinerary stage list, a pilgrim's road list | Hospices, abbey scriptoria |
| Relic labels (*authentica*) | A parchment slip naming a saint's relic | Reliquary shrines (05) |
| Inscriptions | Rubbings of real inscriptions (Elias uses charcoal and linen) | Walls, tombs, fountains |
| Trade tools | A mason's square, a charcoal-burner's rake, a pilgrim's badge mould | Workshops, camps |
| Pilgrim badges | Lead badges of St Peter's keys and the Veronica | Pilgrim graves, markets in Rome |

**Rewards (small):** each pickup gives a few denari or one minor consumable. Every 10 Real History entries gives +1 inventory slot for consumables (max +5); completing a region's set gives a **title** for the journal ("Reader of Siena") and a short narrated recap. **No combat stats.** Real History counts toward 100% (07 §4): 125 entries are needed in the full game.

## 3. Counts

| Scope | Real History entries | Lore entries |
|---|---|---|
| **Demo** (Prologue + Act 1) | **20** (§4) | ~25 |
| **Full game** | **125** (§4 + §5; RH-121–122 are defined in 20 §7) | ~150 |

## 4. Demo entries (20): full text outline

Each entry: ID, title, the object that unlocks it, where, the facts the page states, and sources. Text on the page is 120–250 words, matter-of-fact.

| ID | Title | Object (where) | Facts the page states | Sources |
|---|---|---|---|---|
| RH-001 | **Monteriggioni** | Mason's survey cord (Tomas's workshop) | Siena founded the castle on Monte Ala, beside the Via Francigena, from 1213. The walls were built c.1214–19 to guard the road and watch Florence across the Elsa and Staggia valleys. The site's land was bought from local lords | comune.monteriggioni.si.it (Storia); it.wikipedia "Monteriggioni" |
| RH-002 | **The walls and fourteen towers** | Rubbing of a tower's mason's mark (wall-walk) | A ring of walls about 570 m around the hilltop with 14 square towers. The towers were later cut down in height. Charcoal-filled ditches (*carbonaie*) outside the walls could be fired against attackers [U: confirm carbonaie on primary source] | comune.monteriggioni.si.it; sienatoscana.it |
| RH-003 | **The two gates** | Iron key ring (the castellan's quarters) | Two gates: the **Porta Romea** or Porta Franca, facing south towards Siena and Rome, and the **Porta Fiorentina** or Porta San Giovanni, facing north towards Florence | sienatoscana.it; it.wikipedia "Monteriggioni" |
| RH-004 | **The pieve of Santa Maria Assunta** | The dedication date rubbing (the church) | A Romanesque church on the piazza, built with the castle in the 13th century: single nave, square chancel, plain travertine façade. In 1235 the peace between Siena and Florence was accepted in it. It was raised to pieve in 1296 | it.wikipedia "Chiesa di Santa Maria Assunta (Monteriggioni)"; Repetti, *Dizionario geografico* (1833–46) |
| RH-005 | **Monteriggioni betrayed, 1254** | Purse of 13 Florentine coins (the gatehouse) | In 1254 the castle was handed to the Florentines by its own garrison, unpaid and bribed. Siena got it back by the peace | it.wikipedia "Monteriggioni"; Villani, *Nuova Cronica* [U: book and chapter] |
| RH-006 | **Montaperti, 4 September 1260** | A rusted crossbow bolt (the terraces) | Siena and its Ghibelline allies, with Manfred's German knights, defeated Florence at Montaperti, east of Siena. Dante remembers the Arbia "coloured red" (*Inferno* X.85–86) | Britannica "Battle of Montaperti"; Dante, *Inferno* X |
| RH-007 | **Siena gives itself to the Virgin, 1260** | A pilgrim's copy of the vow (the church) | On the eve of Montaperti, the syndic Buonaguida Lucari led the people barefoot to the cathedral and gave the keys of the city to the Virgin Mary. Siena called itself *Civitas Virginis*, the city of the Virgin | Opera della Metropolitana di Siena; it.wikipedia "Battaglia di Montaperti" |
| RH-008 | **Colle di Val d'Elsa, 1269** | Broken spur (the gorge) | In June 1269 Florence and its Angevin allies beat Siena at Colle; the Sienese leader Provenzan Salvani was killed. Dante places him among the proud (*Purgatorio* XI) | Britannica "Provenzano Salvani"; Dante, *Purgatorio* XI |
| RH-009 | **Siena under the Nine** | Grosso coin (the castellan's chest) | From 1287 Siena was governed by the Nine (*Nove*), drawn from merchant families. They held power until 1355 and kept Siena allied with Guelph Florence | Bowsky, *A Medieval Italian Commune* (1981) |
| RH-010 | **The coins of Siena** | Denaro (any purse, first find) | Siena minted silver denari and, later, the larger silver *grosso*, with the legend **SENA VETVS** around a large S and a cross on the other side | Numista; Museo di Santa Maria della Scala (coin collection) [U: legend wording per type] |
| RH-011 | **The Via Francigena** | Copy of Sigeric's stage list (the abbey) | The pilgrim road from Canterbury to Rome. Archbishop Sigeric recorded his stages on the way home from Rome around 990. Monteriggioni was built beside it | Ortenberg, "Archbishop Sigeric's journey" (1990); viefrancigene.org |
| RH-012 | **Abbadia a Isola** | Abbey charter seal impression (the abbey) | The abbey of San Salvatore all'Isola was founded in 1001 by Ava, widow of Ildebrando of the Lambardi of Staggia. It stood in marsh ("isola") on the Francigena and kept a hospice for pilgrims. It is identified with Sigeric's stage *Burgenove* [U: identification, scholars differ] | comune.monteriggioni.si.it; it.wikipedia "Abbadia a Isola" |
| RH-013 | **Charcoal-burners of the Montagnola** | Charcoal-burner's rake (the metati) | The wooded Montagnola west of Monteriggioni was worked for charcoal and for the golden "Siena yellow" marble used in Siena's cathedral | it.wikipedia "Montagnola Senese"; Opera della Metropolitana |
| RH-014 | **The mason's trade** | Mason's square (the workshop) | Masons in Siena were organised in a guild with its own statute; cathedral work was run by the *Opera* of the cathedral | Siena State Archive guild statutes (Statuto dei maestri di pietra, 1292) [U: date] |
| RH-015 | **The Lenten fast in 1300** | A Lenten fish-seller's tally (the village) | Lent meant one meal a day, taken after None, with no meat, and usually no eggs or dairy. Fish, bread, legumes, greens and oil were the food of Lent | Aquinas *ST* II-II q.147; Bynum, *Holy Feast and Holy Fast* (1987) |
| RH-016 | **Confession once a year: Lateran IV** | A priest's penitential booklet (the church) | The Fourth Lateran Council (1215), canon 21 *Omnis utriusque sexus*, required every Christian of the age of discretion to confess to their own priest at least once a year and to receive Communion at Easter | Lateran IV, c.21 (Fordham Medieval Sourcebook) |
| RH-017 | **The reserved Sacrament under lock** | Aumbry key (the church) | Lateran IV, canon 20, ordered that the Eucharist and the holy oils be kept locked in churches, so no one could take them for profane use | Lateran IV, c.20 |
| RH-018 | **The paternoster cord** | Bone beads on a cord (Monna Lena's house) | Lay people counted repeated *Paternosters* and *Aves* on strings of beads. The full rosary of fifteen mysteries came later | Winston-Allen, *Stories of the Rose* (1997) |
| RH-019 | **Dante's giants of Monteriggioni** — *written after 1300* | A pilgrim's later copy (bonus: given after the demo's last burial) | In *Inferno* XXXI.40–45 Dante compares the giants ringing the pit of hell to the towers crowning Monteriggioni's round wall. The *Inferno* was written after 1300 (c.1306–1314), though its story is set in Holy Week 1300 | Dante, *Inferno* XXXI.40–45; Britannica "Divine Comedy" |
| RH-020 | **The Jubilee of 1300 announced** | Copy of a crier's notice (the abbey) | On 22 February 1300 Pope Boniface VIII issued *Antiquorum habet fida relatio*, granting to those *"truly penitent and confessed"* who visited the basilicas of St Peter and St Paul *"the most full pardon"* (*plenissimam veniam*): in the language of the time, remission of the temporal punishment due to sins already forgiven. Romans had to visit for 30 days, others for 15. The bull grants nothing to the dead, and nothing for money | *Extravagantes communes* V.9.1; Thurston, *The Holy Year of Jubilee* (1900) |

## 5. Full game entries (RH-021 to RH-120)

One line each here; the shipped page is 120–250 words with the same sources.

### 5.1 Siena (Act 2)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 021 | Santa Maria della Scala | Hospital opposite Siena cathedral, first documented in 1090; cared for pilgrims, the sick and foundlings | santamariadellascala.com |
| 022 | Siena cathedral in 1300 | Building and enlargement under the Opera; Nicola Pisano's pulpit 1265–68 | Opera della Metropolitana |
| 023 | The Madonna "dagli occhi grossi" | The panel before which the 1260 vow was made, now in the Museo dell'Opera | Opera della Metropolitana |
| 024 | The Biccherna covers | Painted wooden covers of the treasury's account books, from 1258 | Archivio di Stato di Siena |
| 025 | The Constitutum of 1262 | Siena's Latin city statute | Archivio di Stato; Zdekauer ed. (1897) |
| 026 | The Campo and the Palazzo Pubblico | Town hall begun 1297–98 | Comune di Siena; Bowsky |
| 027 | Fonte Branda | Fountain documented 1081, rebuilt 1246 | it.wikipedia "Fonte Branda" |
| 028 | The Bottini | Underground water tunnels feeding Siena's fountains | La Diana association; Comune di Siena |
| 029 | St Ansanus | Patron of Siena, "baptiser of the Sienese", martyred c.304 | *Bibliotheca Sanctorum* |
| 030 | The Florentine florin | Gold coin from 1252: lily and St John the Baptist | Britannica "Florin" |
| 031 | Sienese banking | The Bonsignori's "Gran Tavola", failing in the 1290s, collapsing 1298 | English, *Enterprise and Liability in Sienese Banking* (1988) |
| 032 | Duccio's Rucellai Madonna | 1285, for Santa Maria Novella, Florence | Uffizi |
| 033 | Duccio's Maestà — *After 1300* | Carried to the cathedral in procession in 1311 | Opera della Metropolitana |
| 034 | Guelphs and Ghibellines | Factions for pope or emperor; their meaning by 1300 | Britannica |
| 035 | The Liber Sextus, 1298 | Boniface VIII's collection of canon law | Liber Sextus (Friedberg ed.) |

### 5.2 Val d'Orcia and the road south (Acts 2–3)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 036 | San Quirico d'Orcia | Collegiate church on the Francigena | Comune di San Quirico |
| 037 | Bagno Vignoni | Hot-spring pool used by travellers | it.wikipedia |
| 038 | Radicofani | Fortress on the papal–Sienese border; Ghino di Tacco | Boccaccio *Decameron* X.2; Dante *Purg.* VI |
| 039 | Pilgrim hospices | Typical rules: one night, care for the sick | Stopani, *La Via Francigena* (1988) |
| 040 | Safe-conducts | Letters protecting travellers | Birch, *Pilgrimage to Rome* (1998) |
| 041 | Tolls and gabelles | Road and gate dues | Bowsky |
| 042 | The pilgrim's scrip and staff | Blessed in a rite before departure | Webb, *Pilgrims and Pilgrimage* (2001) |

### 5.3 Cortona, Trasimeno, Perugia (Acts 3–4)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 043 | Cortona | Hill city above the Val di Chiana | Comune di Cortona |
| 044 | Margaret of Cortona | Penitent, died 22 February 1297, venerated locally at once; canonised 1728 | *Legenda* by Giunta Bevegnati |
| 045 | Franciscans of Cortona | Elias of Cortona built San Francesco (1245) | it.wikipedia |
| 046 | Lake Trasimeno | Hannibal's victory, 217 BC | Livy XXII |
| 047 | Isola Maggiore | Tradition: St Francis kept Lent there | *Fioretti* ch.7 |
| 048 | Perugia's Fontana Maggiore | Nicola and Giovanni Pisano, 1277–78 | Comune di Perugia |
| 049 | The flagellants of 1260 | Penitent processions begun at Perugia by Raniero Fasani | Dickson, "The Flagellants of 1260" (1989) |
| 050 | The Templars of San Bevignate | Templar church in Perugia, mid-13th century | it.wikipedia "Chiesa di San Bevignate" |
| 051 | The military orders in 1300 | Templars (suppressed 1312), Hospitallers; houses on pilgrim roads | Britannica; Barber, *The New Knighthood* |
| 052 | Perugia's Studium | University from 1308 — *After 1300* | Università di Perugia |

### 5.4 Assisi and the Spoleto valley (Acts 5–6)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 053 | St Francis of Assisi | 1181/2–1226; canonised 1228 | Thomas of Celano |
| 054 | The Basilica of San Francesco | Begun 1228; Upper Church frescoes, the St Francis cycle (attribution to Giotto disputed) | Sacro Convento |
| 055 | The San Damiano cross | 12th-c. painted cross; Francis's call | Protomonastero di Santa Chiara |
| 056 | St Clare | 1194–1253; canonised 1255 | Bull *Clara claris praeclara* |
| 057 | The Portiuncula pardon | Indulgence of 2 August | Brooke, *The Image of St Francis* |
| 058 | Spello and Foligno | Roman gates; Foligno on the Flaminia | Comuni |
| 059 | Spoleto | Duchy capital; cathedral mosaic of 1207 | Duomo di Spoleto |
| 060 | The Via Flaminia | Roman road Rome–Rimini | Britannica |
| 061 | Trevi's olives | Olive oil economy of the Spoleto valley | Grohmann (regional history) [U] |
| 062 | Horse fairs and draught animals | Oxen, mules, horses on roads | Langdon, *Horses, Oxen…* |

### 5.5 The Valnerina, Sabina, Farfa (Acts 7–8)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 063 | Norcia and St Benedict | Benedict born at Norcia c.480 | Gregory, *Dialogues* II |
| 064 | The Rule of St Benedict | Hours of the Office, work, hospitality | *Regula* ch.53 |
| 065 | Farfa Abbey | Imperial abbey in Sabina | Gregory of Catino, *Regestum Farfense* |
| 066 | The *Regestum Farfense* | Charter register made c.1100 | Biblioteca Apostolica Vaticana |
| 067 | The noonday devil | Ps 90:6 (Vulgate), *daemonio meridiano*; Cassian on acedia | Cassian, *Institutes* X |
| 068 | Catalan mercenaries | Almogàvers in Italy in the War of the Sicilian Vespers | Muntaner, *Crònica* |
| 069 | The Sicilian Vespers, 1282 | Revolt against Charles of Anjou | Runciman, *The Sicilian Vespers* |

### 5.6 Palestrina and the Colonna (Act 9)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 070 | The Colonna family | Roman baronial family; cardinals Giacomo and Pietro | Paravicini Bagliani, *Boniface VIII* |
| 071 | 3 May 1297 | Stefano Colonna seized papal treasure on the Via Appia | Boase, *Boniface VIII* (1933) |
| 072 | 10 May 1297: *In excelsis* | Boniface deposed the two Colonna cardinals | Boase |
| 073 | The crusade against the Colonna | Preached against them in 1297 | Boase |
| 074 | Palestrina surrenders, 1298 | The Colonna submitted at Rieti in autumn 1298; the town was razed | Boase; Paravicini Bagliani |
| 075 | "Long promise, short keeping" | Dante's Guido da Montefeltro (*Inferno* XXVII) and the broken promise to Palestrina | Dante *Inf.* XXVII |
| 076 | Ancient Praeneste | Temple of Fortuna Primigenia under the medieval town | Britannica "Praeneste" |
| 077 | St Agapitus | Boy martyr, patron of Palestrina | *Martyrologium Romanum* |
| 078 | *Lapis abscissus*, 1299 | Bull describing Palestrina's destruction [U: text] | Boase |
| 079 | Celestine V | Elected July 1294, abdicated 13 Dec 1294, died 1296 at Fumone | Britannica |

### 5.7 Rome and the Jubilee (Acts 10–12)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 080 | Boniface VIII | Benedetto Caetani, pope 1294–1303 | Paravicini Bagliani |
| 081 | Old St Peter's | Constantinian basilica | Krautheimer, *Rome: Profile of a City* |
| 082 | St Paul outside the Walls | The other Jubilee basilica | Krautheimer |
| 083 | The Lateran | The pope's cathedral and palace | Krautheimer |
| 084 | The Veronica | The cloth shown to Jubilee pilgrims at St Peter's | Villani; Dante *Par.* XXXI |
| 085 | The crowds on the bridge | Dante's two-way traffic at Castel Sant'Angelo (*Inf.* XVIII.28–33) | Dante |
| 086 | Villani at the Jubilee — *After 1300* | He went, and decided to write his chronicle | Villani, *Nuova Cronica* |
| 087 | The Lateran Jubilee fresco | Fragment showing Boniface (attribution disputed) | Musei Vaticani / Lateran |
| 088 | Castel Sant'Angelo | Hadrian's tomb, papal fortress | Britannica |
| 089 | The Pantheon as a church | Santa Maria ad Martyres since 609 | Britannica |
| 090 | Pilgrim badges in Rome | Lead badges of Peter and Paul and the Veronica | Spencer, *Pilgrim Souvenirs* |
| 091 | The Cardinal Penitentiary | Office granting absolutions reserved to the pope | Göller, *Die päpstliche Pönitentiarie* |
| 092 | The Senate of Rome | Communal government on the Capitol | Krautheimer |
| 093 | The papal marshal | Keeper of order at the papal court | Paravicini Bagliani |
| 094 | Unam Sanctam — *After 1300* | 1302 | Bull text |
| 095 | Anagni — *After 1300* | The outrage of 1303 | Boase |

### 5.8 Liturgy, sacraments and devotion (all acts)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 096 | The Easter Vigil in 1300 | Celebrated on Holy Saturday morning | Durandus, *Rationale* VI |
| 097 | Tenebrae | Office of the last three days of Holy Week | *Ordo* of the papal court |
| 098 | Lenten veils | Images veiled in Lent; the Lenten curtain | Durandus I.3 |
| 099 | Holy water | Blessed water, salt and exorcism prayers | *Rituale* tradition; Durandus IV |
| 100 | Transubstantiation | Lateran IV, c.1 (1215) | Lateran IV |
| 101 | Corpus Christi | Feast extended by Urban IV, 1264 | Bull *Transiturus* |
| 102 | Purgatory at Lyon II | 1274 profession of faith | Lyon II (Denzinger 856–858) |
| 103 | Indulgences | Remission of temporal punishment for sins already forgiven, granted by the Church on conditions; never forgiveness of guilt or licence to sin. The treasury theology was taught by Aquinas and Bonaventure; defined by Clement VI in 1343 (*After 1300* note); application to the dead taught explicitly by Sixtus IV in 1476 (*After 1300*) | Aquinas *ST* Suppl. q.25–27; *Unigenitus*; *Salvator noster*; CCC 1471 |
| 125 | False pardoners and Lateran IV | Canon 62 (1215) forbade selling relics, showing new relics without papal approval, and deceiving alms-collectors | Lateran IV c.62 |
| 104 | The Ave Maria in 1300 | The short, scriptural form | Thurston, "The Hail Mary" (1902) |
| 105 | The Office of the canonical hours | Matins to Compline | *Regula Benedicti*; Durandus V |
| 106 | Bells in Holy Week | Silent from the Gloria of Holy Thursday | Durandus |
| 107 | *Christus patiens* and *triumphans* | Two painted cross types; Giunta Pisano, Cimabue, Giotto | 13 §2.7 sources |
| 108 | St Michael the Archangel | Cult at Monte Gargano | *Liber de apparitione* |
| 109 | Guardian angels | Doctrine in Aquinas *ST* I q.113 | Aquinas |
| 110 | Exorcism in 1300 | Exorcists as a minor order; exorcism of the baptised | Durandus II; Gratian |

### 5.9 Daily life, trades and law (all acts)
| ID | Title | Key facts | Sources |
|---|---|---|---|
| 111 | The canonical-hour day | Bells telling the time; no public clocks yet in Tuscany | Dohrn-van Rossum, *History of the Hour* |
| 112 | Charcoal and iron | Charcoal for forges and towns | Montagnola studies |
| 113 | Notaries | Who wrote contracts and wills | Bowsky |
| 114 | Inns and hospitality | Inn rules, prices | Szabó, *Gastfreundschaft* |
| 115 | Mills and millers | Water mills on the Staggia and Elsa | Repetti |
| 116 | Vines and olives | Terrace farming, *mezzadria* beginnings | Pinto, *La Toscana nel tardo medioevo* |
| 117 | Weights and measures | The Sienese *staio*, *braccio* | Bowsky |
| 118 | Law on violence | Fines and penalties in city statutes | Constitutum 1262 |
| 119 | Crossbows | Communal militias and the crossbow | Waley, *Siena and the Sienese* |
| 123 | Dante's mountain of Purgatory — *After 1300* | *Purgatorio* (written c.1308–1315): a mountain in the southern sea, terraces of purgation, the earthly paradise at the top. An image, not doctrine; the doctrine is Lyon II (RH-102) | Dante, *Purgatorio* I–XXVII |
| 124 | The Greeks and the fire of purgatory | At Lyon II (1274) and Florence (1438–39) the Greeks accepted purification after death but questioned a material fire; Lyon II's formula does not mention fire | Denzinger 856; Florence, *Laetentur caeli* |
| 120 | Monteriggioni after 1300 — *After 1300* | Held by Siena until 1554, when it surrendered to the Medici and imperial army | comune.monteriggioni.si.it |

## 6. Lore collection (fiction)

Lore entries are unlocked by the story, enemies, NPC records and fictional objects. Examples:
- **L-001 The Palestrina Remnant.** *Based on real history: see RH-074.*
- **L-002 Fra Ugolino's pact** (01 §2a). No link: pure fiction.
- **L-003 Legion at Monteriggioni.** *Based on Scripture: Mark 5; see RH-110.*
- **L-004 Messer Ranieri di Guccio, castellan.** *Based on real history: see RH-009.*
- **L-005 Gualtieri the watchman.** *Based on real history: see RH-005.*
- **L-006 The Door** (the Signs page; 09 §12).
- Bestiary entries (06 §3 folklore, §4a demon tiers): every one is Lore.

## 7. UI (with 16)
- Two tabs, side by side: **REAL HISTORY** (seal icon) and **LORE** (gold initial). Different paper, ink and type.
- Real History filters: region, theme (place, person, law, liturgy, trade, coin), "After 1300".
- Each entry's page: the 3D object turning, the title, ***This is real history.***, the text, **Sources:** in a smaller hand.
- Lore pages that draw on fact carry the link button to the Real History page; Real History pages never link to Lore.
- The pickup toast for a Real History object shows the seal and says "Real History: *Monteriggioni*".

## Sources
- comune.monteriggioni.si.it (Storia del castello); sienatoscana.it; it.wikipedia "Monteriggioni", "Abbadia a Isola", "Chiesa di Santa Maria Assunta (Monteriggioni)", "Battaglia di Montaperti"; E. Repetti, *Dizionario geografico fisico storico della Toscana* (1833–46).
- W. Bowsky, *A Medieval Italian Commune: Siena under the Nine* (1981); D. Waley, *Siena and the Sienese in the Thirteenth Century* (1991).
- T. S. R. Boase, *Boniface VIII* (1933); A. Paravicini Bagliani, *Bonifacio VIII* (2003); H. Thurston, *The Holy Year of Jubilee* (1900).
- Dante, *Commedia* (Petrocchi text); G. Villani, *Nuova Cronica* (Porta ed.).
- Lateran IV (1215), Lyon II (1274): Fordham Medieval Sourcebook; Denzinger.
- V. Ortenberg, "Archbishop Sigeric's journey to Rome in 990", *Anglo-Saxon England* 19 (1990); R. Stopani, *La Via Francigena* (1988); D. Birch, *Pilgrimage to Rome in the Middle Ages* (1998).
- R. Krautheimer, *Rome: Profile of a City, 312–1308* (1980).
- Entries marked [U] in this design doc must be checked before their text ships.
