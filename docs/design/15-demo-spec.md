# 15 — Demo Specification: "The Vigil and the Burning Valley" (2–3 hours)

The demo is the proof of concept. It contains the full Prologue and the full Act 1, built around a hub. It must show **every pillar**: flowing combat; gated exploration with secrets; multi-phase bosses; mercy, binding and execution with consequences that pay off *inside the demo*; reputation; confession; liturgy fully in line with Catholic teaching (13); and the 1295 and 1300 calendars.

**Dates:**

- Prologue: Thursday 10 March **1295**, night (Elias 16, Mira 6). Then a **five-year time skip** (P14) to Thursday 10 March 1300, offscreen raid, the fifth anniversary.
- Act 1: Friday 11 March (dawn) to Saturday 12 March (dawn).
- The final card is Sunday 13 March, dawn, on the road to Siena.

**Time, day/night and weather in the demo (full spec in 18 §9):**

- **Clock:** about 2.5 game days on the live clock at 6×, with canonical-hour bells from the abbey. Santa Maria Assunta's bell is silent: its frame burned in the raid. The 1299 bell itself survives, as the real one does.
- **Sun and moon:** computed for 43.4° N. Sunrise is 06:05 and sunset 18:11 on 11 March. The moon is waning gibbous and rises late.
- **Weather:**
  - prologue: a clear, cold tramontana night
  - Friday: grey, with the scirocco rising
  - Friday night: rain all night (A10), which puts out the farm fires and floods the ford until Sext on Saturday
  - Saturday dawn: fog in the gorge (A12–A13)
- **Countdown page:** three events:
  - "The Remnant leaves the Rocca Vecchia" (1–3 days, narrowing)
  - "Tonight: the cave" (if learned)
  - "The Vigil at the Lateran: in 29 days"
- **Time costs:** the burial (2–3 h), sleep, the smith (4 h), and waiting outside the shut Porta Romea until Prime.
- **Pauses:** all three bosses pause the clock and freeze the lighting. There is one travel-map leg (preview only).

## 1. Length budget

| Block | First-time player (Wayfarer) | Completionist |
|---|---|---|
| Prologue (vigil + Legion) | 30–35 min | 40 min |
| Act 1 main path | 75–90 min | — |
| Act 1 side paths, hub quests, secrets | +20–40 min | +60 min |
| Bosses (Legion, Corrado, the Hound) + optional Bear | included above | +10 min |
| **Total** | **~2 h 05 – 2 h 45** | **~3 h 15** |

## 2. Hub: Monteriggioni and the Montagnola

- **Place:** the real **Monteriggioni**, Siena's walled castle on Monte Ala (01 §6a; 19 RH-001 to RH-012). The real plan is kept at true scale: a ring of walls about 570 m, 14 towers, one street from the **Porta Romea** (south, towards Siena and Rome) to the **Porta Fiorentina** (north, towards Florence), and the piazza with Santa Maria Assunta. The fiction is layered on it: the raid, the people, the burnt houses by the church.
- **Hub map:**
  - inside the walls: the piazza and the burnt houses by the church; the castellan's quarters; the wall-walk (closed by the garrison until the castellan trusts Elias)
  - the pieve of Santa Maria Assunta (13 §2.1), now an infested place (06 §4a tier III) until a priest blesses it
  - the terraces and farms below the walls (vines, olives), burnt in patches
  - the mill on the Staggia side (fictional)
  - the charcoal woods (metati) on the Montagnola
  - the gorge (fictional)
  - the road to Abbadia a Isola (about 3 km west, real), with the abbey as the second hub node
  - both gates: **shut from Compline to Prime** by the castellan's order after the raid (18 §6)
- **Gates (Castlevania-style, grounded):**

