# 17 — Endings, Permadeath and Branching

This document covers four things:

- the ten endings (9–10: Elias dies; §4a), with epilogue layers
- which side characters can die permanently, and how each death changes the game
- the bounded branch map
- the way back from darkness on every branch

Its data matches `09-karma-and-morality.md` (soul and world model) and `godot/scripts/autoload/story_state.gd` (`flags`, `characters`, `factions`, `karma`, `log`, `endings_seen`, `evaluate_ending()`).

## 1. State used by endings

| Key | Values | Set by |
|---|---|---|
| `soul.grace` | bool at the Vigil | 09 |
| `meter` | 0–100 (Conscience) | 09 |
| `restitution_done` | fraction of open restitutions closed (0–1) | 09 |
| `mira` | `home` / `dead` | Act 12, or Act 10 on the abandonment branch |
| `mira.trust` | 0–10 (her relationship with Elias) | his visible acts in front of her, from Act 9 on |
| `bernardo` | `reconciled` / `dead_by_elias` / `dead_other` / `bound` / `fled` | Act 9, Act 12 |
| `plot` | `foiled` / `partial` / `succeeded` | the letter delivered by Thursday + Act 12 defence |
| `letter` | `delivered` / `lost` / `withheld` | Acts 1–11 |
| `companions` | alive set ⊆ {bartolo, vartan, corrado} | see §2 |
| `door` | 0–20, story track | 09 §12 |
| `pyx` | `held` / `safe` / `retaken` / `given` (fallen road) | Act 11 |
| `fallen_stage` | 0–5 | 09 §13 |
| `path` | `light` / `dark` / `returning` | decides enemy rosters and bosses (06 §4b) |
| `elias_dies` | bool | Act 12 (§4a) |
| `final_contrition` | bool (held pray while dying) | Act 12 (§4a) |
| `temporal_debt` | `none` / `some` | restitution and penances outstanding; only a completed Jubilee in life clears it (13 §5.6) |
| `vendetta.open` | list of heirs, e.g. `nuccio`, `meo` | executions without a pax |
| `spared_redeemed` | count of spared characters whose record ends `redeemed` | 09 world layer |
| `jubilee_begun` | bool | 09 §6 |
| `returned_from_dark` | bool: was in mortal sin at any act end, and is now in grace | 09 |

## 2. Side-character permadeath

Every death below is permanent, authored and caused by something specific. None of them is random.

