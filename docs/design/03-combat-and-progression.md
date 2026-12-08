# 03 — Combat and Progression: Moves, Stats, Skills, Prayers, NG+

Related docs: equipment in 04, sacred objects in 05, the soul and virtues in 09, difficulty in 08, and saves and NG+ in 16.

## 0. Combat system

### 0.1 Moves and frame data (60 fps)
| Move | Input (pad / KB) | Startup | Active | Recovery | Notes |
|---|---|---|---|---|---|
| Light chain ×3 | X / J | 7 / 8 / 10 | 3 | 12 / 12 / 18 | 3rd hit can cancel into dodge or heavy with "Flowing chain" |
| Heavy | Y / K | 18 (charge to 36: +60%) | 4 | 22 | Breaks guard; **executes a yielded foe** |
| Thrust | Fwd + Y / Fwd + K | 12 | 3 | 20 | Ignores 50% of mail; **executes a yielded foe** |
| Aerial | X in air | 6 | 3 | 10 (landing 6) | 2-hit air string; no infinite juggles |
| Plunge | Down + X in air | 8 | until landing | 18 | Bounces off shields; stuns beasts |
| Dodge roll | B / Space | — | i-frames f3–f13 | total 20 | Stamina 18 |
| Backdash | Back + B | — | i-frames f1–f6 | total 12 | Stamina 10 |
| Guard | LB / L | instant | hold | — | Chip 20% (sword), 5% (buckler bind) |
| Parry | Tap LB within 8 f of a hit | — | 8 f window | — | Enemy staggers 40 f; **riposte** = light within the stagger (+40%) |
| Pray (hold) | RB / F | — | — | — | Near a yielded foe: **spare** (1.2 s ring). Elsewhere: the selected prayer |
| Bind | Guard + Pray | — | 2.0 s | — | Consumes a cord |
| Sacramental | D-pad up / Q | 10 | — | 20 | Holy water vs demons (09 §4) |

**Feel:** input buffer 8 f; hit-stop light 3 f, heavy 5 f, parry 8 f, boss stagger 10 f; camera shake on heavy and parry only (2–4 px, 6 f).

**Round-4 feedback requirement:** every input shown in the controls screen must have a working action. Ticket for godot: an input-map test that fails when a listed action has no handler (this doc does not run it).

### 0.2 Why stamina
Stamina is kept but generous (base 80, regen 30/s after 0.6 s). It makes a young man in wool feel mortal and makes armour weight matter (04 §3). It also gives the parry–riposte loop a rhythm. **Stamina is light and spent only on roll, backdash, guard and heavy** (*confirmed by user 2026-12-06*):

- **Light attacks, aerials and plunges are free.**
- Heavy attacks and thrusts cost 18.
- The roll costs 18 and the backdash 10.
- Holding guard is free; each blocked hit costs stamina by its weight (light 6, heavy 14, boss 20).
- An empty bar only stops rolls, heavies and guard until it refills. Elias is never stunned or left defenceless by running out.

This keeps the flow fast and Castlevania-like, and less punishing than a soulslike.

**Time and the body (18 §2.1):**

- **Fatigue:** after 18 h awake, stamina regen −10%; after 30 h, −25%.
- **Cold:** wet and cold costs −15% max HP until Elias is warm.
- **Hunger:** after 24 h without food, max stamina −10%.
- **Heat:** in Act 7, full sun gives −10% regen.

None of these can kill Elias outside combat, and sleep, a fire or a meal clears them.

### 0.3 Poise and stagger
- Every attacker has poise. A hit deals poise damage (light 8, heavy 22, thrust 14, plunge 30). At 0 the target staggers for 40 f, and poise resets after 3 s without hits.
- **Humans yield** when HP ≤ their record's `yield_at` and poise is broken (09 §2).
- Bosses have **poise bars per phase**. Breaking one opens a 90 f "critical window".

