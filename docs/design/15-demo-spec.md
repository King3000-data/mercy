# 15 — Demo Specification: "The Vigil and the Burning Valley" (2–3 hours)

The demo is the proof of concept. It contains the full Prologue and the full Act 1, built around a hub. It must show **every pillar**: flowing combat; gated exploration with secrets; multi-phase bosses; mercy, binding and execution with consequences that pay off *inside the demo*; reputation; confession; orthodox liturgy; and the 1300 calendar.

**Dates:**

- Prologue: Thursday 10 March 1300, night.
- Act 1: Friday 11 March (dawn) to Saturday 12 March (dawn).
- The final card is Sunday 13 March, dawn, on the road to Siena.

**Time, day/night and weather in the demo (full spec in 18 §9):**

- **Clock:** about 2.5 game days on the live clock at 6×, with canonical-hour bells from the abbey. Valcorvo's bell is silent: its frame burned in the raid. The 1299 bell itself survives, as the real one does.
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
- **Time costs:** the burial (2–3 h), sleep, the smith (4 h), and waiting at Monteriggioni's gate until Prime.
- **Pauses:** all three bosses pause the clock and freeze the lighting. There is one travel-map leg (preview only).

## 1. Length budget

| Block | First-time player (Wayfarer) | Completionist |
|---|---|---|
| Prologue (vigil + Legion) | 30–35 min | 40 min |
| Act 1 main path | 75–90 min | — |
| Act 1 side paths, hub quests, secrets | +20–40 min | +60 min |
| Bosses (Legion, Corrado, the Hound) + optional Bear | included above | +10 min |
| **Total** | **~2 h 05 – 2 h 45** | **~3 h 15** |

## 2. Hub: Valcorvo and the Montagnola

- **Model:** Monteriggioni's walled hilltop, re-scaled into the fictional *castello* of Valcorvo (07).
- **Hub map:**
  - Valcorvo village (half burnt)
  - the pieve of Santa Maria Assunta (the real Monteriggioni church; 13 §2.1)
  - the mill on the stream
  - the charcoal woods (metati)
  - the gorge
  - the road to Abbadia a Isola, with the abbey itself as the second hub node
  - the road to Monteriggioni's gate (closed until dawn of the 12th)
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

### PROLOGUE — The Vigil (Thu 10 March, night)

| # | Scene | Mins | Content | Systems shown |
|---|---|---|---|---|
| P1 | **Card** | 0.5 | "*Thursday of the second week of Lent, the tenth day of March, in the Year of Our Lord 1300. The pieve of Santa Maria Assunta, Valcorvo.*" | Calendar |
| P2 | **Compline ends** | 3 | Anselm finishes *Te lucis*. Elias asks to keep vigil before the pilgrimage. Anselm shows the locked aumbry and lamp: "Keep the lamp. It keeps watch with Him." | [L] Layout per 13. Lenten veil before the sanctuary. Cross unveiled |
| P3 | **The vigil** | 8 | Free roam of the nave: trim candles; read the painted dedication board (fictional text: SANCTA MARIA, the year MCCXXXV, and the peace with Florence sworn in this nave [S for the 1235 peace]); the new font (1296); the new bell's date (1299, real); the gold-ground Madonna and Child enthroned (05). Mira sneaks in; a whispered talk about Mother. Tomas sits at the back and won't say why he can't sleep | [E] Tutorial movement, kneel/pray (hold), lore codex |
| P4 | **Tomas and the stones** | 3 | Tomas shows Elias his mason's mark on the aumbry frame. He teaches the **mason's grip** idea (seen, not yet usable) | Character |
| P5 | **The bell** | 1 | One toll; no one is at the rope (bells ring normally in Lent, so the strangeness is the ringer, not the season). Anselm returns | [L] Corrected bell logic |
| P6 | **Bernardo** | 4 | Bernardo enters unarmed and reads Tomas's name from the list. Sanctuary is honoured for one breath. Corrado at the door with men | Antagonist intro. No Count |
| P7 | **Sacrilege** | 2 | Lapo's men in the sacristy. Anselm unlocks the aumbry and **consumes the Hosts**; the empty pyx is torn from him. Ugolino's curse; the windows burst | [L] Priest-only handling (13 §5.3) |
| P8 | **[B] Legion** | 8 | Staff combat tutorial in a real fight: light, heavy, dodge, guard, parry. Three phases (06). Survive the Exsurgat | Combat feel; first boss |
| P9 | **The cost** | 4 | Mira taken. Tomas dying: absolved by Anselm. The **sword**. The chisel. "Don't make them pay for it." Anselm's act of contrition; the *Proficiscere* (Elias). The lamp goes out | [L] Last rites truth. No music |
| P10 | **[M] First record: the looter Cecco** | 2 | A Remnant boy, **Cecco** (14), is trapped under a fallen beam, holding the church's processional cross he tried to steal. Elias can lift the beam (spare) or leave him. *Execute* is possible but the game makes it plain this is a trapped child. **Payoff in Act 1 (A6).** | First moral action, no prompt |
| P11 | **Dawn exit** | 1 | Card: "I. The Burning Valley. Friday, the eleventh day of March, 1300." | — |

