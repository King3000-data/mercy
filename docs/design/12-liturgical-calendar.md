# 12 — The Liturgical Calendar of 1300 (definitive)

This is the one calendar for MERCY. Every other doc, scene, card and line of dialogue uses these dates. If a scene needs a different date, change it here first and then update the other docs.

All dates use the **Julian calendar**, which Italy used in 1300. Modern equivalents are given only where they help, such as sunrise. The Gregorian date is Julian + 8 days in 1300.

## 1. Easter 1300: computed and checked

| Method | Result |
|---|---|
| Julian computus (Meeus' Julian algorithm: a = Y mod 4, b = Y mod 7, c = Y mod 19, d = (19c + 15) mod 30, e = (2a + 4b − d + 34) mod 7; month = ⌊(d + e + 114)/31⌋, day = ((d + e + 114) mod 31) + 1) | Y = 1300 → a = 0, b = 5, c = 8, d = 17, e = 1 → **month 4, day 10** |
| Weekday check (Julian Day Number of 10 April 1300 Julian, mod 7) | **Sunday** |
| Golden number | c + 1 = 9; paschal full moon 9 April (Saturday), so Easter is the following Sunday |

**Easter Day 1300 = Sunday 10 April (Julian).** The user's belief is confirmed. The calculation was run in Python for this doc. The algorithm is the standard Julian computus that the medieval Church used: 19-year lunar cycle, equinox fixed at 21 March.

## 2. The Jubilee timeline

| Date (Julian) | Day | Event | Source |
|---|---|---|---|
| 24 Dec 1299 | Thu | Crowds gather at St Peter's on Christmas Eve because of rumours of a centennial pardon. | Medievalists.net; Stefaneschi, *De centesimo seu iubileo anno* |
| 25 Dec 1299 | Fri | Christmas. The Roman year began at Christmas, so the Jubilee "year" counts from here. | Toynbee/Princeton Dante Project, "Giubileo" |
| 22 Feb 1300 | Mon (Chair of St Peter) | Boniface VIII issues *Antiquorum habet fida relatio*. It is retroactive to Christmas 1299. Conditions: confession, contrition, and visits to the basilicas of St Peter and St Paul, 30 days for Romans and **15 days for pilgrims from outside**. | Princeton Dante Project; Senato, *Antiquorum habet* exhibition |
| Fridays and solemn feasts | — | The Veronica is shown at St Peter's. Villani reports about 200,000 pilgrims in Rome at a time. | Villani, *Cronica* VIII.36; vatican.va Jubilee 2000 history page |
| 1300 | — | Two-way traffic on the Ponte Sant'Angelo for the crowds (Dante, *Inf.* XVIII 28–33, describing the 1300 Jubilee). | Princeton Dante Project commentary |

**Story consequence (keep):** Tomas planned the trip so the family would arrive by Passion Sunday eve and finish their **15 days of visits** by the Easter Vigil. Leaving Monteriggioni on Friday 11 March gets them to Rome on about 26 March by the Via Francigena (about 290 km, 14 walking days). That is why they leave in early Lent, not in Holy Week.

## 3. Lent and Eastertide, 1300

| Date | Day | Liturgical day | Notes for the game |
|---|---|---|---|
| 24 Feb | Wed | Ash Wednesday | Lent begins. The Lenten veil goes up before the sanctuary. |
| 28 Feb | Sun | Lent I (*Invocabit*) | Some churches veil crosses from this day (Durandus). |
| 2, 4, 5 Mar | Wed, Fri, Sat | Lenten Ember Days | |
| 6 Mar | Sun | Lent II (*Reminiscere*) | |
| **10 Mar** | **Thu** | Thursday after Lent II | **PROLOGUE: the night vigil at Santa Maria Assunta** |
| 13 Mar | Sun | Lent III (*Oculi*) | Elias hears Sunday Mass in Siena. |
| 20 Mar | Sun | Lent IV (*Laetare*) | Rose day; the hardship of Lent is relaxed for one day. |
| 25 Mar | Fri | Annunciation | Falls in Lent; kept as a feast. Elias is in Assisi. |
| 27 Mar | Sun | Passion Sunday (*Iudica*) | Crosses and images veiled everywhere that has not already done so ("Jesus autem abscondebat se", Jn 8:59). |
| 3 Apr | Sun | Palm Sunday | Blessing and procession of palms (olive in Tuscany and Lazio). |
| 6 Apr | Wed | Spy Wednesday | Tenebrae, anticipated in the evening. Elias reaches Rome. |
| 7 Apr | Thu | Holy Thursday | Morning Mass of the Lord's Supper. Bells fall silent after the Gloria. Altars stripped. Mandatum (washing of feet). |
| 8 Apr | Fri | Good Friday | Morning Mass of the Presanctified: readings, Passion, solemn prayers, unveiling and veneration of the Cross (*Ecce lignum crucis*, Improperia). The priest alone communicates from the Host reserved on Thursday. |
| 9 Apr | Sat | Holy Saturday | **The Easter Vigil, celebrated in the MORNING** (see §6). The Gloria brings the bells back. |
| **10 Apr** | **Sun** | **EASTER** | Epilogue. |
| 19 May | Thu | Ascension | Possible epilogue card. |
| 29 May | Sun | Pentecost | Possible epilogue card. |

Weekdays were computed from Julian Day Numbers and cross-checked: 22 Feb 1300 = Monday, 25 Dec 1299 = Friday, 25 Mar 1300 = Friday.

## 4. The prologue: Thursday 10 March **1295** (and the raid, Thursday 10 March 1300)

> **Revised (Dec 2026):** the prologue is now set **five years earlier**. Full computation and reasoning are in [timeline.md](timeline.md) §2. Easter 1295 fell on 3 April, so **10 March 1295 was the Thursday of the third week of Lent**. The station was at Sts Cosmas and Damian, with the Introit *Salus populi*, Jer 7:1–7 and Lk 4:38–44. On **10 March 1300**, the fifth anniversary and also a Thursday (in the second week of Lent), the Remnant raids Monteriggioni offscreen, and the playable 1300 game begins at dawn on Fri 11 March. The table below describes the **1295** night; the church in 1295 has no font and no 1299 bell (timeline §2).

| | |
|---|---|
| Liturgical day | **1295:** Thursday in the third week of Lent (a Lenten feria; station at Sts Cosmas and Damian; Introit *Salus populi*). *(In 1300 the same date is the Thursday of the second week.)* |
| Place | Santa Maria Assunta, Monteriggioni: the real church of Siena's walled castle (13 §2.1). **In 1295 it is still a parish church under the pieve of Marmoraia, with no font; it becomes a pieve in 1296.** The patronal feast, the Assumption on 15 Aug, falls outside the game's calendar |
| Approx. sunset | ~18:10–18:15 local solar time (equinox fell about 12 March Julian; approximate, not astronomically verified) |
| Vespers and vigil | Anselm teaches Mira after Vespers (20). The family keeps the anniversary vigil for their mother Cecilia (d. 10 Mar 1289); a dawn Mass for her is promised. |
| The attack | About the third hour of the night (~21:00) |
| Tomas and Anselm die | Before midnight |
| Elias leaves the church | Toward the end of the night (~05:00); Act 1 opens at first light on Friday 11 March, a day of Lenten abstinence |

**What is true in the church that night (corrects the demo):**
- **Bells ring normally in Lent.** They fall silent only from the Gloria of Holy Thursday to the Gloria of the Vigil. The ominous bell works on a different logic: "No one rings at this hour, and no one is at the rope." The demo's lines at `church.js:706`, `game.js:1177` and the old "Holy Thursday" card at `church.js:666` must change (see 14).
- **Lenten veil:** a large plain linen veil hangs across the sanctuary before the high altar, from Lent I (Durandus records the custom).
- **Crosses and images:** Santa Maria Assunta follows the custom Durandus describes of veiling them from Passion Sunday. On 10 March the painted cross is therefore **unveiled**. Durandus records both customs, Lent I and Passion Sunday, so either is defensible. This choice keeps the demo's Cimabue-type cross visible and lets Rome's Good Friday unveiling pay off later.
- **The Blessed Sacrament** is reserved in a **locked wall aumbry on the Gospel side** of the sanctuary, with a burning lamp. The lock is required by Lateran IV can. 20. Medieval Italy used several forms. Righetti, cited by Folsom, says a locked chest *on* the altar (the propitiatorium) was "rather widespread in Italy in the thirteenth and fourteenth centuries", and the aumbry, the sacristy and the hanging pyx or dove were also in use. The wall aumbry is a defensible choice and keeps the demo asset, but it is **not** the single "commonest" form (see 13 §2.4).

## 5. The journey: every act dated and walked

Route lengths are modern path or road figures. The Siena–Rome stages come from published Via Francigena tables: Siena–Ponte d'Arbia 23.6–25.7 km, San Quirico–Radicofani 32–32.5 km, Siena–Rome 270–277 km. Other legs are **estimates from modern roads (unverified to ±15%)**. Walking speed is 25–30 km per day for a fit 16-year-old in March and April. The route is east of the Via Francigena because Elias is following Bernardo's company to the ruins of Palestrina (see 01).

| Act | Dates (1300) | Days | Leg walked | km (approx.) | Per walking day |
|---|---|---|---|---|---|
| Prologue — The Vigil | Thu 10 Mar, night | — | — | — | — |
| 1 — The Burning Valley | Fri 11 – Sat 12 Mar | 2 | Monteriggioni, the Montagnola, Abbadia a Isola | ~15 (local) | — |
| 2 — The Broken Table | Sun 13 – Tue 15 Mar | 3 | Monteriggioni → Siena | 20 | 20 |
| 3 — The Penitent's Town | Wed 16 – Sat 19 Mar | 4 | Siena → Asciano → Sinalunga → Cortona (Val di Chiana marsh) | ~75 | 25 (3 days) |
| 4 — The Lake | Sun 20 (*Laetare*) – Tue 22 Mar | 3 | Cortona → Trasimeno (north shore, boat to Isola Maggiore) → Perugia | ~55 | 27.5 |
| 5 — The Little Poor Man | Wed 23 – Fri 25 Mar (Annunciation) | 3 | Perugia → Assisi | 25 | 25 |
| 6 — The Road of Tobit | Sat 26 – Mon 28 Mar (Passion Sunday 27th) | 3 | Assisi → Foligno → Trevi → Spoleto, Monteluco | ~50 | 25 |
| 7 — The Gorge | Tue 29 – Wed 30 Mar | 2 | Spoleto → Somma pass → Terni → Marmore falls → Narni | ~49 | 24.5 |
| 8 — The Abbey | Thu 31 Mar – Sat 2 Apr | 3 | Narni → Otricoli → across the Tiber → Farfa | ~50 | 25 |
| 9 — Salt | Sun 3 (Palm Sunday) – Mon 4 Apr | 2 | Farfa → Palombara → Tivoli (Palm Sunday) → Palestrina | ~75 | 25 (3 marches; Sat 2nd afternoon departure) |
| 10 — The Wilderness | Tue 5 Apr, day and night | 1 | Palestrina → the Campagna by Via Praenestina, aqueducts | ~37, forced march | 37 (one long day into night) |
| 11 — The City of Pilgrims | Wed 6 – Thu 7 Apr (Holy Thursday) | 2 | Porta Maggiore → Lateran → Ponte Sant'Angelo → St Peter's → St Paul's | ~15 within Rome | — |
| 12 — The Vigil | Fri 8 (Good Friday) – Sat 9 Apr, morning | 2 | Rome (Lateran) | — | — |
| Epilogue | Sun 10 Apr, Easter | — | St Peter's, then home (later cards) | — | — |

**Totals:** about 440 km in 27 days, 11 March to 6 April. There are about 16 walking days averaging about 27 km, well inside the 25–30 km per day rule, plus 11 days of story (cities, fights, illness, burial).

**Why the pursuer keeps pace with riders:** the company's mounted core rides ahead to each "name on the list" (see 01). Its foot soldiers, carts and captives, including Mira, move at walking pace. Bernardo also waits at Palestrina for Palm Sunday to gather the Remnant. He wants Rome in Holy Week, and he keeps to that schedule.

## 6. The Easter Vigil in 1300: the morning hour

Over the Middle Ages the Vigil moved "first to the evening hours, then to the afternoon, and finally to the morning hours of Holy Saturday". That is the history given by the Sacred Congregation of Rites' decree of 9 Feb 1951 (*AAS* 43, 129). The 1910 *Catholic Encyclopedia* says the same: a Saturday morning service "by a singular anachronism". Some sources date the full shift to the morning to the 14th century. By 1300 a **morning or late-morning** celebration in Rome is the most likely practice, but the exact hour in Rome in 1300 is **not verified**.

**Decision:** the 1300 Vigil at the Lateran begins at about the third hour of daylight (~09:00) on Saturday 9 April. Its order follows the medieval Roman shape: the new fire is struck outside the church; the triple candle is lit with *Lumen Christi* (the three-branched candle of medieval use); the deacon sings the *Exsultet* over the paschal candle *in daylight*, praising "this night"; the twelve prophecies are read; the font is blessed; the Litany is sung; then Mass with the **Gloria, when every bell in Rome rings again**; then short Vespers within the Mass. The finale of the game plays across this morning.

The incongruity is used on purpose: the Church sings "*Haec nox est*" in sunlight. Elias, who has fought all night, hears a hymn to a night that is already over.

## 7. Hours of the day (for cards and scheduling)

| Canonical hour | Approx. clock, early April | Use in game |
|---|---|---|
| Matins/Lauds (night) | 02:00–05:00 | In Holy Week, anticipated the evening before as **Tenebrae** (Wed/Thu/Fri evenings); the candles of the hearse are put out one by one |
| Prime | sunrise (~06:05 on 11 Mar; ~05:16 on 9 Apr) | Shrines open; pilgrims set out |
| Terce | ~09:00 (computed ~08:40 on 9 Apr in Rome; 18 §4.2) | Holy Saturday Vigil begins (decision above; *confirmed by user 2026-12-06*) |
| Sext | ~12:00 | The noonday devil (Act 7) |
| None | ~15:00 | Hour of Christ's death; Good Friday reflection |
| Vespers | ~17:30 | |
| Compline | at nightfall | Prologue opens just after it |

**The game clock uses these hours as temporal (unequal) hours computed from the real sun.** The sun, moon and weather tables for every day of March–April 1300 are in **18 §4–5**:

- the equinox fell on about 12–13 March (Julian)
- the moon was new on Mon 21 Mar
- the astronomical full moon fell on Tue 5 Apr, and the ecclesiastical Paschal full moon on Thu 7 Apr (golden number 9)

The Sienese year still read 1299 until 25 March (*stile dell'Incarnazione*; codex note, 18 §4.5).

Cards show the date in a period style, for example "*Thursday in the third week of Lent, the tenth day of March, in the Year of Our Lord 1295*" (prologue) or "*Friday, the eleventh day of March, 1300*". Italian civil time ("Italian hours" counted from sunset) is **not** used on screen: its spread before the mid-14th century is uncertain.

## Sources
- Meeus, *Astronomical Algorithms*, ch. 8 (Julian Easter algorithm); computation performed for this doc.
- Princeton Dante Project, Toynbee, "Giubileo"; commentary on *Inf.* XVIII 28–33. https://dante.princeton.edu
- Senato della Repubblica, *Antiquorum habet* exhibition, "The Jubilee of 1300". https://antiquorum-habet.senato.it
- G. Villani, *Cronica* VIII.36 (tr. Selfe). https://elfinspell.com/VillaniBk8b.html
- vatican.va, Jubilee 2000 pilgrim history (Veronica shown every Friday and on feasts).
- Medievalists.net, "The First Jubilee"; Stefaneschi, *De centesimo* (SISMEL edition).
- Durandus, *Rationale* VI.27 and I.3, excerpts tr. New Liturgical Movement, "Durandus on Lenten Veils" (2018); *Catholic Encyclopedia*, "Passiontide".
- Domvs Dei, "The 1951 Easter Vigil Reform" (quotes *AAS* 43, 129); Wikipedia, "Liturgical reforms of Pope Pius XII"; Vatican News, "Easter Vigil".
- Via Francigena stage tables: walkviafrancigena.com/guides/siena-to-rome; tucopilotonomada.com; apiediperilmondo.com.
- Monteriggioni walls 1214–19: Wikipedia, "Monteriggioni".