### 0.4 Telegraphs (rules for every enemy)
- Each attack has a body tell (a shoulder drop, a weight shift, a lever spin) of at least 12 f, plus a sound tell.
- **No red flashes and no glowing eyes on humans.** A subtle white edge-glint on the weapon marks an unblockable attack.
- Difficulty changes tell length (08), not visibility.

### 0.3 Carrying the pyx (Act 11; 13 §5.3)
- Elias carries the closed pyx wrapped against his chest with his left arm. One-handed weapons only. No buckler, bow, two-handed weapon, plunge or wall-climb.
- Guard turns his body to shelter it; a guard break never makes him drop it (he falls with it held).
- Demons will not approach; only men attack. There is no aura, damage or button. Reverence is the whole mechanic.

### 0.5 The finisher prompt: Spare / Bind / Strike (09 §2a)
- On a **yielded** or **downed** enemy: **Spare** (hold Pray), **Bind** (hold Interact; needs rope), **Strike** (Heavy).
- Heavy is locked for 0.4 s after a yield begins, and Strike on a yielded man needs the button held 0.3 s: **never an accidental execution** from a combo tail.
- Killing **attacking** enemies in ordinary combat is self-defence and costs nothing (09 §2a, class 10).

### 0.4 Yield (redemption fights, 06 §4b)
- Drop guard and hold Pray with no target for 2 s: Elias lowers his weapon and kneels. It works only in redemption fights; anywhere else it is a normal prayer.

## 1. Philosophy
- **Level is training. Virtue is character. Gear is labour.** These are separate tracks.
  - **Experience** comes from fighting, travelling and the mason's work. It raises **stats**.
  - **Virtues** come only from moral acts (09). They unlock **graces**: abilities that depend on disposition.
  - **Gear** is found, bought, or made at the forge and mason's bench.
- Holy aid is never bought with experience. It comes from disposition, and mortal sin dims it (09 §4).
- **Target level at the end of the main path is 30. The cap is 40** in a single playthrough and **60** across NG+.

## 2. Stats

Each stat starts at 5 and gains +1 per level. There are 4 points per level for the first 10 levels and 3 per level after that.

