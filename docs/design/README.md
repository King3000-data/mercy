# MERCY — Game Design Document (index)

## One-page summary

**MERCY** is a 2.5D gothic action game in the spirit of *Castlevania: Belmont's Curse*. It opens with a **prologue on Thursday 10 March 1295**. After a **five-year time skip**, the main game runs from **Thursday 10 March to Easter Sunday 10 April 1300** (Julian calendar), during Lent of Boniface VIII's first Jubilee. The road runs from the Montagnola Senese to Rome. Dates and ages: [timeline.md](timeline.md).

**Story.**
- **The prologue (1295).** A grieving lord, the Count of Castelselva, wants six-year-old **Mira** as the daughter he has just buried. His man sets a fire that kills two shepherd boys and blames it on Monteriggioni. That night the deceived shepherds break into Santa Maria Assunta, inside the walls of **Monteriggioni**, Siena's frontier castle. The mason Tomas is killed by a grieving father who was lied to. The Count's rider takes Mira, and Father Anselm, having consumed the Hosts so that nothing is profaned, dies in the doorway. Elias, 16, let go of her hand to strike.
- **The main game (1300).** Five years later, to the day, Elias is 21, bearded, and still searching. Monteriggioni burns again, this time at the hands of the **Remnant**: Palestrina refugees whose town the Pope razed in 1298–99, with the banned shepherds and hired men. Their leader, **Bernardo "il Salato"**, has come for the mason on his list, and that mason is **Elias**, who worked the demolition. The Count rides with them. The Hosts are stolen. Mira, 11, is being taken to Rome, where the Count means to turn the Jubilee's Easter Vigil at the Lateran into a "feast of despair".
- **The chase.** Elias follows with his father's sword and Don Bindo's letter warning the Cardinal Penitentiary.
- **The demonic.** There is no dark lord. Demons are real but work only through human consent (Legion, the lying spirit, Mammon, Asmodeus, the noonday devil, the Accuser, Abaddon). The bestiary also includes the folk fears of each region, most of them men or animals wrongly feared.

**Play.** Fast melee with weight (staff, sword and buckler from I.33, spear, bow and more), parry, poise, and big multi-phase bosses. The world is hub-based and gated: about 30 h on the main path and about 47 h for 100%.

**Morality.** Humans yield. Elias spares (hold pray), binds (guard + pray) or executes (heavy). Nothing is chosen from a menu. Every named person has an authored future, and nothing is random.
- The **soul** follows real theology: grace and mortal sin; venial sins and vices that dispose toward mortal sin; holy aid that depends on disposition; confession; satisfaction and restitution; the Jubilee indulgence, worded exactly per 13 §5.6 (temporal punishment only, conditions required, never sold, not applied to the dead in 1300).
- **Reputation** is separate: what people saw, heard and feel, spread by rumour along families, guilds, parishes, factions and the pilgrim road.
- Side characters can die for good. There are **ten endings**: eight where Elias lives and two where he dies at an authored moment and is judged (purgatory, as the Church understood it c.1300, or hell, 17 §4a–4c). Every route ends in a full boss fight (17 §4d). A cast matrix (02 §1a) makes every role resolve whoever has died, and a way back from every dark path until death. Repentance restores the soul, not the dead.