| Gate | Opened by | Unlocks |
|---|---|---|
| Collapsed lane | The **chisel** (prologue), to break the mortar and lever the stones | The church crypt passage |
| Stream ford | The **staff** pole-vault | The mill side |
| Ridge wall | The **sword** plus the climb skill ("mason's grip", from Tomas's mark stones) | The charcoal ridge |
| Abbey postern | The monk's trust (reputation) | The abbey herb garden secret |
| Gorge | Story (after Corrado) | The Hound's arena |

## 3. Scene by scene

Codes: **[C]** combat, **[E]** exploration, **[M]** moral beat (named record), **[L]** liturgy/sacred, **[B]** boss, **[R]** reputation.

### PROLOGUE — The Vigil (Thu 10 March **1295**, night)

> **Revised (Dec 2026):** the prologue is now set five years before the main game. Canon is in 01 §6 and [timeline.md](timeline.md). **Ages in 1295:** Elias 16 and beardless, Mira 6, Tomas ~40, Anselm ~55, Cecco 12. **The church in 1295:** a parish church, not yet a pieve. It has **no font** and **no 1299 bell**.

| # | Scene | Mins | Content | Systems shown |
|---|---|---|---|---|
| O | **Opening: "In the Beginning Was Love"** | 4 | The Trinity and creation sequence (20). Anselm teaches Mira after Vespers on the night of the attack, then reads her the day's Introit, *Salus populi*. Skippable at any time, first play included | Tone; theology; the stakes |
| P1 | **Card** | 0.5 | "*Thursday in the third week of Lent, the tenth day of March, in the Year of Our Lord 1295. Monteriggioni, a castle of the Commune of Siena.*" | Calendar |
| P2 | **Vespers ends** | 2 | The family stays for the anniversary vigil for their mother, Cecilia (d. 10 Mar 1289). Anselm will say Mass for her at dawn. He mentions the new Holy Father and asks them to pray for him. He shows the locked aumbry and lamp: "Keep the lamp. It keeps watch with Him." | [L] Layout per 13. Lenten veil before the sanctuary. Cross unveiled |
| P3 | **The vigil (the tender part)** | 8 | Free roam of the nave: trim candles; read the dedication board (SANCTA MARIA, MCCXXXV); see the gold-ground Madonna. **Four quiet interactions, each optional, each paid off later:** (1) **the sparrow**: Elias carves Mira an alabaster sparrow. One wing is still rough. "It can't fly with one wing." "Tomorrow." (2) **The song**: Mira asks for Mamma's song; Elias hums it (the leitmotif) and she falls half asleep against him. (3) **The prayer**: the Angelic Salutation together. Mira adds "and the sad lord at the ashes". (4) **The knock**: Mira and Elias's three-tap signal through the wall. Tomas sits at the back and won't say why he can't sleep | [E] Tutorial movement, kneel/pray (hold), lore codex. Flags: `sparrow_shown`, `song_hummed`, `prayed_with_mira`, `knock_taught` |
| P4 | **Tomas and the stones** | 3 | Tomas shows Elias his mason's mark (square and hook) on the aumbry frame. He teaches the **mason's knock** (three taps: "it's sound; I'm here") and the **mason's grip** idea (seen, not yet usable) | Character |
| P5 | **The bell** | 1 | One toll, with no one at the rope. Bells ring normally in Lent; the wrongness is the missing ringer. Anselm returns | [L] Corrected bell logic |
| P6 | **The doors** | 3 | Shouting outside: men calling for "the mason" and calling **children's names**. Tomas puts Mira's hand in Elias's: "**Hold her. Whatever happens.**" Anselm does not argue with the doors. He goes straight to the aumbry, unlocks it and **reverently consumes the Hosts** (the player sees him kneel, then stand; no close-up of the Host). He purifies and closes the pyx. The doors break. Fifteen shepherds come in with torches and mattocks, grief on every face, and behind them a few riders who don't shout | [L] 13 §5.3: nothing is profaned |
| P7 | **Tomas** | 2 | Tomas stands, hammer in hand, between the shepherds and his children. He is exactly the "big mason with a hammer" they were told to find. **Vieri** strikes him down (off-frame; he falls into frame; no blood spray). **Player choice, no prompt:** Elias is holding Mira's hand. Pressing attack **makes him let go** and go at Vieri with the staff. Holding guard keeps her hand for 3 more seconds, and then a rider pulls her free anyway. **Either way she is taken.** Only the memory differs: `let_go` true or false, so Elias's regret is either "I let go" or "I couldn't hold on" | [M] The first choice; regret either way |
| P8 | **Mira's last look** | 1 | Over the rider's shoulder in the doorway, she stops screaming, looks straight at Elias, and **knocks three times** on the rider's mail: "**Knock, Elias. I'll hear you.**" Anselm, with the empty pyx in his hands, steps into the doorway before the horse and is cut down (one swing, side-on, no gore). Outside the gate, a silhouette on a grey horse wraps her in a small green cloak | The image the whole game answers |
| P9 | **Ugolino's curse** | 1 | At the door a friar in a grey habit waits for a pyx that never comes, then curses the house: "Let this house be desolate." Every candle dies except the sanctuary lamp, and the windows burst inward. **The shepherds see what they have let into a church, and most of them flee** | The lie's first crack |
| P10 | **[B] Legion** | 8 | Staff combat tutorial in a real fight: light, heavy, dodge, guard, parry. Three phases (06). Elias fights over his father's body. Survive the Exsurgat (Anselm, dying in the doorway, prays Ps 67) | Combat feel; first boss. **Legion kills no one** |
| P11 | **The cost** | 4 | Tomas is dying. Vieri, kneeling, stares at a face that isn't the one he was promised. Tomas: "You've lost children. Look at you." Anselm crawls to him and **absolves** him. The **sword**. The chisel. "**Don't make them pay for it. Bring her home.**" Vieri runs. Anselm's act of contrition; Elias prays the *Proficiscere*. Anselm: "Put it out. He is not here: I have received Him." **Elias puts out the lamp** | [L] Last rites truth. No music, only wind, then one viola |
| P12 | **[M] First record: the looter Cecco** | 2 | **Cecco** (12), Vieri's nephew, is trapped under a fallen beam, clutching the processional cross he grabbed to steal. Elias can lift the beam (spare) or leave him. *Execute* is possible, but the game makes it plain this is a trapped child. **Payoff five years later (A6)** | First moral action, no prompt |
| P13 | **Dawn: the oath** | 1 | Tomas and Anselm are buried side by side by a canon from Marmoraia. Elias, alone before the painted cross: "Help me find her." The sparrow is in his scrip | — |
| P14 | **Time skip** | 1.5 | Card: "***Five years later.***" A wordless montage in five held paintings, Cimabue-style, still images. **(1)** A stone yard at Orvieto, a pilgrim shaking his head. **(2)** A charcoal stack in the Maremma, a sword lowered. **(3)** A roof being stripped, salt-white dust. **(4)** A chapel bench, "MIRA" scratched beneath. **(5)** A bearded young man in a confession line in Siena cathedral. Over them, Elias's voice speaks one line per year (handoff §B) | The gap, felt not explained |
| P15 | **Card** | 0.5 | "*Thursday, the tenth day of March, in the Year of Our Lord 1300. The road from Siena.*" Elias, 21, walks north through the night for the anniversary Mass. At first light the smoke rises over Monteriggioni | Into Act 1 |
| P16 | **Dawn exit** | 1 | Card: "I. The Burning Valley. Friday, the eleventh day of March, 1300." | — |

### ACT 1 — The Burning Valley (Fri 11 – Sat 12 March 1300)

> **1300 cast ages:** Elias 21 (bearded, journeyman), Mira 11 (seen only at A12), Cecco 17, Pietro 11. On the night of 10 March 1300 the Remnant raided: the gate was opened by Gualtieri, the farms below the walls were burned, **the Hosts were taken from the aumbry**, and Don Bindo was wounded. Bindo gives Elias the letter and Anselm's crucifix at A1.

| # | Scene | Mins | Content | Systems / payoffs |
|---|---|---|---|---|
| A1 | **The burnt village** | 8 | Elias arrives at dawn. **Don Bindo**, wounded in the church, gives him the letter and Anselm's bronze crucifix (01 §5). The aumbry Tomas carved is broken open. First [C] sword fights vs Remnant foragers in the lanes. Survivors hide. **Giacomina** and **Pietro** by her dead husband. "Help me bury him." Doing it costs about 3 minutes and dawn light | [M] Charity vs time. Burying moves Giacomina to *devout gratitude*. Skipping it does not anger her (temperament: forgiving), but Pietro remembers |
| A2 | **Guardian angel at the smithy shrine** | 3 | Kept from the demo (`story.js`). "Then where were you tonight?" The answer stays restrained: "Where you could not see." **Re-write per 09 §4:** the angel says nothing of power, only presence | [L] Angelology, restrained |
| A3 | **[M] Gano at the mill** | 6 | **Gano di Meo**, charcoal-burner turned forager, is caught stealing the miller's grain; he fights, then yields. Spare / bind (cord from the mill) / execute. He mentions the hiding cave by accident if spared ("the cave by the chestnuts, they'll look there…") | **Key record** (09 §7). A careful listener learns about the cave |
| A4 | **[R] Lupino the charcoal-burner** | 10 (side) | Villagers want him driven off as the *lupo mannaro*. Find the Hound's tracks (non-human stride, demonic wrongness) and his alibi (the metato fire log) | Bestiary §3.1. Defending him makes the fearful villagers resent Elias slightly and the devout trust him. **Lupino reveals the ridge path** (a gate shortcut) |
| A5 | **[M] Fulco's wife** | 4 | **Monna Lena**, widow of the deserter Fulco who warned Anselm, knows the Remnant's camp is at the ruined Rocca Vecchia, but she is afraid. If Elias gives her bread (charity), she tells him **and** asks him to warn the abbey | Sets up A9 (abbey survives or burns) |
| A6 | **Cecco again** | 3 | **Mercy that waited five years.** If spared in P12 (1295): Cecco, now 17 and in the Remnant with his uncle Vieri, slipped away before the raid and **knocked on doors in the borgo to wake families** (several survivors are alive because of him). Caught by villagers, he says only, "You lifted the beam." The village wants to hang him | **[M] Payoff 1.** Elias can speak for him (reputation cost with Meo) or let the village decide (Cecco is beaten and flees back to the Remnant; he reappears in Act 9 as a hardened slinger). If Elias left him in P12, Cecco died under the beam in 1295 (codex; the cross was lost), the warned families are dead in the borgo, and Vieri in Act 9 knows it |
| A7 | **Charcoal woods** | 15 | Exploration and combat: wolves (animals), Remnant scouts, breakable lanterns. Secrets: 3 paternoster beads; a *Liber* page; the mason's mark stones (each grants a climbing practice) | [E] Gated paths. Movement skills: staff vault, wall-ledge grip |
| A8 | **[B] Corrado at the burnt mill** | 8 | Mid-boss (06 §1a). He yields: spare / bind / execute | **Key record** |
| A9 | **Abbadia a Isola (second hub node)** | 12 | The abbey sheltering refugees. **Dom Pagano** the abbot. **Confession available** with the abbey's priest-monk (09 §5): the first full confession tutorial, examining the real records (Cecco? Gano? Corrado?). The herb garden; Monna Vanna's side quest (bestiary §3.1, *streghe*) | [L] Confession scene. If A5 was done, the abbey bars its gates in time; otherwise **A12 burns it** |
| A10 | **[M] Payoff 2: the cave** | 8 | Night of the 11th. **If Gano was spared and the cave was NOT warned:** Remnant scouts led by Gano raid the cave and Pietro dies unless Elias reaches it before the 2nd bell (a fixed, visible distance). **If warned:** the cave is empty and the scouts find nothing; Gano, seeing Elias, drops his torch and leaves the company (redeemed thread begins). **If bound:** Gano at the abbey has confessed the route, and the monks moved the families. **If killed:** no raid, but **Meo** (his brother) closes the mill-side shop and spits at Elias (vendetta opened; restitution to Gano's widow **Bice**, who never forgives, 09 §10) | Logic from motive, not dice |
| A11 | **[M] Payoff 3: Corrado** | 4 | **Spared:** on the ridge, Corrado and Nuccio slip out of the camp at night. If Elias meets them, Corrado says where Mira is being held, *then leaves* ("I owe you a son"). **Executed:** Nuccio at the camp edge, a boy with a slingshot, screams Elias's name, and the camp is alerted (harder infiltration). **Bound:** the abbey keeps him; he gives the camp's sentry rota (easier infiltration) | Three distinct A12 states |
| A12 | **Rocca Vecchia camp** | 15 | Infiltration-combat. Mira, **11, in a green cloak**, is seen on a cart. **Elias does not recognise her**; she sees him and knocks three times on the cart-board, and the cart goes south. Ugolino is seen with the pyx, out of reach (it will not be recovered until Act 11). The Remnant rearguard fights; **Ruffo the rider** (optional, the rumour-carrier) can be stopped. If the abbey was not warned, the glow of the abbey burning is visible from the ruin | [C][R] |
| A13 | **[B] The Hound of the Montagnola** | 10 | The gorge (06 §1b) | Act boss |
| A14 | **Burial and the road** | 5 | At the abbey (or the ashes): burial of the raid's dead beside Tomas's and Anselm's five-year-old graves in the churchyard of Santa Maria Assunta (**Mass for the dead** by Dom Pagano, if the abbey stands; this is also the anniversary Mass Elias came for); villagers' farewells based on reputation. Pietro (11) gives Mira's ribbon, which he found in the piazza mud in 1295 and kept ("You'll give it back to her"). Codex review: "People" page. Card: "*II. The Broken Table. Sunday, the thirteenth day of March.*" End of demo | [R] Behaviour-based reputation display. Codex consequence page |

**Named records in the demo (8):** Cecco, Gano, Corrado (and Nuccio), Lupino, Monna Lena, Monna Vanna, Ruffo, and **Gualtieri** the watchman (A1: the castellan wants him hanged for the gate; Elias's testimony, true or false, decides his record).

### The supernatural, beat by beat (Door stage 1; 06 §4a)

| Beat | What manifests | Fought? |
|---|---|---|
| O | The opening sequence (20): the fall of the angels, shown in gold and shadow | — |
| P0 | Outside, unseen by Elias (1295): the Porta Fiorentina opened to "the Count's officer"; every dog in the castello falls silent at once | — |
| P5 | The bell rings once with no one at the rope | — |
| P9 | Ugolino's curse (the sacrilege he came for has failed: the Hosts are consumed): every candle dies except the sanctuary lamp; the windows burst inward | — |
| P10 | **Legion manifests**: eyes along the beams, falling limbs, a crowd breathing. Roof truss falls, the holy-water stoup cracks (no font in 1295). Legion kills no one | **Yes**, boss |
| P11 | Elias puts out the sanctuary lamp at Anselm's word: the Lord was consumed, not stolen | — |
| A1 | Smoke in the burnt houses gathers into **larvae** (tier I) around the church door: the first banish tutorial (the Name of Jesus) | Yes |
| A2 | The guardian angel at the smithy shrine: presence, warmth, one line | — |
| A4 | The Hound's tracks: a wolf's stride that becomes, for three steps, a man's | — |
| A7 | In the charcoal woods: a metato whose smoke moves against the wind; larvae, **The Gaoler** (tier IV, optional) in the Bear's den path | Yes |
| A10 | The rain night: lights over the drowned fields (06 §3.1, *fuochi fatui*: mostly marsh gas; one of them is not) | Yes (one) |
| A12 | The Rocca Vecchia undercroft, an infested place: Elias sees **Ugolino holding the pyx** in a cloth, out of reach, and larvae rising from the cellar | Yes |
| A13 | **The Hound** (a possessed beast, tier II) in the fog; at the end the abbey's monk exorcises the place: EXPULSUS | Yes, boss |
| A14 | Dom Pagano blesses Santa Maria Assunta again with holy water and the psalms (tier III cleansed) before the burial | — |


**Payoffs inside the demo (5):** Cecco (A6, five years on), the cave (A10), Corrado (A11 into A12), the abbey (A9/A12), Lupino's path (A4).
**Bosses:** Legion, Corrado, the Hound (+ the optional Bear).

### Named reputation arcs in Monteriggioni (09 §10)
| NPC | Temperament | Arcs |
|---|---|---|
| **Giacomina** | Forgiving, devout | Gratitude if Elias buried her husband; grows if he defends Cecco (she says "he is someone's son too") |
| **Meo the miller** | Proud, grudge-holding | Resents Elias's mercy if Gano's scouts took his grain. Never forgives if Elias killed his brother Gano. Grudging respect if Elias bound Gano lawfully |
| **Bice** (Gano's wife) | Grudge (locked) | If Gano was killed: never forgives; accepts the grain left at the door |
| **Old Nanni** | Fearful | Fears Elias after any execution he hears of; refuses to sell the cord. Fear softens only if Elias was gentle with Lupino |
| **Pietro** | Gratitude (locked if saved) | — |
| **Dom Pagano** | Devout, pragmatic | Trusts Elias after confession and the warning; withholds the abbey key otherwise |

## 4. Demo checklist (what must be provable)

1. Combat that "flows": a 50–80 ms hit-stop, a working parry, an i-frame roll, a backdash (round 4 feedback: *"Some don't even work! Like Q."*). Every listed input must work.
2. Spare / bind / execute by action only, with the record and codex written.
3. Three authored consequence payoffs, observed in under an hour of play.
4. A confession scene that lists the real recorded sins.
5. Reputation shown by behaviour only.
6. Liturgy and layout per 13 (veil, aumbry, Vespers, no pews, bell logic; **no font and no 1299 bell in the 1295 church**).
7. Three bosses with distinct music themes.
8. Autosave and manual saves using the 20-slot UI (16), with the date stamp ("10 March 1295" in the prologue, "11 March 1300" after) and the canonical hour.
10. The opening sequence (20) at 60 fps, skippable on replay; at least 15 Real History collectibles (19 §4) and their codex pages, kept separate from Lore.
13. Permadeath changes the demo cast: if Corrado is killed at A6, the A13 Hound fight has no Corrado assist and Nuccio's watching beat appears; if Pietro dies, Giacomina leaves the abbey; if Dom Pagano dies (the warning ignored), the prior Dom Feo performs the A13 exorcism and the abbey hub is ash; if Gualtieri is hanged, his widow appears at the A14 burial. Every demo boss fight (Legion, Corrado, the Hound) is a full fight on every path.
12. Path-dependent demons: in mortal sin at A12 the larvae follow and whisper instead of attacking, and attack harder once he confesses or banishes them (06 §4b).
11. Demons manifest and are fought (Legion, larvae, the Hound) with EXPULSUS finishes and the banish input (06 §4a).
9. A live day/night cycle with canonical-hour bells, a rain night and a fog dawn, NPCs changing schedule for rain and Lenten meals, a countdown event that fires on schedule whether or not Elias is there, and boss fights that do not advance the clock (18 §9). This must run at 60 fps on the phone tier.

## Sources
See 01, 06, 09, 12, 13. Abbadia a Isola: Wikipedia "Abbadia a Isola" (11th-c. abbey on the Via Francigena). Monteriggioni: it.wikipedia "Monteriggioni"; comune.monteriggioni.si.it (history: 1214–19, Guelfo da Porcari, carbonaie, portcullises); museisenesi.org; sienatoscana.it (gates: Porta Franca/Romea, Porta Fiorentina/San Giovanni).


## Addendum (v0.5 build, 2026-12-08): what the Windows demo actually contains
- The demo is the **1295 prologue only**: the church vigil, then the chase through the town to the gate (Option A). It is not the prologue plus Act 1.
- The gate boss is Corrado in the redesigned two-phase form with THE TURN, Nuccio and the mercy beat (see 06 §1a-bis).
- The end card is "Five years later." (`story_dates.json` → `time_skip.card`).