| Stat | Governs | Per point | Soft cap |
|---|---|---|---|
| **Vigour** (*Robur*) | HP | +12 HP (base 100) | 30 |
| **Endurance** (*Patientia corporis*) | Stamina, carry weight | +4 stamina (base 80), +1.5 kg load | 30 |
| **Strength** | Heavy weapons, guard break, poise | Scaling on strength weapons, +1 poise | 35 |
| **Skill** (*Ars*) | Light weapons, parry window, bow | Scaling; parry +0.25 frames per 5 points (up to +2 f) | 35 |
| **Craft** (*Mason's craft*) | Repairs, climbing, traps, the bench, restitution labour speed | Unlocks craft tiers (see §5) | 25 |
| **Devotion** | Recollection pool (the prayer resource), prayer potency | +3 Recollection; +2% prayer effect | 30 |

**Devotion is not faith-as-a-stat.** It measures practice and recollection, which is a habit. Prayers still depend on grace and disposition (09 §4). A high-Devotion player in mortal sin keeps only the Miserere and the Kyrie.

### Derived values
- **Poise** = 10 + Strength + armour poise.
- **Guard stability** = weapon base + Strength/2.
- **Parry window** = 8 f base, +Skill bonus, and +2 f from the Prudence grace.
- **Recollection** fills by:
  - landing hits (1 per hit)
  - parries (5)
  - sparing (15)
  - praying at shrines (full)
  - fill-rate modifiers by soul state (09 §4)

## 3. Experience (EXP)

| Source | EXP |
|---|---|
| Defeat in fight (human, beast) | 10–60 by type |
| **Spare / bind a yielded foe** | Same as a defeat (no penalty for mercy) |
| Execute a yielded foe | **Same as a defeat** (no reward for cruelty either; the cost is moral) |
| Boss | 500–3000 |
| Mason's restitution labour | 50 per session |
| Discover a secret / codex entry | 20–100 |

Levelling happens at **wayside crosses and shrines** (16 checkpoints). Elias "takes stock" there. It is presented as rest and training. Nothing is offered to a shrine.

The curve: `EXP_to_next(L) = round(120 × L^1.55)`. That gives level 30 at about 25 h of normal play, and level 40 at about 45 h for a completionist.

## 4. Skill tree: three disciplines and the graces

Skill points come at 1 per level plus 1 per boss. All three disciplines are open from the start.

### 4.1 The Sword (combat technique; the Italian/Germanic tradition c.1300)
Historical note: the oldest surviving fencing manual, the *Royal Armouries Ms. I.33* (c.1300), teaches **sword and buckler**. MERCY bases its buckler moves on it [S].
| Tier | Skill | Effect |
|---|---|---|
| 1 | Guard of the ox (overhead stance) | Heavy attack +10% damage from stance |
| 1 | Half-sword thrust | Thrust pierces mail (bonus vs armoured) |
| 2 | **Buckler bind** (I.33 *schutzen*) | Parry with buckler that binds the blade; free counter |
| 2 | Riposte | Parry → critical +40% |
| 3 | Mordhau / murder-stroke (pommel and cross) | Guard break vs pavisiers. **Anachronism note:** the term is 15th-c. German; in game it is called the "pommel strike" |
| 3 | Disarm | Yield chance +50% on humans at low poise (opens mercy) |
| 4 | Flowing chain (the "Belmont flow") | Cancel the light-chain 3rd hit into a dodge or heavy |
| 4 | Stand fast | Guarding others (an NPC behind you) +25% poise |

### 4.2 The Staff and the Road (mobility; pilgrim craft)
| Tier | Skill | Effect |
|---|---|---|
| 1 | Staff vault | Cross gaps (gate) |
| 1 | Backdash | i-frames 6 f |
| 2 | Mason's grip | Climb rough walls (gate) |
| 2 | Roll recovery | Faster stand |
| 3 | Rope and pulley (Craft 10) | Haul platforms, cut and drop counterweights |
| 3 | Sure foot | No stagger on ice/salt |
| 4 | Long road | Stamina regen +20% after travelling |

### 4.3 The Bench (Craft)
| Tier | Skill | Effect |
|---|---|---|
| 1 | Mortar and lime | Repair broken walls (secret routes; restitution rebuilding) |
| 2 | Lamp-craft | Lantern lasts longer; light dark zones |
| 2 | Bad air | Detect foul-air wells (basilisk quest) |
| 3 | Siege craft | Use and break ladders, mantlets, crossbow cranks |
| 4 | Master's eye | See hidden doors (mortar seams) |

### 4.4 Graces (virtues ≥ 50; never bought with points)
These are effects of habits built by acts (09 §3). Even when a grace is unlocked, mortal sin suspends graces that depend on charity: Mercy, Charity and Hope. The natural virtues (Fortitude, Temperance, Justice, Prudence) remain, because they are acquired habits [S: Aquinas I-II q.65].

| Virtue | At 50 | At 80 |
|---|---|---|
| **Mercy** | Spare ring fills in 0.8 s | **Compassion:** a yielded foe tells Elias one true thing (route, ambush, name) |
| **Justice** | Bind needs no cord once per area | Testimony at hearings carries weight (reputation) |
| **Fortitude** | Poise +15 while an innocent is near | Survive one lethal blow per area at 1 HP |
| **Temperance** | Food heals +25% | Fasting days give Recollection regen |
| **Prudence** | Parry +2 f; enemy tells more visible | See a foe's record hint before the fight ("He has a son.") |
| **Hope** | Resist despair debuffs (Accuser, noonday devil) | Recollection never fully empties |
| **Charity** | Companions heal you a little | **Intercession:** a saint invoked at a shrine answers more strongly (05) |

## 5. Prayers (Recollection abilities)

Prayers are petitions. They are not spells. Effects are modest, they look natural, and **they act against demons or protect others**. They never deal "holy damage" to humans.

| Prayer (Latin as 13) | Unlock | Effect | In mortal sin |
|---|---|---|---|
| *Signum crucis* | Start | Short ward vs demonic grasp | Flickers (09 §4) |
| *Pater noster* | Start | Restore stamina over 5 s; steadies fear | Unavailable |
| *Ave Maria* | Prologue | Heal small over time | Unavailable |
| *Kyrie eleison* | Start | Calm (removes panic/despair) | **Always available** |
| *Miserere* | Act 1 confession | Remove despair; restores Recollection when prayed after sin | **Always available** |
| *Exsurgat Deus* | Act 3 (Bartolo) | Demons recoil (area) | Unavailable |
| *Sancte Michael* | Act 6 | 8 s protection vs demonic attacks for Elias and allies | Unavailable |
| *Adoramus te, Christe* | Act 5 | At a wayside cross: full Recollection refill once per visit | Unavailable |
| *Salve Regina* | Act 4 | Companions' morale and heal | Unavailable |

## 6. Combat capability curve (target timeline)

| Act | Level | Weapons | New capabilities |
|---|---|---|---|
| P | 1 | Staff | Light, heavy, dodge, guard, parry |
| 1 | 3–6 | Tomas's sword | Thrust; spare/bind/execute; vault; grip |
| 2 | 6–9 | + buckler | Buckler bind; riposte |
| 3 | 9–12 | + sling (Cecco/Nuccio motif) | Ranged; restrain |
| 4 | 12–15 | + bow (Vartan) | Aimed shots |
| 5 | 15–17 | Spear or falchion option | Reach |
| 6–7 | 17–21 | Upgrades | Flowing chain |
| 8 | 21–24 | Siege tools | Ladders, crank |
| 9–10 | 24–27 | — | Mastery |
| 11–12 | 27–30 | Final upgrades | — |

## 7. New Game+ (with 16 and 08)

| Carries over | Resets |
|---|---|
| Level and stats; skill tree; weapons, armour and upgrades; crafting materials (50%); codex (marked "From another road"); bestiary; collectible beads | **Story state** (flags, act, all records); **soul** (grace, vices, virtues, temporal, penances, restitutions); **reputation**; **key items** (letter, chisel, pyx, ribbon); **Mira's fate**; companions; the virtue graces (character is not inherited) |

- **Difficulty is chosen again** at the NG+ start. The choice can be any difficulty, including a harder one (08).
- **NG+ tiers** (NG+1 to NG+3, then capped):

| Tier | Change |
|---|---|
| NG+1 | Enemy HP/damage ×1.3. **Remixed placements** (Remnant squads advance one area earlier). 6 new elite variants (e.g. Catalan veterans with pavise teams). New codex: "The List" (Bernardo's names) |
| NG+2 | ×1.6. New elite variants (Lapo's hired Genoese crossbowmen; Ugolino's armed fraticelli). "Legion, Again" prologue variant. New codex: Agnese's letters (Bernardo's wife) |
| NG+3 | ×1.9. All bosses gain their Penitent move sets. Codex: Elias's 1298 work-ledger entries (Palestrina payroll). The Pope's register line (fictionalised; flagged) |

All NG+ additions remain historically coherent. The new elites are documented 1300 troop types: Genoese crossbowmen were famous mercenaries [S].

**Godot note:** `godot/data/ngplus_carry.json` should add `materials_pct: 0.5`, `bestiary`, `beads`, and the reset list above. The godot agents own the file; this doc only specifies the rules.

## Sources
- Royal Armouries Ms. I.33 (c.1300): Wikipedia "Royal Armouries Ms. I.33".
- Aquinas, *ST* I-II q.65 (connection of virtues; acquired vs infused), New Advent.
- Genoese crossbowmen: Wikipedia "Genoese crossbowmen".