### ACT 1 — The Burning Valley (Fri 11 – Sat 12 March)

| # | Scene | Mins | Content | Systems / payoffs |
|---|---|---|---|---|
| A1 | **The burnt village** | 8 | First [C] sword fights vs Remnant foragers in the lanes. Survivors hide. **Giacomina** and **Pietro** by her dead husband. "Help me bury him." Doing it costs about 3 minutes and dawn light | [M] Charity vs time. Burying moves Giacomina to *devout gratitude*. Skipping it does not anger her (temperament: forgiving), but Pietro remembers |
| A2 | **Guardian angel at the smithy shrine** | 3 | Kept from the demo (`story.js`). "Then where were you tonight?" The answer stays restrained: "Where you could not see." **Re-write per 09 §4:** the angel says nothing of power, only presence | [L] Angelology, restrained |
| A3 | **[M] Gano at the mill** | 6 | **Gano di Meo**, charcoal-burner turned forager, is caught stealing the miller's grain; he fights, then yields. Spare / bind (cord from the mill) / execute. He mentions the hiding cave by accident if spared ("the cave by the chestnuts, they'll look there…") | **Key record** (09 §7). A careful listener learns about the cave |
| A4 | **[R] Lupino the charcoal-burner** | 10 (side) | Villagers want him driven off as the *lupo mannaro*. Find the Hound's tracks (non-human stride, demonic wrongness) and his alibi (the metato fire log) | Bestiary §3.1. Defending him makes the fearful villagers resent Elias slightly and the devout trust him. **Lupino reveals the ridge path** (a gate shortcut) |
| A5 | **[M] Fulco's wife** | 4 | **Monna Lena**, widow of the deserter Fulco who warned Anselm, knows the Remnant's camp is at the ruined Rocca Vecchia, but she is afraid. If Elias gives her bread (charity), she tells him **and** asks him to warn the abbey | Sets up A9 (abbey survives or burns) |
| A6 | **Cecco again** | 3 | If spared in P10: Cecco, ashamed, has returned the processional cross to the church door and is hiding with the survivors. The village wants to hang him | **[M] Payoff 1.** Elias can speak for him (reputation cost with Meo) or let the village decide (Cecco is beaten and flees to the Remnant; he reappears in Act 9 as a hardened slinger). If Elias left him in P10, Cecco is dead under the beam (codex), and the church cross is lost |
| A7 | **Charcoal woods** | 15 | Exploration and combat: wolves (animals), Remnant scouts, breakable lanterns. Secrets: 3 paternoster beads; a *Liber* page; the mason's mark stones (each grants a climbing practice) | [E] Gated paths. Movement skills: staff vault, wall-ledge grip |
| A8 | **[B] Corrado at the burnt mill** | 8 | Mid-boss (06 §1a). He yields: spare / bind / execute | **Key record** |
| A9 | **Abbadia a Isola (second hub node)** | 12 | The abbey sheltering refugees. **Dom Pagano** the abbot. **Confession available** with the abbey's priest-monk (09 §5): the first full confession tutorial, examining the real records (Cecco? Gano? Corrado?). The herb garden; Monna Vanna's side quest (bestiary §3.1, *streghe*) | [L] Confession scene. If A5 was done, the abbey bars its gates in time; otherwise **A12 burns it** |
| A10 | **[M] Payoff 2: the cave** | 8 | Night of the 11th. **If Gano was spared and the cave was NOT warned:** Remnant scouts led by Gano raid the cave and Pietro dies unless Elias reaches it before the 2nd bell (a fixed, visible distance). **If warned:** the cave is empty and the scouts find nothing; Gano, seeing Elias, drops his torch and leaves the company (redeemed thread begins). **If bound:** Gano at the abbey has confessed the route, and the monks moved the families. **If killed:** no raid, but **Meo** (his brother) closes the mill-side shop and spits at Elias (vendetta opened; restitution to Gano's widow **Bice**, who never forgives, 09 §10) | Logic from motive, not dice |
| A11 | **[M] Payoff 3: Corrado** | 4 | **Spared:** on the ridge, Corrado and Nuccio slip out of the camp at night. If Elias meets them, Corrado says where Mira is being held, *then leaves* ("I owe you a son"). **Executed:** Nuccio at the camp edge, a boy with a slingshot, screams Elias's name, and the camp is alerted (harder infiltration). **Bound:** the abbey keeps him; he gives the camp's sentry rota (easier infiltration) | Three distinct A12 states |
| A12 | **Rocca Vecchia camp** | 15 | Infiltration-combat. Mira is seen but the cart has gone south. The Remnant rearguard fights; **Ruffo the rider** (optional, the rumour-carrier) can be stopped. If the abbey was not warned, the glow of the abbey burning is visible from the ruin | [C][R] |
| A13 | **[B] The Hound of Valcorvo** | 10 | The gorge (06 §1b) | Act boss |
| A14 | **Burial and the road** | 5 | At the abbey (or the ashes): burial of Tomas and Anselm in the churchyard of Santa Maria Assunta (**Mass for the dead** by Dom Pagano, if the abbey stands); villagers' farewells based on reputation. Pietro gives Mira's ribbon, which he found ("You'll give it back to her"). Codex review: "People" page. Card: "*II. The Broken Table. Sunday, the thirteenth day of March.*" End of demo | [R] Behaviour-based reputation display. Codex consequence page |

**Named records in the demo (7):** Cecco, Gano, Corrado (and Nuccio), Lupino, Monna Lena, Monna Vanna, Ruffo.
**Payoffs inside the demo (5):** Cecco (A6), the cave (A10), Corrado (A11 into A12), the abbey (A9/A12), Lupino's path (A4).
**Bosses:** Legion, Corrado, the Hound (+ the optional Bear).

### Named reputation arcs in Valcorvo (09 §10)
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
6. Liturgy and layout per 13 (veil, aumbry, Compline, no pews, bell logic).
7. Three bosses with distinct music themes.
8. Autosave and manual saves using the 20-slot UI (16), with the date stamp "11 March 1300" and the canonical hour.
9. A live day/night cycle with canonical-hour bells, a rain night and a fog dawn, NPCs changing schedule for rain and Lenten meals, a countdown event that fires on schedule whether or not Elias is there, and boss fights that do not advance the clock (18 §9). This must run at 60 fps on the phone tier.

## Sources
See 01, 06, 09, 12, 13. Abbadia a Isola: Wikipedia "Abbadia a Isola" (11th-c. abbey on the Via Francigena). Monteriggioni: Wikipedia.