| Who | Where it can happen | Exact authored causes | How later acts change |
|---|---|---|---|
| **Pietro** (widow's son, 11) | Act 1 cave | Gano spared + cave not warned before dawn (09 §8) | Giacomina leaves the abbey and turns up in Rome begging (Act 11). Pietro is not there to be the Act 10 turning point for Path B, so **Giacomina** confronts Elias instead, in harsher words. |
| **Giacomina** (widow) | Act 2 Siena | Meo's vendetta, opened only if Elias killed Gano and Meo knows it, falls on the people who sheltered Elias | Elias loses the Siena hub's cheapest bread and lodging, and the Scala porter quest is gone. |
| **Corrado** | Act 1 (killed by Elias), Act 7, Act 12 | Act 1 execution; Act 7 dies holding the Somma pass if Elias leaves before the bridge is cut (a timed authored sequence); Act 12 killed by Ugolino as a traitor if he joined and the letter was *not* delivered | **Alive and joined (C1):** a third companion, a soldier who knows Bernardo. Act 9 changes: Corrado can talk Bernardo into yielding. **Dead:** Nuccio becomes an heir, and he is an Act 9 / 12 enemy. |
| **Nuccio** (15) | Act 9, Act 12 | Killed by Elias in a fight he could have avoided (he yields twice) | Corrado, if alive, turns against Elias. Ending "The Heir" becomes impossible, and so does "Haec Nox Est" (a child killed). |
| **Fra Bartolo** | Act 8 Farfa | The Catalan boy was spared and **not** bound, and returns to the walls; he shoots Bartolo while Bartolo shrives the dying. This **only** happens if Elias also ignored Bartolo's request to stay at the infirmary gate. | **No travelling confessor.** Confession is only at churches with a priest (Tivoli, the Lateran), so the dark-path return is harder. Vartan becomes the guide. The Act 10 turning person is Bartolo's stole, which Elias carries (an object, not a ghost). |
| **Vartan** | Act 9 Palestrina | At the Fork Elias chooses vengeance (chases Bernardo). Vartan covers the children's cart alone and dies there | Act 10 is completely alone (if Bartolo is also dead). In the Act 11 Armenian beat, Elias carries Vartan's petition to the Curia himself or lets it go: optional restitution of a debt of friendship. |
| **Monna Tessa** (Siena innkeeper) | Act 2 | Baldo is bound but freed by bribery (authority failed), or spared outright | Siena hub inn closes. Her daughter Lisa becomes a pilgrim NPC in Rome. |
| **Abbot of Isola** (Dom Pagano) | Act 1, offscreen | Elias did not pass on Fulco's warning (demo) | Abbey hub burns in Act 1's last hour. The Act 1 end-of-act shrine moves to Monteriggioni's pieve. |
| **Mira** | Act 10 or Act 12 | **Act 10:** on the vengeance branch, Elias kills Bernardo at Palestrina, then refuses the night turn **and** leaves the cart's trail (an authored three-step chain, with warnings). **Act 12:** the Vigil defence fails (plot `succeeded`) **and** Elias abandons the crowd to pursue Bernardo | Endings 7 (Salt on the Earth) and 10 (The Penitent of Palestrina). Mira's death is never a surprise. Each step is shown plainly, and grace prompts Elias at every one. |

**Cannot die:** Elias in ordinary combat (a checkpoint reload); he dies for good only at the authored death points (§4b). Also Azarias (an angel), the Pope (historical; he lived until 1303).

## 3. Branch map (acts × states): bounded

There are three world axes. Each act loads **modular scene variants** by condition (`StoryState.pick_variant`).

| Axis | States | Changes |
|---|---|---|
| **Companion set** | B+V (default), B only, V only, none, +C | Who speaks, who guides, combat assist kit |
| **Mira's road** | `with_cart` (default) / `with_ugolino` (after Bernardo dies early) / `lost` | Acts 10–12 rescue geometry and the Act 12 boss |
| **Bernardo** | alive / dead at Palestrina | Act 12 boss: **Bernardo** or **Ugolino + Lapo** |

| Act | Shared content | Variant scenes (max) |
|---|---|---|
| P–2 | 100% | Small NPC presence swaps (cave, inn, abbey) |
| 3–7 | ~90% | Corrado return (Act 7), Bartolo's confession scenes |
| 8 | 85% | Bartolo death / survival (2 cinematics) |
| 9 | 80% | Fork: vengeance gate / cart gate (2 level halves) |
| 10 | 60% | 3 turning-person scenes; Mira-lost night (1) |
| 11 | 85% | Letter delivered / not; confession variants |
| 12 | 70% | Bernardo boss **or** Ugolino+Lapo boss; crowd defence shared |

**Production cost:**
- 2 boss variants at the finale
- 1 alternate Act 9 half-level
- about 14 short cinematics
- about 60 dialogue variants
- about 10 ending card sets

This comes to roughly **+15% of a single-path build**. Branching stays contained by funnelling every path through the same places on the same dates.

## 4. The ten endings (evaluation order = priority; first match wins; 10 then 9 are checked first)

**Review (why ten).** The former 9 (*Those Who Were Spared*) was a warmer copy of 1–2, so it is now an **epilogue layer**. The former 10 (*The Penitent of Palestrina*) shared its premise with 7 (Mira dead), so it is now a **variant of 7**. Heaven, purgatory and hell are **destinations inside** the two death endings (§4a), not endings of their own. That leaves eight endings where Elias lives and two where he dies, each with a distinct story.

**Epilogue layers** (stack on any ending where they apply):
- **Those Who Were Spared** (`spared_redeemed >= 5`): the people Elias spared hold the Lateran doors at the Vigil (Gano, Corrado, the Catalan boy, Baldo's scribe, Ciuto); their codex entries close.
- **The pax** (`pax(nuccio)` sworn or refused) card.
- **Restitution** cards, one per closed thread.

`endings.json` uses the expression syntax from `story_state.gd`.

| # | Name | Conditions (data) | What happens | Tone |
|---|---|---|---|---|
| 1 | **Haec Nox Est** | `grace and meter >= 60 and mira == 'home' and plot == 'foiled' and bernardo in ['reconciled','bound'] and restitution_done >= 0.75 and not dead(nuccio)` | Mira forgives Bernardo aloud; he yields at the font during the Litany and is given to the papal marshal; he asks for a priest. Elias kneels for the Gloria as every bell rings. Survivors walk home. Elias rebuilds Santa Maria Assunta's burnt roof, and Bartolo (if alive) relights the lamp before the restored aumbry. Card: Bernardo hanged at Easter, reconciled; or (if Corrado alive) his sentence commuted to exile on Corrado's testimony. | Hope that cost something. **Doesn't need perfection:** companions may be dead and a few sins confessed. |
| 2 | **Lumen Christi** | `grace and mira == 'home' and plot == 'foiled' and bernardo == 'dead_other'` | Bernardo was spared by Elias but killed by Ugolino's men, or by the marshal's crossbows in the crush, and dies without the priest. Mira prays for him at the Vigil. Elias never knows if he repented. | Bittersweet. |
| 3 | **The Long Penance** | `grace and returned_from_dark and mira == 'home' and restitution_done < 0.75` | Elias stays in Rome to finish his Jubilee visits and his restitutions, working on the walls of the Santo Spirito hospital. Mira goes home with the surviving companion or the Monteriggioni survivors. A late card: the pax with Nuccio, sworn (if `meter >= 50`) or refused. | Hard-won hope. |
| 4 | **The Ninth Hour** | `grace and mira == 'home' and plot in ['partial','succeeded']` | The letter never reached the Penitentiary. Fire in the Lateran portico; a crush at the doors; dozens dead. Elias carried Mira out. The Pope lives (as history requires); the cardinals' palace burns. The game shows the dead laid in the nave of St John's. | Tragic. |
| 5 | **Blood for Blood** | `not grace and bernardo == 'dead_by_elias' and mira == 'home'` | Elias brings Mira home. She will not take his hand. On Easter morning he stands at the Lateran door while the Gloria sounds, and does not go in. The door stays open. | Tragic; the door is not shut. |
| 6 | **The Heir** | `mira == 'home' and len(vendetta.open) > 0 and not pax(nuccio)` | Any soul state. Epilogue years later: a young man (Nuccio or Meo) stands at the Porta Romea of Monteriggioni with a list. Elias, now a master mason, puts down his chisel and goes out to meet him. Cut. | Unresolved, grave. |
| 7 | **Salt on the Earth** | `mira == 'dead' and grace` | Elias carries his sister home. At Santa Maria Assunta he forgives the men who killed her (shown in one line at the grave), and the village sees it. He becomes a lay brother at Abbadia a Isola. **Variant, The Penitent of Palestrina** (`bernardo in ['reconciled','bound']`): Mira forgave Bernardo before she died; he surrenders and asks Elias to be the one who brings him to the confessor, and Elias does it. | Tragic; not despair. |
| 8 | **The Door Left Open** | `not grace and meter < 25` | Elias refused every turning point. He sits in the Campagna on Easter morning. The bells of Rome carry across the plain. A figure (Azarias, if met) sits beside him and says nothing. The game ends without telling us more. | Bleak, never damned on screen (no one may presume to judge a soul). |
| 9 | **Greater Love** (Jn 15:13) | `elias_dies and grace` (evaluated before 1–8) | Elias dies in grace at one of the authored death points (§4b), usually shielding someone. The particular judgment (§4a) sends him to **purgatory**, always: he dies before making full satisfaction. The suffrages of the living (Masses, prayers, alms) shorten it; the Jubilee indulgence does not, because he died before completing it and it is not applied to the dead (§4c; 13 §5.6), and the scene ends with his entry into glory. Mira's Easter, if she lives, is lived without him. | Grief and light. |
| 10 | **The Instrument** | `elias_dies and not grace` (evaluated first) | Elias dies on the fallen road (§4b: the demons' betrayal, the marshal's crossbows, St Michael's trial refused, or a redemption fight he would not yield in). If he held pray at the end (`final_contrition`), the judgment is **purgatory**, the longest shown. If not, it is **hell**: the self-chosen loss of God (§4a). | The gravest ending. Never spectacle. |

**When Elias can die:** only at the **authored death points** in §4b. Each one leads to the judgment epilogue (§4a). **Ordinary combat deaths are always retries.**

### 4b. Authored death points (permanent; each goes to the judgment)

Each point is a moment the player **chooses into**: a held input, a refusal or a sacrifice. The game shows a quiet warning beat (a bell, the guardian angel's warmth, the music thinning) and a 5 s window before it becomes final. If Elias is in mortal sin, **the pray input stays live for his last breaths** (09 §13): holding it is perfect contrition and sets `final_contrition`.

| # | Where | Path | What happens | Trigger |
|---|---|---|---|---|
| D1 | Act 4, Isola Maggiore: the burning reed-boats | Light | Elias goes back into the fire for the ferryman's children. If he has already sheltered two and Vartan is dead, the third trip kills him | Choose to go back a third time (prompted, never forced) |
| D2 | Act 6, the Spoleto aqueduct in flood | Light | He holds the sluice chain so the pilgrim column can cross, and lets go only when the last is over | Hold the chain through the final prompt (12 s) |
| D3 | Act 8, Farfa | Dark | He opened the postern (09 §13 Stage III). He can stand in the gate against En Berenguer's men alone to undo it; he dies there. **If he is in grace at that moment (he confessed to Dom Ilario minutes before), this is ending 9** | Choose "Hold the gate" |
| D4 | Any redemption fight (06 §4b) | Dark | The friend stops refusing to kill only at the very end. If Elias reaches the last phase and still won't yield or listen, he forces the friend's hand, or the lawful men behind the friend shoot. He dies in the fight he would not stop | Refuse the yield and listen windows through the last phase |
| D5 | Act 9 or 12, the demons' betrayal | Dark | When he wavers (prays, spares a man, tries to turn back) at a door-stage-4 moment, the demons turn on him (06 §4b): a demonic fight he can win, survive or die in. **Dying here while turning back, holding pray, is the clearest picture of grace at the last moment** | Die in the betrayal fight (an exception to retries: these fights are marked by a red-black frame) |
| D6 | Act 12, the Vigil | Light | He steps into the blow that would kill Mira, a pilgrim or the priest holding the pyx | Hold guard in the blade's path |
| D7 | Act 12, St Michael's trial (06 §5 Act 12-D) | Dark | He refuses to the end and fights until he falls | Refuse every surrender window |


**Fallback:** if nothing matches, ending 2 or 4 is chosen by `plot`. The order is tested so that every combination reaches exactly one ending (a unit test for the godot team: enumerate the axes).

**Not "evil for fun".** No ending rewards cruelty with power. The darkest ending is a person refusing a door that stays open.

## 4a. Eternal destinations: the particular judgment (endings 9–10)

**Frame.** Before the judgment scene a card reads: *"This is the story of one invented soul. The Church judges no real person's eternal state, and neither does this game."* The scene is shown only when Elias himself dies.

**The doctrine in force in 1300** [S]: the Second Council of Lyon (1274), in Michael Palaeologus' profession of faith, teaches the following.
- Souls who die in charity, with satisfaction not yet made, are purified after death by purgatorial pains. They are helped by the suffrages of the living: Masses, prayers, alms and other works of piety.
- Souls with nothing to purify are received at once into heaven.
- Souls who die in mortal sin go down at once to hell.

(The 1336 constitution *Benedictus Deus* defined the immediate vision later. The game shows only what Lyon II teaches.)

| State at death | Destination | How it is shown (no gore, no torture) |
|---|---|---|
| In grace with nothing left to purify (not reachable in this story: Elias always dies before full satisfaction) | **Heaven** | The judgment is a look, not a trial: Elias sees his life as it was, in silence. Then light, the gold of the painted panels opening into depth, and the *Gloria Patri* in polyphony. He turns toward a Face we never see. **The beatific vision is suggested, never pictured.** Tomas and Anselm may be glimpsed in the light, with no dialogue |
| In grace (always the case in ending 9; also ending 10 with `final_contrition`) | **Purgatory** (§4c) | Dante's mountain at dawn, in the sea, with a gentle fire on the high terrace (image from Dante, *Purgatorio*, written after 1300; Real History RH-123). His face is at peace. His unfinished penances and restitutions are **shown being completed and purified** (§4c). The prayers of those he helped rise as light; Mira's (if alive) last and nearest. The scene ends with his entry into glory, the gold opening into the light of the opening (20 shot 12) |
| Mortal sin, no contrition (`not final_contrition`) | **Hell** | **The self-chosen loss of God.** Elias sees the light and turns away from it, as he did at every door. Darkness that isn't a place of hooks and devils but an absence: no music, no colour, no other face, his own voice repeating his last refusal. The one image is a door that he has closed himself. Card: *"He would not."* No demon gloats. No torment is shown |

**Side characters who die** are never judged on screen. Their epilogues may hint at hope (Bernardo asking for a priest; a prayer said for him; Mira's forgiveness). The game never declares anyone damned and never assigns any real-world group to any destination.

### 4c. Purgatory as the Church understood it c.1300

**What Elias's purgatory scene must teach, and nothing more:**
1. **Who goes there.** Souls who die **in charity**, truly penitent, *before they have made satisfaction* for what they did and failed to do. The Second Council of Lyon (1274), in the profession of faith of Michael Palaeologus, says they are **purged after death by purifying punishments** (*poenis purgatoriis seu catharteriis*) [S: Denzinger 856].
2. **What is purged.** The **temporal punishment** still due to sins whose guilt is already forgiven, and the remains of disordered attachment: venial sins and the habit of sin (Aquinas, *ST* Suppl. appendix, q.2 "De purgatorio", compiled from his *In IV Sent.* d.21; Bonaventure, *In IV Sent.* d.20) [S].
3. **The pains.** The **pain of loss**: delay of the vision of God, the greatest pain. The **pain of sense**: the Latin theologians held it was a real **fire**. The Greeks at Lyon and later at Florence questioned a material fire, and the Council's formula avoids the word "fire". **The game shows a gentle, purifying flame without insisting on its nature** and notes the dispute in the codex [S].
4. **Joy with the pain.** The souls are **certain of salvation**, love God's will, and would not leave before they are pure (Bonaventure; Catherine of Genoa says it later, so she is not quoted). Elias is at peace in the fire.
5. **Helped by the living.** Lyon II: the souls are relieved by *the suffrages of the living faithful: Masses, prayers, alms and other works of piety* [S]. **Indulgences are not applied to the dead in this story**: the 1300 bull grants nothing to the dead, and the explicit papal teaching on applying indulgences to them by way of suffrage dates from 1476 (13 §5.6).
6. **Not a second chance**, not a place of conversion, and **never for the damned**. No one in mortal sin at death enters it. The story says this plainly.

**What the scene shows (ending 9; ending 10 with `final_contrition`)**
- **Unfinished penances completed:** each penance Elias left undone (09 §1) appears as a station on the mountain path and is completed in suffering that is also peace: the walk he owed to the abbey, the bread he owed to Monna Lena. Each **open restitution** appears as the thing itself, made whole and given back to its owner by other hands (the living who carried his debt, §4c.5).
- **Suffrages:** Mira has Masses said at Santa Maria Assunta (if she is alive); each spared and redeemed NPC lights a candle; Bartolo (if alive) offers Mass for him at St Peter's. Each one is a light on the path that shortens it.
- **The Jubilee:** if Elias made Jubilee visits before he died, they are mentioned truthfully. The bull's indulgence was for pilgrims who completed fifteen days of visits after confession; one who died before finishing did not gain it by right [S: the bull]. Whether Boniface extended it to pilgrims who died on the way is unverified [U] and is **not** claimed. **The Jubilee indulgence does not shorten his purgation** (he did not complete the conditions, and it is not applied to the dead: 13 §5.6). What shortens it is what Lyon II names: **Masses, prayers, alms and works of piety offered for him** by the living. If he completed the visits while alive (the Eastertide epilogue, 09 §6) and then died in grace, his `temporal` value is already cleared; ending 9 cannot occur after that point, so purgatory remains the outcome.
- **Length:** 60 s at minimum; +10 s for each open restitution and undone penance; −10 s for each suffrage (spared NPCs, Mira, Bartolo), never below 60 s. **It always ends in glory.**

## 4d. Finale boss sequence per route and ending (with 06 §4b–§5)

**Every route ends in a full, hard boss fight with real combat.** No ending is reached by a cutscene alone.

| Route at Act 12 | Fight 1 (human) | Fight 2 (demonic) | Fight 3 |
|---|---|---|---|
| **Light** | **Bernardo, final duel** at the font (if alive and not reconciled); if he is dead or reconciled: **Ugolino and Lapo** (if Ugolino is dead: **Lapo and the Remnant's last men**, 06 §5) | **Abaddon**, with the Church's prayer answered: **St Michael and the host** aid Elias (06 §5, 12-L). Hard: 2–4 phases by Door | — |
| **Returning** | **Ugolino and the Remnant**, who now hunt him as a traitor (Bernardo fights beside them if unreconciled, or beside Elias if reconciled) | **Abaddon**, harder (+1 phase), turned on the man who left; the host fights beside Elias | — |
| **Dark** | **The Marshal's Line** (06 §5, 12-M): the papal marshal's captain with a **Templar** champion and a **Hospitaller** champion, a three-phase boss | **The demons' betrayal** (only if he wavers: prays, spares, turns): **Abaddon turns on him** (D5) | **St Michael's trial** (12-D): fought hands-on, unwinnable by force |

| Ending | Route it is reached from | Final sequence |
|---|---|---|
| 1 Haec Nox Est | Light or returning | Bernardo (yields: a redemption beat inside the duel) → Abaddon with Michael |
| 2 Lumen Christi | Light or returning | Ugolino and Lapo → Abaddon with Michael |
| 3 The Long Penance | Returning (incl. surrender in Michael's trial) | Ugolino and the Remnant → Abaddon (harder) beside the host; or, if he surrendered at the trial: the Marshal's Line → Michael's trial (surrender) |
| 4 The Ninth Hour | Any route where the plot partly succeeds | Same as the route, but Abaddon's fight happens in the burning portico (extra phase) |
| 5 Blood for Blood | Light route in mortal sin, or dark route that surrenders too late | Bernardo duel (killed by Elias) → Abaddon |
| 6 The Heir | Any | The route's sequence; the Heir card follows |
| 7 Salt on the Earth (+ Penitent variant) | Any route where Mira dies | The route's sequence; Mira's death happens in fight 1 (D-variant of the arena) |
| 8 The Door Left Open | Dark route that refuses to the end and survives (Michael's trial ends with Elias thrown out of the portico alive; the crossbows miss) | Marshal's Line → Michael's trial |
| 9 Greater Love | Light or returning, death point D1/D2/D3/D5/D6 | The fight in which he dies |
| 10 The Instrument | Dark, death point D3/D4/D5/D7 | The fight in which he dies |

## 4e. The Count's fate (1295 prologue canon; timeline §4)

New state: `count` ∈ {`repentant`, `refused`, `dead`}. It is evaluated at the baptistery in Act 12 and shown as an **epilogue layer** on top of whichever ending fires. It never changes which ending you get.

| State | Condition | Card |
|---|---|---|
| `repentant` | `mira == 'home'` and Mira reached the font, **and** either Elias is in grace or Guidaccio was not executed in front of Mira | He drops the green cloak and asks for a priest. In the penitents' line at the Lateran he confesses. He then gives himself up to the Nine's podestà for the Casalino fire, and **Siena's justice proceeds** (Guidaccio's testimony, if spared). Last card: he has Masses said for Costanza, Tomas, Anselm and Vieri's two sons, by name |
| `refused` | Mira reached the font, otherwise | He hears her and walks out into the Vigil crowd. Card: "*He was not seen again in Tuscany.*" Mira keeps praying for him. **The game never shows his damnation as certain.** |
| `dead` | `mira == 'dead'`, or the portico burns at high Door (09 §12) | He dies in the crush or the fire, holding the cloak. Mira, if alive, prays for him. If not, Elias does on the light path (ending 7) |

**Orthodoxy:** forgiveness does not cancel justice, and justice does not cancel forgiveness (timeline §6). His repentance is grace he accepts freely; Mira's words are the occasion, not a spell.

## 5. The path back from darkness (every dark branch)

The rule: **repentance restores the soul, not the dead.** Each turning point comes from events Elias has already lived through. Nothing arrives from outside the story.

| Dark branch (how he got there) | Turning points (always reachable) | What Elias must do (actions, not buttons) |
|---|---|---|
| **Wrath:** executions in Acts 1–2 | **Act 3:** Bartolo asks him to help bury a Remnant boy killed by Sienese militia: "He was somebody's Pietro." **Act 7:** Corrado's widow at Narni (if Corrado was executed) | Dig the grave (the mason's hands again). Confess to Bartolo. Penance: provide for the widow (restitution chain). |
| **Avarice:** took the hoard, stole from the poor | **Act 5:** a friar at the Porziuncola refuses his alms because "it isn't yours". **Act 11:** the Lateran almoner | Return the goods (to named owners or the poor). Walk barefoot from Porta Maggiore to the Lateran (penance). |
| **Vengeance:** killed Bernardo at Palestrina | **Act 10:** the refugees under the aqueduct (Pietro or Giacomina); **the Accuser scene** itself, where Elias can answer with the Miserere; Mira's ribbon on the trail | Make the act of perfect contrition **alone** at night (playable: kneel, three attempts of the Miserere verses; not timed). Follow the cart, not the hunt. Confess at St Peter's. Seek a pax with Bernardo's surviving sister at Palestrina (late card, or the NG+ codex). |
| **Despair:** gave in at the Accuser | **Act 11:** the Veronica (*Vultus*) is not shown that day, but a pilgrim woman describes it; Mira's voice in the crowd; Vartan's petition | Enter St Peter's. Ask a confessor. The game shows that hope is a decision, made by walking in. |
| **Sacrilege:** robbed a church or desecrated | Any priest; the penance is heavier | Return the goods; a public penance (stand at the church door with a candle on a feast). The game holds there. |
| **The fallen road** (09 §13): Elias as the Remnant's instrument | Each stage's off-ramp (09 §13); at last, the pray input while dying | Leave the Remnant by action: walk out of their line, return the pyx to a priest, confess. Even at Stage V |
| **Companions dead, alone** | The guardian angel's warmth at every church door; Azarias's road (Act 6, if he was met, Elias remembers him) | The same steps. A church door is never locked to him. |

**Timing:**
- The latest turning point on any branch is **Holy Saturday at the Lateran**, before the Litany. A priest of the Lateran sits at the side door.
- If Elias confesses there, the soul is in grace for the ending checks.
- Restitutions open at that point count against `restitution_done`, which shapes the ending into The Long Penance.

**Character logic held:** a vengeance-path Elias does not suddenly speak like a saint. His confession lines are short and hard: "I killed him. He'd given up. I wanted to." His penance dialogue stays rough. The change shows in what he *does*.

## 6. Saves and NG+

- Every key in §1 is serialised in `SaveSystem.state.story` (see 16).
- Each save slot keeps its own branch state.
- `endings_seen` is **profile-wide**.
- **NG+** resets the story, soul, world and key items (see 16). It carries progression and the codex as *memory* entries marked "From another road". NG+ makes no ending easier or harder to reach.

## Sources
See 09 (moral theology) and 01 (history). The Pope's survival: Boniface VIII died 11 Oct 1303 (Britannica). Santo Spirito in Sassia hospital, founded by Innocent III c.1198–1204 (Wikipedia, "Santo Spirito in Sassia").
