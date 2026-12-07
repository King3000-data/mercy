# 17 — Endings, Permadeath and Branching

This document covers four things:

- the twelve endings (11–12: Elias dies; §4a)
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
| `temporal_debt` | `none` / `some` | restitution, penances, Jubilee visits begun (§4a) |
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

**Cannot die:** Elias (death is a checkpoint reload, not a story event), Azarias (an angel), the Pope (historical; he lived until 1303).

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

## 4. The twelve endings (evaluation order = priority; first match wins; 12 then 11 are checked first)

`endings.json` uses the expression syntax from `story_state.gd`.

| # | Name | Conditions (data) | What happens | Tone |
|---|---|---|---|---|
| 1 | **Haec Nox Est** | `grace and meter >= 60 and mira == 'home' and plot == 'foiled' and bernardo in ['reconciled','bound'] and restitution_done >= 0.75 and not dead(nuccio)` | Mira forgives Bernardo aloud; he yields at the font during the Litany and is given to the papal marshal; he asks for a priest. Elias kneels for the Gloria as every bell rings. Survivors walk home. Elias rebuilds Santa Maria Assunta's burnt roof, and Bartolo (if alive) relights the lamp before the restored aumbry. Card: Bernardo hanged at Easter, reconciled; or (if Corrado alive) his sentence commuted to exile on Corrado's testimony. | Hope that cost something. **Doesn't need perfection:** companions may be dead and a few sins confessed. |
| 2 | **Lumen Christi** | `grace and mira == 'home' and plot == 'foiled' and bernardo == 'dead_other'` | Bernardo was spared by Elias but killed by Ugolino's men, or by the marshal's crossbows in the crush, and dies without the priest. Mira prays for him at the Vigil. Elias never knows if he repented. | Bittersweet. |
| 3 | **The Long Penance** | `grace and returned_from_dark and mira == 'home' and restitution_done < 0.75` | Elias stays in Rome to finish his Jubilee visits and his restitutions, working on the walls of the Santo Spirito hospital. Mira goes home with the surviving companion or the Monteriggioni survivors. A late card: the pax with Nuccio, sworn (if `meter >= 50`) or refused. | Hard-won hope. |
| 4 | **The Ninth Hour** | `grace and mira == 'home' and plot in ['partial','succeeded']` | The letter never reached the Penitentiary. Fire in the Lateran portico; a crush at the doors; dozens dead. Elias carried Mira out. The Pope lives (as history requires); the cardinals' palace burns. The game shows the dead laid in the nave of St John's. | Tragic. |
| 5 | **Blood for Blood** | `not grace and bernardo == 'dead_by_elias' and mira == 'home'` | Elias brings Mira home. She will not take his hand. On Easter morning he stands at the Lateran door while the Gloria sounds, and does not go in. The door stays open. | Tragic; the door is not shut. |
| 6 | **The Heir** | `mira == 'home' and len(vendetta.open) > 0 and not pax(nuccio)` | Any soul state. Epilogue years later: a young man (Nuccio or Meo) stands at the Porta Romea of Monteriggioni with a list. Elias, now a master mason, puts down his chisel and goes out to meet him. Cut. | Unresolved, grave. |
| 7 | **Salt on the Earth** | `mira == 'dead' and grace` | Elias carries his sister home. At Santa Maria Assunta he forgives the men who killed her (shown in one line at the grave), and the village sees it. He becomes a lay brother at Abbadia a Isola. | Tragic; not despair. |
| 8 | **The Door Left Open** | `not grace and meter < 25` | Elias refused every turning point. He sits in the Campagna on Easter morning. The bells of Rome carry across the plain. A figure (Azarias, if met) sits beside him and says nothing. The game ends without telling us more. | Bleak, never damned on screen (no one may presume to judge a soul). |
| 9 | **Those Who Were Spared** | `grace and mira == 'home' and spared_redeemed >= 5 and plot == 'foiled'` | Fires if not already 1–2. The people Elias spared are at the Vigil and hold the doors: Gano, Corrado, the Catalan boy, Baldo's scribe, the possessed man of Cortona. Their codex entries close. | Warm, earned. |
| 10 | **The Penitent of Palestrina** | `mira == 'dead' and bernardo in ['reconciled','bound']` | Mira forgave Bernardo before she died (Act 10/12). Bernardo surrenders and asks Elias to be the one who brings him to the confessor. Elias does it. | Devastating and graceful. |