**Orthodoxy** (Catholic: fully in line with the Church's teaching, the Magisterium; never Eastern Orthodoxy; authorities in 13). Pre-Tridentine Roman and Tuscan practice c.1300: no pews, a locked aumbry, the short Ave Maria, paternoster beads (no rosary), Lenten veils, bells silent only from Holy Thursday's Gloria, the Mass of the Presanctified on Good Friday, and the Vigil on Holy Saturday morning.

**Demo.** The Prologue and Act 1, 2–3 h, with 3 bosses and 5 in-demo consequence payoffs (15).

**Time.** The world keeps real time (18): real distances on a travel map, day and night on the canonical hours, seasonal weather, scheduled events with a visible countdown, and a fixed Easter deadline with generous, visible slack. Being late changes the story and never ends the game. The clock stops in boss fights, cutscenes, dialogue and menus.

## Files
| File | Contents |
|---|---|
| [00-vision.md](00-vision.md) | Pillars, tone rules, moral premise, comparable games |
| [01-story.md](01-story.md) | Antagonist concepts (A chosen), demonic rules, prologue and 12 acts, Elias's arc |
| [02-characters-npcs.md](02-characters-npcs.md) | Principals, NPCs by act, temperaments, community reputation |
| [03-combat-and-progression.md](03-combat-and-progression.md) | Moves and frame data, stamina, poise, stats, skills, graces, prayers, NG+ carry |
| [04-weapons-armor-items.md](04-weapons-armor-items.md) | Period weapons, armour, consumables, key items |
| [05-sacred-artifacts.md](05-sacred-artifacts.md) | Real icons, crosses and relics along the route, with dates; shrine blessings; collectibles |
| [06-enemies-bosses.md](06-enemies-bosses.md) | Factions, **folklore bestiary by region**, demons, 14 bosses fully specified |
| [07-world-and-levels.md](07-world-and-levels.md) | Hubs, gating, hour budget, 100% list |
| [08-difficulty-and-accessibility.md](08-difficulty-and-accessibility.md) | 4 difficulties, assists, accessibility, NG+ tiers |
| [09-karma-and-morality.md](09-karma-and-morality.md) | The soul (grace, venial/vice, holy aid, confession, amends, Jubilee), the world layer, **reputation and rumour** |
| [10-audio-art-direction.md](10-audio-art-direction.md) | Music per act and boss, chant cues, palettes |
| [11-production-roadmap.md](11-production-roadmap.md) | Milestones, demo proofs, cuts, solo + AI realism |
| [12-liturgical-calendar.md](12-liturgical-calendar.md) | Easter 1300 computed; Jubilee; acts dated with km |
| [13-liturgy-and-orthodoxy.md](13-liturgy-and-orthodoxy.md) | The authority on layout, prayers, sacraments, the "never" list |
| [14-demo-compliance.md](14-demo-compliance.md) | Demo lines and assets to change (Count, rosary, bells, toasts) |
| [15-demo-spec.md](15-demo-spec.md) | The 2–3 h demo, scene by scene |
| [16-menus-and-saves.md](16-menus-and-saves.md) | Live 3D menu, 20 slots, options, NG+ |
| [17-endings-and-branching.md](17-endings-and-branching.md) | Permadeath table, branch map, 10 endings as data, finale per route, eternal destinations, paths back |
| [19-history-codex-and-collectibles.md](19-history-codex-and-collectibles.md) | Real History collectibles (125 cited entries, 20 in the demo), kept separate from Lore |
| [20-opening-creation-and-trinity.md](20-opening-creation-and-trinity.md) | The opening sequence: the Trinity, creation, the fall, the Eucharist, our end |
| [18-time-travel-weather.md](18-time-travel-weather.md) | Real travel times (~440 km, 17 walking days), action durations, deadline and slack, canonical-hour clock with computed sun and moon for 1300, seasonal weather, NPC behaviour by season/weather/hour, the countdown tracker, time pauses in boss fights, demo scope, Godot handoff |

## Defaults in force (confirmed by user 2026-12-06)
The user has not yet answered these. Every affected file marks them "*confirmed by user 2026-12-06*".

| # | Default | Where |
|---|---|---|
| 1 | Antagonist **Concept A**: Bernardo "il Salato" and the Palestrina Remnant | 01, 02, 06, 17 |
| 2 | **Easter Vigil on Holy Saturday morning** (begins at about Terce, ~08:40–09:00, Sat 9 Apr) | 12 §6–7, 13, 18 §3–4 |
| 3 | **Light stamina:** only roll, backdash, guard (blocked hits) and heavy/thrust cost stamina; light attacks are free | 03 §0.2 |
| 4 | **Fra Ugolino's trial is shown on screen**, with a cut-away before any sentence is carried out | 02, 18 §7.2 |
| 5 | **Norcia region is kept, optional,** framed as a rumour just beginning (the legend is 15th-century; the lake is snowbound in March–April) | 06 §3.6, 18 §5.2 |
| 6 | **Church and village are real:** the pieve of Santa Maria Assunta in **Monteriggioni** itself (user decisions, confirmed). Fiction (raid, villagers, castellan Ranieri, watchman Gualtieri) is layered on the real place; "Valcorvo" is retired | 01 §6a, 07, 12, 15, 19 |
| 7 | **Supernatural:** demons manifest and are fought at Castlevania scale (06 §4a); they do not feed but are let in by consent (the Door, 09 §12); no dark lord. The pyx with the Blessed Sacrament is **saved in the 1295 prologue** (Anselm consumes the Hosts) and **stolen in the 1300 raid** for the pact's sacrilege (01 §2a). Enemy rosters depend on path (06 §4b). The Church's prayer brings St Michael and the host: aid on the light path; an unwinnable trial on the dark path (06 §5, 12-L, 12-D). The opening (20) can be skipped on first play | 01, 06, 09, 13 |
| 8 | **Prologue years earlier** (approved by Jared, Dec 2026). The prologue is **Thu 10 Mar 1295**: Elias is 16 and Mira about 6. A five-year time skip follows, to Lent 1300: Elias about 21 and bearded, Mira about 11. In the prologue, deceived shepherds kill Tomas; the Count's rider takes Mira and kills Anselm; no demon kills anyone. The Remnant's Palestrina grievance (1298–99) brings them in later | [timeline.md](timeline.md), 01, 02 |

**Supersedes** the Count Ruggero plot in `docs/full-game-plan.md`. That file keeps the route and the Vigil ending, which this GDD builds on. The Count comes back in a revised, human form: Ruggero **of Castelselva**, with no crag castle and no sorcery.