| 11 | **Greater Love** (Jn 15:13) | `elias_dies and grace` (evaluated before 1–10) | Elias dies at the Vigil shielding Mira, or the pyx, or a stranger, by his own action. Then the particular judgment (§4a): **heaven** if `temporal_debt == 'none'`, otherwise **purgatory**. Mira's Easter is lived without him. | Grief and light. |
| 12 | **The Instrument** | `elias_dies and not grace` (evaluated first) | Elias dies in the Remnant's line (09 §13). If he held pray at the end (`final_contrition`), the judgment is **purgatory**, the longest shown. If not, it is **hell**: the self-chosen loss of God (§4a). | The gravest ending. Never spectacle. |

**When Elias can die.** Only at the Vigil, and only by his own action: he steps into a blow that would kill Mira, a pilgrim or the priest holding the pyx, when no companion is alive to take it with him. On the fallen road he can die in the Remnant line, under the marshal's crossbows. Death elsewhere is a normal retry.

**Fallback:** if nothing matches, ending 2 or 4 is chosen by `plot`. The order is tested so that every combination reaches exactly one ending (a unit test for the godot team: enumerate the axes).

**Not "evil for fun".** No ending rewards cruelty with power. The darkest ending is a person refusing a door that stays open.

## 4a. Eternal destinations: the particular judgment (endings 11–12)

**Frame.** Before the judgment scene a card reads: *"This is the story of one invented soul. The Church judges no real person's eternal state, and neither does this game."* The scene is shown only when Elias himself dies.

**The doctrine in force in 1300** [S]: the Second Council of Lyon (1274), in Michael Palaeologus' profession of faith, teaches the following.
- Souls who die in charity, with satisfaction not yet made, are purified after death by purgatorial pains. They are helped by the suffrages of the living: Masses, prayers, alms and other works of piety.
- Souls with nothing to purify are received at once into heaven.
- Souls who die in mortal sin go down at once to hell.

(The 1336 constitution *Benedictus Deus* defined the immediate vision later. The game shows only what Lyon II teaches.)

| State at death | Destination | How it is shown (no gore, no torture) |
|---|---|---|
| In grace, `temporal_debt == 'none'` (every restitution closed, penances done, vices low) | **Heaven** | The judgment is a look, not a trial: Elias sees his life as it was, in silence. Then light, the gold of the painted panels opening into depth, and the *Gloria Patri* in polyphony. He turns toward a Face we never see. **The beatific vision is suggested, never pictured.** Tomas and Anselm may be glimpsed in the light, with no dialogue |
| In grace, some debt remaining, or `final_contrition` | **Purgatory** | The fire of love that burns away what is not love: Elias in a slow, warm flame on a dawn mountainside (Dante's image is literary and later; the doctrine is Lyon II). His face is at peace. **Suffrages are shown**: Mira has a Mass said for him at Santa Maria Assunta; the people he spared light candles. Each living, spared, redeemed NPC shortens the scene. The Jubilee visits he began are mentioned honestly: the bull required fifteen days of visits. Whether the unfinished visits availed is left to God's mercy [S for the bull's terms] |
| Mortal sin, no contrition (`not final_contrition`) | **Hell** | **The self-chosen loss of God.** Elias sees the light and turns away from it, as he did at every door. Darkness that isn't a place of hooks and devils but an absence: no music, no colour, no other face, his own voice repeating his last refusal. The one image is a door that he has closed himself. Card: *"He would not."* No demon gloats. No torment is shown |

**Side characters who die** are never judged on screen. Their epilogues may hint at hope (Bernardo asking for a priest; a prayer said for him; Mira's forgiveness). The game never declares anyone damned and never assigns any real-world group to any destination.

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
