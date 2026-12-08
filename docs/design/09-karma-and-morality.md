# 09 — Karma, Sin, Grace and Consequence

This is the moral system of MERCY. It has two layers.

- **The soul**: Elias's own state before God. This means grace and mortal sin, venial sins, vices and virtues, temporal punishment, and amends.
- **The world**: the people Elias spares, binds or kills, and what each of them then does.

Both layers are authored and deterministic. **No dice decide a moral outcome.**

Players can see a **Light–Dark meter**. It is a summary. Underneath it are the distinctions that Catholic teaching actually makes.

## 1. Theological ground rules (c.1300, cited at the end)

1. **Mortal sin needs three things.** Grave matter, full knowledge and deliberate consent (Aquinas, *ST* I-II q.88). It destroys charity in the soul, and with it the state of grace. It is a yes/no condition.
2. **Venial sin does not destroy charity, but it disposes a person toward mortal sin** (*ST* I-II q.88 a.3). Repeated acts build vices, and vices make the next sin easier. In the same way, good acts build virtues (*ST* I-II q.51–52).
3. **Mortal sin is forgiven through contrition, confession and absolution.** Since 1215 every Christian has had to confess serious sins at least once a year to his own priest and receive Communion at Easter (Lateran IV c.21). Perfect contrition, together with the intention to confess, already reconciles a person before confession takes place (Lombard, Aquinas). Penitents still had to confess.
4. **Guilt and temporal punishment are distinct.** Absolution takes away the guilt and the eternal punishment, and it does so at once. Temporal punishment remains and is paid through **satisfaction**: the penance the priest gives, prayer, fasting and alms. **Restitution** of what was unjustly taken is required by justice. Without the intention to make it, absolution does not stand (*ST* II-II q.62).
5. **An indulgence remits temporal punishment that is already owed. It never remits guilt, and it is never a licence.** The 1300 Jubilee (*Antiquorum habet*) granted "most full pardon" (*plenissimam veniam*: remission of the punishment due, the guilt being forgiven in confession) to those who were truly penitent and had confessed, and who visited the basilicas of Sts Peter and Paul: 30 days for Romans, 15 days for pilgrims.
6. **Grace is never withdrawn as an offer.** Even in mortal sin, God moves the sinner by actual grace to repent. The game never shows total abandonment.
7. **Sacramentals and relics are not magic.** Their effect depends on the faith and disposition of the person using them (*ex opere operantis Ecclesiae*). Only the sacraments act *ex opere operato*. Saints and angels help as God wills. The game shows this help as answered prayer, never as a vending machine.
8. **Killing.**
   - Killing an attacker in the moment, in just defence of oneself or others, is not a sin when it is a side effect of defending (*ST* II-II q.64 a.7).
   - Killing a man who has **yielded** and been disarmed is not defence. Punishing him is for public authority. A private person who does it commits homicide, which is grave matter (q.64 a.3).
   - This is the line the game enforces.

## 2. What the player does (action, never prompt)

These are the moral actions in combat. All human foes can enter a **Yield** state: they kneel, drop their weapon and raise empty hands.

| Action | Input | On whom | Moral weight |
|---|---|---|---|
| **Fight** | Normal combat | Hostile foes | Lethal blows during a fight are **defence**. No sin. Shown by a small grey mark in the codex: "fell in the fight". |
| **Spare** | Hold **pray** near a yielded foe (ring fills, 1.2 s) | Yielded humans | Mercy. The foe goes free and acts on their authored *if_spared* script. |
| **Bind** | Hold **guard + pray** near a yielded foe, needs a **cord** (cheap, limited) | Yielded humans | Justice. The foe is delivered to an authority (abbey, podestà, papal marshal) and follows the *if_bound* script. Prudent, but it costs a cord and time, and sometimes a detour. |
| **Execute** | Heavy or thrust on a yielded foe | Yielded humans | **Grave matter.** Cut-away, no gore. Mortal sin once the first-time teaching beat has been shown (§4). Follows the *if_killed* script. |
| **Abandon** | Walk away from a yielded foe | Yielded humans | Neutral. The foe follows the *if_left* script, usually the same as spared, sometimes worse. |

- Beasts and demons do not yield, and these actions do not apply to them.
- The first time Elias meets a yielded foe, the conscience voice says one line: "He has given up his sword." Nothing more. After that, full knowledge is assumed.

## 2a. Justice and defence: when killing is not a sin (with 13 §5.7)

**The principle.** Not sparing someone can be right. A man who kills an attacker **to defend himself or the innocent, with proportionate force**, does not sin (Aquinas, *ST* II-II q.64 a.7). Such killings never darken the soul and never count against reputation by themselves. The model below decides **from tagged facts, not guesswork**, and makes clear cases obvious to the player.

### 2a.1 The teaching the model encodes [S]
| Source | Rule | In the model |
|---|---|---|
| *ST* II-II q.64 a.7 | Self-defence is lawful by **double effect**: the act has two effects, saving one's life (intended) and the attacker's death (not intended as an end). Force must be **proportionate**; more than is needed is unlawful. Intending to kill as a private person is not lawful | Death during active defence is `justified`. Excess force (continuing after the threat ends) is not |
| *ST* II-II q.64 a.3; q.40 a.1 | Killing as **punishment** belongs to public authority only, never to a private person. War requires lawful authority, a just cause and a right intention | Elias may never execute. Killing in battle under lawful authority (the castellan, the papal marshal) is lawful if the fight itself is just |
| *ST* II-II q.188 a.3; q.31 a.3 (the order of charity) | Defending the innocent and those in one's care is an act of charity, and for those charged with it a duty | `defending_innocent` makes force more clearly justified, never less |
| *ST* II-II q.64 a.6; a.7 | Killing the innocent is never lawful. A man who has **yielded, been disarmed or is helpless** is no longer an aggressor: killing him is **murder** | `yielded`, `disarmed`, `wounded_helpless` remove the justification |
| *ST* II-II q.108 (vengeance) | Vengeance is lawful only as justice, sought from authority, with a right intention; private hatred is sin | `vengeance` intent (authored) makes any killing sinful |
| *ST* II-II q.158 (anger) | Anger in proportion to an injustice is no sin; anger that wants harm for its own sake is | Excess and cruelty raise wrath and cruelty |

### 2a.2 Context tags (every lethal outcome carries a tag set)

**Systemic tags** are set by the combat system frame by frame; **authored tags** are set by level and scene data.

| Tag | Kind | Set when |
|---|---|---|
| `threat_active` | systemic | The enemy is armed, hostile and has attacked or begun an attack in the last 4 s, or is closing to attack |
| `defending_innocent` | systemic + authored | An innocent (tagged NPC: villager, child, pilgrim, priest, companion) is within 8 m and targeted by that enemy, or an authored "protect" objective is active |
| `yielded` | systemic | The enemy has dropped his weapon, knelt and raised his hands (the **yield state**: 06; readable pose and the **Spare / Bind / Strike** prompt) |
| `disarmed` | systemic | Weapon knocked away and not yet recovered, and not attacking unarmed |
| `fleeing` | systemic | Back turned, moving away, not attacking, for > 1 s |
| `wounded_helpless` | systemic | Downed and unable to rise (the downed state after a finisher-ready break) |
| `under_lawful_authority` | authored | Elias fights at the order of a lawful authority in a just cause: the castellan's defence of Monteriggioni (Act 1), the marshal's order at the Vigil (Act 12, light path) |
| `provoked_by_elias` | systemic + authored | Elias struck first without cause, or started the fight by a crime (theft, trespass with violence, a dark-path raid) |
| `possessed` | authored | The enemy is a possessed person (06 §4a tier II): a victim |
| `demon` | authored | A manifestation (tiers I, III, IV, V): no moral weight |
| `vengeance` | authored | Elias chose a vengeance line or path before the fight (an authored dialogue or Fork choice) |
| `witnesses` | systemic | The list of named NPCs and community groups who could see or hear (line of sight within 25 m, or the scene's authored witness list) and **when they arrived** |

### 2a.3 Classification (deterministic; first match wins)

| # | Condition | Class | Soul (13 §5.7) | Default reputation (before witnesses) |
|---|---|---|---|---|
| 1 | `demon` | **Banishing** | Good (if by the Name or a sacramental: devotion) | Gratitude where seen |
| 2 | `possessed` and `threat_active` and no non-lethal option left (a scripted fail state: the possessed man is about to kill an innocent and cannot be staggered) | **Tragic defence** | None; sorrow line | Grief; kin may resent |
| 3 | `possessed` (any other case) | **Killing a victim** | **Mortal** if deliberate (he was not the aggressor in will); venial if in the confusion of an attack | Fear and horror |
| 4 | `yielded` or `disarmed` or `wounded_helpless` | **Killing the helpless: murder** | **Mortal** (grace=false; wrath +15; cruelty +10) | Horror among witnesses; kin swear vendetta |
| 5 | `fleeing` and no authored `will_bring_harm` tag | **Killing a fleeing man** | **Mortal** (no aggression left) | Mixed: some approve; the wise do not |
| 6 | `vengeance` | **Vengeance** | **Mortal** even if he was armed (the intention corrupts it: q.64 a.7) | As witnessed |
| 7 | `provoked_by_elias` and `threat_active` | **Unjust aggression** (he caused the fight) | **Mortal** for a killing in a fight Elias began without cause; venial if a brawl he escalated by words | Against him |
| 8 | `threat_active` and `defending_innocent` | **Defence of the innocent** | **None** (a virtue: fortitude +4, charity +2) | Gratitude, strong |
| 9 | `threat_active` and `under_lawful_authority` | **Lawful combat** | **None** | Gratitude from the authority's people |
| 10 | `threat_active` | **Self-defence** | **None** | Neutral to respect |
| 11 | anything else (an unaware man killed by stealth with no authored justification) | **Unlawful killing** | **Mortal** | Against him |

**Defaults that keep it fair:**
- **Ordinary combat kills of attacking enemies are self-defence (class 10)** unless a tag says otherwise. The player is never punished for fighting men who are trying to kill him.
- **Excess force:** striking a body that is already dead does nothing; there is no "overkill" sin from damage numbers. Excess means **killing after the threat ended**, which the tags already catch (`yielded`, `disarmed`, `fleeing`, `wounded_helpless`).
- **Stealth takedowns** are non-lethal by default (a choke or a pommel blow: the man is bound or sleeps). A lethal stealth kill is allowed only where the level tags the target `threat_active` by design (a sentry about to kill a captive, a crossbowman aiming at a pilgrim), and the prompt says so.
- **Intention is authored, not guessed.** The game never reads the player's mind. `vengeance` is set only by an explicit choice that says what it is.

### 2a.4 Soul and reputation are separate

**The soul** follows the classification above, which is what Elias actually did and intended.

**Reputation** follows **what each witness saw**, through the rumour system (§10.2):
- Each witness records the event as **they** perceived it: `saw_whole`, `arrived_late` (saw only the kill), `heard_only`.
- `saw_whole` witnesses judge by the true class.
- `arrived_late` witnesses see only a man killing another. If the dead man was down, they judge it a murder until someone who `saw_whole` speaks (a truth event, §10.2).
- **Kin** of the dead (records with `kin`) **resent any killing**, even a justified one; resentment opens a hunt only if the class is 3–7 or 11, or if they were told a lie about it. A justified kill gives grief and coldness, not vendetta, unless a liar intervenes.
- A defended community's gratitude spreads at the normal rumour rate; a misread killing spreads at the same rate, and the truth can be told (Lupino's case, §10.3a).

### 2a.5 Making clear cases obvious

| Signal | How it reads |
|---|---|
| **Yield** | The enemy drops his weapon (a clatter sound), kneels, raises hands; the pose holds for at least 2 s; a pleading line ("Mercy! For the love of God!") |
| **Innocent in danger** | A white outline pulse on the innocent at risk, and a short scream or plea; enemies targeting them show a gold aim-line |
| **Possessed** | A distinct voice under the man's voice, the eyes in shadow, the man's own pleas between attacks ("Help me—") |
| **Fleeing** | Weapon lowered or dropped, back turned; a running animation that never attacks |
| **Finisher prompt** (03 §0.5) | On a yielded or downed man, three choices: **Spare** (hold Pray), **Bind** (hold Interact: needs rope from inventory), **Strike** (Heavy). Strike on a yielded man is **always** a deliberate input, never a combo tail; the Heavy is locked out for 0.4 s after the yield begins so no one executes by accident |
| **Journal line after the fight** | One quiet line reflecting how witnesses saw it: "The miller saw it all. He nodded to me." / "The women came out late. They saw only the body." / "No one saw. God did." |

### 2a.6 Example situations (15+)

| # | Situation | Tags | Class | Soul | Reputation |
|---|---|---|---|---|---|
| 1 | A Remnant raider swings at Elias in the burning street; Elias kills him | threat_active | Self-defence | None | Neutral; townsfolk who saw: respect |
| 2 | A raider is about to cut down a child; Elias kills him | threat_active, defending_innocent | Defence of the innocent | Virtue | Strong gratitude (Monteriggioni) |
| 3 | Corrado yields at the end of the Act 1 duel; Elias strikes | yielded | Murder | Mortal | Horror; Nuccio's vendetta |
| 4 | A bandit throws down his sword and runs; Elias throws a knife into his back | fleeing | Killing a fleeing man | Mortal | Mixed among bandits' victims; the abbey disapproves |
| 5 | Same, but the bandit is running to the Remnant camp to warn of a rescue in progress (authored `will_bring_harm`) | fleeing, will_bring_harm | **Not murder, but not free:** the game offers **Stop him**: a non-lethal tackle or a leg-shot with a sling. Killing him is **venial** (excess when other means existed) if a non-lethal means was available; **none** if none was (no sling, too far) | Venial / none | Little; captives grateful |
| 6 | The castellan orders Elias to the wall during a night attack; he kills two attackers on the ladders | threat_active, under_lawful_authority | Lawful combat | None | Garrison respect |
| 7 | The castellan orders Elias to hang the watchman Gualtieri | — (execution) | Elias **may refuse**. Doing it at a lawful authority's command after a judgement is not murder, but Elias is no hangman: the game offers testimony instead (15 A1). If he hangs a man he knows is innocent, it is **mortal** | Depends | The town watches |
| 8 | Elias kills the Hound's possessed wolf | demon-ridden beast | No moral weight (beasts) | None | — |
| 9 | Ciuto, possessed, attacks; Elias staggers and binds him for the priest | possessed | Mercy | Virtue | Cortona grateful |
| 10 | Ciuto is about to kill a child and cannot be staggered in time (authored fail state) | possessed, threat_active, defending_innocent, no non-lethal option | Tragic defence | None; sorrow | Grief; his mother does not curse Elias |
| 11 | Elias, in a rage after Act 9, kills an armed Remnant man who is fighting him, after choosing "Vengeance" at the Fork | threat_active, vengeance | Vengeance | Mortal | As witnessed |
| 12 | Elias starts a fight in a tavern by striking a mocker; the mocker draws a knife; Elias kills him | provoked_by_elias, threat_active | Unjust aggression | Mortal | Against him |
| 13 | A sentry is about to cut a captive's throat; Elias kills him from stealth | threat_active (authored), defending_innocent | Defence of the innocent | None | Captives grateful |
| 14 | Elias kills an unaware sentry from stealth for convenience | none | Unlawful killing | Mortal | None if unseen (God saw: journal) |
| 15 | Elias kills an attacking man; the dead man's brother arrives late and sees only the body | threat_active; witness arrived_late | Self-defence | None | Brother believes murder until the miller (saw_whole) tells him; then grief, no vendetta |
| 16 | A downed raider reaches for his dagger while Elias stands over him | wounded_helpless → threat_active (the reach clears helpless) | Self-defence | None | Respect |
| 17 | Elias banishes larvae in the church | demon | Banishing | Good | Gratitude |
| 18 | Dark path: lawful papal soldiers try to arrest Elias; he kills one | threat_active, **provoked_by_elias** (his crimes caused the arrest) | Unjust aggression | Mortal | Bounty doubles |
| 19 | Elias spares a raider who later kills a pilgrim (mercy causing harm) | — | Mercy (§8) | Virtue stays a virtue | The pilgrim's companions blame him; a priest says: "You did not kill her. He did." Binding would have prevented it: prudence teaches, mercy is not punished |

### 2a.7 Edge cases (fixed decisions)
- **The fleeing man who will warn the Remnant:** never forces a kill. The design always provides a non-lethal stop (the sling, the tackle, a gate to bar). If the player has no means, a lethal stop is classified by the rule in row 5.
- **Executions:** Elias never executes on his own authority (q.64 a.3). At a lawful authority's command he may refuse; refusing is never punished morally (it may be by the authority: a night in a cell, 18 hours).
- **Mercy causing harm** (§8, the user's rule): **mercy is never taught as a mistake.** When a spared man does harm, the harm is his; the lesson is **prudence** (bind and deliver), and the game says so through a priest, never through a soul penalty.
- **Friendly fire and chaos:** an innocent killed by Elias's area attack (holy water does not harm humans; fire jars do) is **venial** (negligence) unless the player threw deliberately into a crowd (mortal).
- **Dark-path lawful opponents** are not aggressors: resisting a lawful arrest for real crimes is `provoked_by_elias`. Redemption fights (06 §4b) are never `threat_active` against his life: their finishers are takedowns.

## 3. The soul model (hidden values, shown in the meter)

```
soul = {
  grace: true,              // false = in mortal sin
  contrite: false,          // perfect contrition made, confession still owed
  sins_unconfessed: [ids],  // authored sin records (mortal and venial), listed in examination
  venial: 0..100,           // recent venial weight, decays with prayer/sacramentals
  vices: {wrath, avarice, pride, despair(sloth/acedia), cruelty} 0..100 each
  virtues: {mercy, justice, fortitude, temperance, prudence, hope, charity} 0..100
  temporal: 0..,            // owed temporal punishment (satisfaction pool)
  penances_open: [ids],     // given by a confessor
  restitutions_open: [ids], // concrete harms that must be repaired
  last_confession: date,
  jubilee: {confessed_in_rome, days_peter, days_paul, complete}
}
```

### The visible meter: Light ↔ Dark
`meter = clamp(50 + Σvirtues/14·0.5 − Σvices/5·0.5 − venial·0.2 − (grace?0:30) − openRestitutionWeight, 0, 100)`

- **Mortal sin drops it by 30 at once.** The background shifts: candles in the HUD flicker and gutter. Confession lifts those 30 at once, because guilt is forgiven at once. **The rest moves only through virtues and restitution.** This is how the game shows truthfully that the soul is reconciled while the damage done in the world is still being repaired.
- The meter is never called "karma" on screen. Its label is *Conscience*.

### Tuning table: what moves the hidden values

| Act | Kind | Effect |
|---|---|---|
| Execute a yielded human (class 4, §2a) | Mortal | grace=false; wrath +15; cruelty +10; restitution if the victim had dependants |
| Kill an attacker in defence (classes 8–10, §2a) | **None** (8: virtue) | Ordinary combat default; no soul cost |
| Steal from the poor (authored containers marked *poor*) | Venial; mortal over a threshold | avarice +5; restitution |
| Take church goods | Sacrilege, mortal | grace=false; restitution (return to a church) |
| Lie to save yourself (authored dialogue) | Venial | pride +3 |
| Lie to protect an innocent | Venial (lying is never good, per Aquinas II-II q.110) | pride +1. It still counts; the game doesn't pretend otherwise |
| Refuse alms when you have plenty | Venial | avarice +3 |
| Mock, curse, blaspheme (dialogue) | Venial/mortal by matter | pride/wrath |
| Despair dialogue ("God did nothing") at authored temptations | Venial; mortal at the Accuser if chosen fully | despair +10 |
| Spare a yielded foe | Virtue | mercy +6 |
| Bind and deliver | Virtue | justice +6, prudence +3 |
| Defend an innocent at risk to yourself | Virtue | fortitude +6, charity +3 |
| Give alms (bread, coin) | Virtue | charity +3; venial −5 |
| Pray at a shrine or wayside cross | Devotion | venial −10; hope +2 |
| Fasting choice (skip a meal on a Friday) | Temperance | temperance +3; temporal −1 |
| Holy water used with the sign of the cross | Sacramental | venial −3 (remits venial sins *through the prayer of the Church and the user's disposition*) |
| Confession (valid: examination, contrition, purpose of amendment) | Sacrament | grace=true; sins cleared; penance assigned; vices −10% |
| Complete penance | Satisfaction | temporal −X; meter rises |
| Complete restitution | Justice | open weight removed; virtue +; NPC outcome changes |

### Vice → temptation (venial disposes to mortal, mechanically)

This is how small sins make bigger ones easier.

| Vice level | Effect |
|---|---|
| 0–24 | None |
| 25–49 | **Whispers:** at authored moments a darker option appears in Elias's thoughts. Example: "He'll come back for you. Finish it." The execute window on yielded foes widens. |
| 50–74 | Whispers come more often. The spare ring fills **slower** (1.2 s → 1.8 s), because mercy takes more effort. In dialogue, the darker reply moves to the default cursor position, so the player must choose the other one on purpose. |
| 75–100 | A **Temptation encounter** is triggered (a mini-boss of the will, see 06: the Whisperer encounters). Resisting it raises the matching virtue +15 and lowers the vice −20. Yielding to it is the vice's mortal act. |

Virtues mirror this. At 50 or more, the virtue's ability unlocks (03 §skills): Mercy gives a faster spare and **Compassion** prompts; Fortitude gives a larger poise bonus when guarding others; Hope gives resistance to the Accuser's despair debuffs.

## 4. Holy aid depends on disposition

| Aid | In grace, low vice | In grace, high vice | In mortal sin | Contrite, confession pending |
|---|---|---|---|---|
| Holy water vs demons | Full | −20% | Works weakly (−60%). The Church's blessing remains, but the user's faith is divided | −30% |
| Sign of the cross (ward vs demons) | Full | −20% | Short, flickers | −30% |
| Prayers / invocations of saints (abilities) | Available | Cooldown +25% | **Only "Miserere" and "Kyrie" are usable.** Prayers of petition for power are silent. Prayers for mercy are always heard | Available, cooldown +25% |
| St Michael (*Sancte Michael… defende nos in proelio*) | Available at full Recollection | Available | Unavailable | Available |
| Relic shrines (stat blessings, see 05) | Full | Full | **Pilgrim's rest only.** No new blessing until confession | Full |
| Angelic aid (Azarias, guardian angel's guidance) | Visible guidance lights | Fainter | **Never removed.** The guardian angel stays but does not show the path; only the conscience lines remain | Guidance restored |
| Recollection meter (03) fill rate | 100% | 80% | 40% | 80% |

**Actual grace is never cut off.** In mortal sin, three things always remain:

- The **conscience voice**, rare and quiet, at authored points.
- One **person** per act who is written to confront or invite Elias. The default per act is listed in 17 §3.
- The **guardian angel's quiet presence**: a faint warmth at every church door Elias passes, and the confession prompt there is never hidden.

The music does not turn sinister. It becomes sparse. **God is not shown as absent, only as waiting.**

## 5. Confession (a scene, not a button)

**Where.** At any church with a priest during the day, at Bartolo's side once he has joined, and at the Lateran and St Peter's penitentiaries. In 1300 there were no confessional boxes: penitents knelt before a priest seated in the church (see 13).

**The sequence:**

1. **Kneel.** The priest asks how long since Elias's last confession.
2. **Examination.** The game lists the actual `sins_unconfessed` records in plain words: "I killed a man who had yielded: Gano, at the mill." For each one, the player chooses **confess**. A sin may also be **withheld**, which makes the confession invalid and is itself a grave sin of sacrilege. The game does not tell the player this.
3. **Contrition.** Elias says why he is sorry. *"Because I fear hell"* is attrition, which is sufficient with the sacrament. *"Because I offended God, who is good"* is contrition. Both are valid. Neither choice is "wrong".
4. **Purpose of amendment and restitution.** The priest names every open restitution: "You will take care of his wife." Refusing it makes the absolution invalid.
5. **Penance.** It is authored per sin and scaled. Examples:
   - pray the seven penitential psalms at a named shrine
   - fast until None for two days
   - walk barefoot from a named gate to a named church
   - give a named sum of alms to a named hospital
   - serve the widow's harvest
6. **Absolution.** The Latin form (13). The candle in the HUD steadies. **No fanfare.**

**After confession:** grace=true and the confessed sins are cleared. The vice values drop by 10% only. Penances and restitutions open as quests. `last_confession` is updated.

The **Lateran IV annual duty** is met by a confession before Easter. A player who never confesses reaches Rome still bound by it. That is a story beat (Act 11).

## 6. Amends: restitution until it is fixed

Restitutions are **authored quests attached to the victim's record** (`world.people[id].restitution`). Each one is a concrete repair:

| Harm | Restitution | If it cannot be done |
|---|---|---|
| Killed a yielded man with dependants | Provide for them: deliver grain, coin or work to the widow; arrange with the abbey for the children | If they are also dead, offer Masses for the dead (the alms given to a priest; the player never says Mass) and carry the record |
| Stole goods | Return them to the owner, or to their heirs, or to the poor if the owner can't be found (the classic rule) | — |
| Burned a building | Labour: Elias is a mason. Rebuilding is a mini-game at the site, over several returns | — |
| Took church goods | Return them to a church; the bishop's penance | — |
| Caused a feud (vendetta opened) | Seek a **pax**: a notarised peace sworn in church with the injured family. This needs the family's consent, which depends on their record | If they refuse, the feud stays open (ending condition) |
| A death caused by a mercy that was abused | **No restitution is owed for another's free sin.** Elias did not sin by sparing. Optional charity to the bereaved builds charity. | — |

The meter climbs **only** as these close. There is no grinding: killing monsters gives nothing to the soul. Sin is not the same thing as a debt that money can clear. Restitution belongs to justice, and contrition belongs to love. Both are required, and both are shown.

**What cannot be undone is carried.** The codex keeps a struck-through name for every dead person: "Gano of the mill. Killed by your hand. His wife Bice lives on alms from Abbadia a Isola." Nothing removes it, not even the best ending.

### The Jubilee (Act 11–12 story beat)
Elias arrives in Rome on 6 April. The bull requires 15 days of visits, and he cannot complete them before the Vigil. The game says so plainly, through a Lateran penitentiary priest. He tells Elias that he may finish the visits after Easter, and that he *hopes* God will count the intention of a pilgrim who was prevented. The bull itself contains **no** clause covering hindered pilgrims (verified, see Sources), so the priest speaks of hope and not of law.

- **Ending condition `jubilee_begun`:** confessed in Rome, and at least one visit each to St Peter's and St Paul's.
- **Epilogue card:** if Elias stays the 15 days, the card "*From Easter to the octave of Ascension he made his visits*" erases the remaining `temporal` value, on the assumption that his contrition and confession were true (the card never claims to know his soul). This is the only thing in the game that clears it entirely. It is grace offered by the Church on its conditions, **not** earned by grinding and **not** a power-up. It never applies to anyone else, living or dead (13 §5.6).

## 7. The world layer: authored consequences

Every human foe and named NPC has a record. Factions have states. Consequences are **triggers** evaluated when a level loads or a scene starts. There are no random rolls.

### Per-character record (`godot/data/story/characters.json`)
```json
"gano": {
  "name": "Gano di Meo", "age": 31, "faction": "remnant_foragers",
  "role": "charcoal-burner turned forager for the Remnant",
  "motive": "Debt to Ser Lapo's men; wife Bice, two children",
  "met_at": "act1.mill",
  "yield_at": 0.25,
  "if_spared": {"set": {"gano.state": "returns_to_company"},
                "effects": ["act1.cave: remnant_scouts_led_by_gano"],
                "codex": "He went back to the company. He knew where the cave was."},
  "if_bound":  {"set": {"gano.state": "held_at_abbey"},
                "effects": ["act1.abbey: gano_confesses_route"],
                "codex": "Held at the abbey. In the morning he told the monks the company's road."},
  "if_killed": {"set": {"gano.state": "dead", "bice.state": "widowed"},
                "effects": ["act1.hub: meo_refuses_trade", "act2: meo_vendetta"],
                "restitution": "provide_for_bice",
                "codex": "Killed by your hand."},
  "if_left":   {"same_as": "if_spared"},
  "hurts": ["pietro"], "helps": ["remnant"]
}
```
Every record must fill in: name, faction, motive, `if_spared`, `if_bound`, `if_killed`, `if_left`, who they hurt or help, and codex lines for each outcome. Grunts without a name are grouped into a **squad record** that has the same fields at squad level, for example "Lapo's carters".

### Faction state (`factions.json`)
```json
"remnant": {"strength": 80, "morale": 50, "knows_elias": false,
            "plan_stage": "march", "grievance": "palestrina",
            "drivers": {"strength": "-2 per member killed or bound, -1 per spared who deserts",
                        "morale": "+5 per execution by Elias (martyrs) ; -3 per mercy that is talked about"}}
```
Other factions: `lapo_house` (money, debts), `ugolino_followers` (belief), `siena_commune` (order), `abbey_isola`, `farfa`, `catalans` (pay), `valcorvo` (survivors' trust), `rome_marshal`.

### Triggers (evaluated at level load, scene start or act end)
```json
{"id": "act1_cave_raid", "when": "flag(gano.state) == 'returns_to_company' and not flag(cave_warned)",
 "do": ["spawn act1.cave remnant_scouts_gano", "set pietro.at_risk true"]}
{"id": "act1_pietro_dies", "when": "pietro.at_risk and not flag(elias_at_cave_before_dawn)",
 "do": ["kill pietro", "codex pietro 'Killed in the cave raid. Gano had shown them the way.'"]}
```
These are evaluated by `StoryState` conditions, which use the existing expression syntax in `story_state.gd`. **What the player did** and **what the faction is doing** decide everything. Time pressure ("before dawn") is part of the authored state; nothing is decided by chance.

### Consequence design rules
1. **Logic over balance.** Ask what this specific person would do next, given their motive and their faction's situation. A starving forager returns to whoever feeds him. A conscript runs home. A zealot goes back to the cause. A father goes back for his son.
2. **A mix across the game:** about 50% of spared characters redeem or quietly help. About 30% do neutral things. **About 20% cause harm**, and that harm is foreshadowed: his motive was written plainly. Executions likewise: some create heirs or martyrs, some merely end a life, and a few "prevent" harm in-world, but they are still recorded as sin.
3. **Payoffs are visible.** Each is a person, a place or a line of dialogue, and each one links back in the codex ("*Because you spared Gano at the mill…*").
4. **Bind is the prudent path but not a magic one.** The authority it delivers to may itself be corrupt. Siena's podestà releases Lapo's men for a bribe (Act 2), and the game shows this.

## 8. Mercy is still good (the honest reconciliation)

- The game must **never** teach that mercy was a mistake. When a spared man does evil, the evil is **his**. The codex wording is always exact: "*He chose to…*", never "*Your mercy caused…*".
- **Mercy and imprudence differ.** Mercy forgives the offence. Prudence still protects others. Sparing Gano and then **warning the cave** is mercy plus prudence. Sparing him and leaving the cave unwarned when you knew he was the company's guide is imprudence, and the game recognises the difference. The warning action is available, and the codex notes whether it was taken.
- **The duty to protect.** Defending others with force during an attack is just, and it is a virtue (fortitude), not a stain.
- **Punishment belongs to authority.** Binding and delivering is the just path when someone remains a danger.
- **Hard cases** (each authored in the acts):
  1. **Gano (Act 1).** Spared, he leads scouts to the cave. Pietro dies unless Elias warned the cave. *Lesson: mercy and prudence go together.*
  2. **Corrado (Act 1).** Executed, his son Nuccio swears vendetta and reappears at Act 9 and the endings. Spared, he deserts with Nuccio and saves Elias at Act 7. Neither result is "the right number".
  3. **Baldo the Collector (Act 2).** Bound and delivered to the podestà, he is released for a bribe and kills a pilgrim innkeeper. The authority failed, not Elias. The codex says so.
  4. **The Catalan boy (Act 8).** A 14-year-old crossbow loader yields. Spared, he goes back to his captain and a companion is shot (branch 17). Bound, the abbey keeps him and he becomes a lay brother. Execution is never acceptable here.
  5. **Bernardo (Act 9).** Killing him at Palestrina (an execution if he has yielded) stops nothing. Ugolino and Lapo carry the plan forward with less restraint, and Mira is moved by harder men. *Vengeance didn't even work.*

## 9. Example sequences

### Path A: Mercy that goes wrong, held together by prudence
1. **Act 1.** Elias spares Gano (mercy +6). Then he warns the cave. Pietro lives, and Gano's scouts find the cave empty. Gano, shamed, deserts in Act 2 and turns up at Santa Maria della Scala as a porter (codex).
2. **Act 2.** Elias binds Baldo, the podestà frees him, and Baldo kills Monna Tessa. Elias is not at fault. His wrath vice rises if he chooses the "should have killed him" thought, which is venial if entertained.
3. **Act 2.** Wrath reaches 25, and whispers begin.
4. **Act 3.** He resists the Whisperer encounter and gains fortitude +15. He confesses to Bartolo a lie told at Siena, and his penance is to carry water for the friars' hospice at Cortona (a 5-minute quest).
5. **End state:** meter Light 72, in grace, one restitution open (Monna Tessa's daughter, optional charity).

### Path B: Vengeance and the long way back
1. **Act 1.** Elias executes Corrado. This is mortal; grace=false. Nuccio sees it and joins the list.
2. **Act 2.** He executes Baldo. Wrath reaches 40. In the counting-house he takes Lapo's coin (avarice; restitution to Lapo's creditors).
3. **Act 3.** Bartolo joins and sees what Elias is. Bartolo will not absolve without contrition, and Elias refuses ("not yet"). Holy water is weak. St Michael is silent. Bartolo still walks with him (the actual-grace person).
4. **Act 5, Assisi.** Mammon offers the hoard. Elias takes it. Cruelty and avarice are now over 50, and the spare ring is slow.
5. **Act 9.** He kills Bernardo, who had yielded. This is the vengeance branch (17). Mira is taken on by Ugolino's men.
6. **Act 10.** The Accuser reads the list. Turning point: Pietro, the widow's son from Act 1, is among the refugees in the aqueduct arches. He recognises Elias and asks if he found his sister. Elias breaks.
7. **Act 10 night.** A **perfect contrition** scene: no priest, alone. He is contrite, and the confession is still owed.
8. **Act 11.** Confession at St Peter's. Absolution is given. The penances are heavy:
   - deliver the hoard to the Lateran almoner (restitution)
   - provide for Corrado's widow via Farfa
   - seek Nuccio's pax. Nuccio refuses unless Elias kneels in the street before him. This is an action: kneel, and the game holds there.
9. **Act 12.** Light is at 48. Recovery can't finish before the Vigil. The ending is **The Long Penance** (17): Elias stays in Rome, works on the hospital walls, and completes his Jubilee visits. Nuccio's pax is sworn in the epilogue, or it is not, depending on the record.

## 10. Reputation: what people know, believe and feel

The soul (§3) is between Elias and God. Nobody in the world can see it. **Reputation** is the other half: what people witnessed, what they heard, what they believe, and how they feel. It is kept separate on purpose. A man can be in grace and hated in a village, and absolved and still feared. That gap is where much of the game's grief and dignity sits.

### 10.1 Per-NPC attitude
Every named NPC carries four axes and a temperament. **No numbers appear on screen.**

```json
"bice": {
  "temperament": "grudge",          // see table
  "community": ["valcorvo", "charcoal_burners"],
  "knows": [ {"event": "gano_killed", "source": "witness", "accuracy": "true", "day": "1300-03-11"} ],
  "trust": -40, "fear": 30, "gratitude": 0, "resentment": 90,   // -100..100 / 0..100
  "locked": "never_forgive",        // optional hard lock with authored reason
  "thresholds": {"helps": "trust >= 20 and resentment < 40", "refuses": "fear >= 60 or resentment >= 60",
                 "betrays": "resentment >= 80 and flag(remnant_asks_about_elias)"}
}
```

| Temperament | How it moves | Typical people |
|---|---|---|
| **Forgiving** | Resentment decays after amends (restitution ×2); it never goes below 0 | The devout poor, Mira, Fra Bartolo |
| **Grudge-holding** | Resentment never decays on its own. Only an authored pax or a large personal amend moves it, and only by half | Kin of the dead, vendetta families |
| **Fearful** | Fear rises at every reported execution and decays slowly. Above 60, the person refuses to help even when grateful | Peasants, children, the old |
| **Proud** | Resents being helped. Gratitude converts to trust slowly. Public humiliation (being spared in front of others) adds resentment | Nobles, militia captains, Meo the miller |
| **Devout** | Weighs the confession and penance they *see*, such as a public penance at a church door. Trust rises when they see it | Confraternity members, Giacomina |
| **Pragmatic** | Follows Elias's usefulness and the faction's power. Shifts quickly in both directions | Innkeepers, merchants, the podestà's men |
| **Zealous** | Belief beats evidence. They take in only rumours that fit | Ugolino's followers |

**Hard locks** are authored, and they are few. One example: Bice, the widow of a man Elias executed, **never forgives** on any branch. She accepts the grain he brings for her children because they are hungry. She does not speak to him, and she says so: "Leave it at the door." The game respects her. Restitution is still owed and still counts for the soul (§6). It does not buy her heart.

The opposite lock exists too. **Pietro**, if Elias saved him, keeps his gratitude permanently. Even on Path B he says, "You came for me." This makes the Act 10 turning point land.

### 10.2 Rumour propagation (deterministic)
An event creates a **report** with a type (witness or hearsay) and an accuracy (`true`, `exaggerated` or `false`). Reports travel along authored **channels**, at authored speeds, and arrive at fixed points in the calendar.

| Channel | Carries to | Delay | Distortion |
|---|---|---|---|
| Family | Kin anywhere | Same day locally; reaches the next hub with the family member | None (but they take sides) |
| Parish | Same pievi and their villages | 1 day | Softened by the priest when Elias has done public penance |
| Guild | Masons, charcoal-burners, carters along the road | 2–3 days, along the route | Exaggerated: "he killed three at the mill" |
| Faction | Remnant, Lapo's house, the Commune | Same day by rider | Distorted toward the faction's interest: the Remnant calls every death "murder", Siena calls it "brigandage" |
| Pilgrim road | The Francigena, then Rome | Moves with the Jubilee crowd and arrives ahead of Elias | Turns into legend, true or false |

- **Rules.** A report reaches a community when its channel's delay has passed **and** an authored carrier exists. Carriers include the widow's brother, the Remnant rider and a carter met at Siena.
- **Stopping a rumour.** If Elias kills or binds the only carrier, the rumour does not spread. Example: the Remnant rider Ruffo, Act 1. This is shown in the codex, never hidden from the player.
- **False reports** are authored for a reason. Ugolino's preachers name Elias "the Pope's hired knife" in Perugia (Act 4) whatever he has done, because that serves their cause. Townsfolk act on the lie until a witness corrects it. The witness may be Vartan, or a spared man who speaks up.
- **Community aggregate:** `community.standing = weighted mean of member attitudes + authored modifiers`, applied to unnamed townsfolk.

### 10.3 What attitude changes (behaviour, not numbers)

| System | Positive | Negative |
|---|---|---|
| Prices | Merchants knock off a share, or hand over food free | Raised prices; refusal to sell; "No bread for you" |
| Shelter | Barn, hearth, a bed at the hospice | Doors barred; Elias sleeps outside (no rest bonus) |
| Information | Shortcuts, the Remnant's route, secret paths revealed | Misdirection: a fearful villager points the wrong way, and the codex later shows that he lied |
| Guides and joiners | Gano as porter, the Catalan boy, Corrado | Possible joiners refuse |
| Betrayal | — | A resentful NPC tells the Remnant where Elias sleeps (authored ambush) |
| Testimony | At the Act 11 hearing before the papal marshal, people testify for him and he is released quickly | Testimony against him; jailed for a day, which loses a Jubilee visit |
| Crowds | Townsfolk make way; children follow him | Muttering, stones thrown; children hide |
| Side quests | Open (help with the harvest, the mill wheel, the bell rope) | Closed, or offered only through an intermediary |
| Epilogue | Per community: "In Monteriggioni they still tell how…" / "In Monteriggioni his name is not said." | |

**Mercy can be resented, and the game says so honestly.** Meo the miller has lost his granary to Gano's scouts. If Elias spared Gano, Meo blames *him*: "You let him go and he came back for my grain." That is a real feeling. The codex records it without endorsing it.

### 10.3a Folklore, fear and false accusation
Superstition moves through the same channels as rumour (06 §3).
- **Lupino**, the "lupo mannaro", and **Monna Vanna**, the "strega" (Act 1), and the refugee girl **Annuccia**, the "striga" (Act 10), are each accused by frightened people.
- **Defending them with evidence** raises the trust of devout and grateful NPCs. It also raises the *resentment* of fearful or proud ones, who wanted someone to blame.
- **Staying silent** leaves the accused hurt or driven out. Elias loses what they would have given (a path, poultices, a witness). The codex says plainly that he could have spoken.
- If Elias has a reputation for executions, villagers may whisper that **he** is the *lupo* or the witch's man. This is an authored false report, triggered when fear ≥ 60 in a community. A witness who saw him show mercy can correct it.

### 10.4 UI: no omniscient numbers
- **Behaviour first.** Posture, distance, doors, what people say, whether they sell.
- **The Journal (codex: "People")** shows each named person's portrait and **what Elias knows or has heard**, written in Elias's voice: "Bice will not look at me." "The carters in Siena have heard I killed three men. It was one." There are no bars.
- **Communities page.** Each community gets a one-line impression that changes with standing: "Monteriggioni: grateful, wary." The page also lists the rumours Elias has heard about himself.
- **No popups** of the "+5 Trust" kind. In accessibility mode an optional subtle icon appears on dialogue portraits (open hand, closed hand, lowered eyes) for players who need explicit cues (08).

## 11. Time and morality (with 18)
The world clock (18) makes time a real resource. These rules keep it from becoming a moral trap:

1. **Lateness is not a sin.** Arriving after a deadline changes the world (18 §3.3), never the soul by itself. The soul records only the **act that caused** the lateness, judged by what it was:
   - Staying to bury Giacomina's husband, tending a wounded companion, or carrying a sick pilgrim to a hospice is charity. Mercy +, the Long-road grace progress is unaffected, and nothing is recorded against Elias.
   - Leaving a dying man in order to keep the schedule is judged by that man's record (§7). If he could have been helped at small cost, it is a sin of omission (venial; charity −) [U, theological reviewer].
   - Lingering from sloth while a known deadline passes (for example, sleeping through the letter deadline on the travel map after the warning) gives sloth +1. It is not mortal: lateness is matter, but the gravity is set by intent and harm.
2. **Sunday and feast Mass (18 §3.4).** Missing it with cause (travel without a church, the sick, real emergency) is not recorded. Missing it from sloth when Mass is at hand is recorded. Provisionally that is venial plus sloth +1, flagged [U] for the theological reviewer; it is never shown as a game-ending sin.
3. **Lenten fasting (18 §6.2).** One main meal after None, abstaining from meat. Elias fasts by default. Breaking the fast without cause is venial plus gluttony +1. The sick, wounded and heavy labourers are excused (the game applies the excuse automatically when Elias is wounded below 50% HP, or after a labour session).
4. **Events that fire without Elias** (18 §7) use the same deterministic consequence scripts as everything else. A death that happens because Elias was elsewhere is **never** recorded as his sin. It is recorded as a fact ("Monna Tessa's inn closed. I was in Cortona."). It can still change **reputation**: the people who needed him may resent his absence (temperament rules, §10).
5. **Restitution travel costs real days.** Before Easter it spends slack; after Easter it is done in Eastertide (18 §3.5). Absolution is never delayed by the clock. Only the restitution quest takes time.
6. **Confession costs time** (20–40 min, plus a queue in Rome). It is never blocked by the deadline: a confessor is always reachable before the Vigil (Bartolo travels with Elias from Act 3; the abbey in the demo).

## 12. The Door: how far evil is let in (with 01 §3, 13 §5.5)

Demons do not grow stronger. They are **let in further**. The Door is a hidden **story track** for how far God permits the demons' reach on the route, given what men have consented to. It is never shown as a number. It is shown in the world.

### 12.1 Stages (authored; each has a minimum act)

| Stage | Name | Earliest | What changes in the world |
|---|---|---|---|
| 0 | Shut | before the prologue | Ordinary Lent |
| 1 | **Infestation** | Prologue (fixed: the consent and the curse of 1295; then the Sacrament stolen in the 1300 raid) | Places marked: Santa Maria Assunta after the curse, the Rocca Vecchia. Signs: dogs silent, candles that won't stay lit, birds avoiding a roof, cold air in one corner. Legion; the Hound |
| 2 | **Oppression** | Act 3 | Whisperers (§3) appear for everyone, not only at high vice. Nightmares on rest (a dream card). Possessed beasts in packs |
| 3 | **Possession spreading** | Act 4 | Ciuto is no longer alone: two or three possessed in later towns. The lying spirit takes crowds. False and cursed relics circulate (Act 5) |
| 4 | **Permitted command of weather and beasts** | Act 7 | Authored storms out of season, the noonday heat, wolves by day, a flood at the Tiber. The One at Palestrina is seen |
| 5 | **The Vigil** | Act 12 | Abaddon's tide over the Lateran crowd |

### 12.2 What opens and narrows it

`door` is an integer 0–20. The stage shown is `max(act_minimum, stage_of(door))`, so the story always escalates. **How bad** each stage is depends on `door`.

| Opens (+) | Amount |
|---|---|
| A Remnant sacrilege or murder that Elias could not prevent (authored, per act) | +1 to +2 |
| A Remnant crime Elias could have prevented and didn't (an ignored warning, a skipped event in 18 §7) | +1 |
| A community left in despair (unburied dead; an innocent accused and lynched, 09 §10.3a) | +1 |
| Elias's own sacrilege, murder of a yielded man, or despairing oath | +2 |
| Elias acting as the Remnant's instrument (§13) | +3 each |

| Narrows (−) | Amount |
|---|---|
| A spared man whose record ends `redeemed` | −1 |
| A truth told that breaks a lie (Lupino defended, the lying spirit's crowd freed) | −1 |
| Elias's confession after mortal sin | −1 |
| Each restitution closed | −1 (max −3 per act) |
| Helping a community refuse despair: burying the dead, the warning delivered, the abbey saved | −1 |
| The pyx brought safe to a priest (Act 11) | −3 |

### 12.3 What it decides

- **Density** of demonic encounters and possessed humans per region (`low` 0–6 / `mid` 7–13 / `high` 14–20).
- **Act 12:** Abaddon's tide has 2 phases at low, 3 at mid and 4 at high. At high, named NPCs in the crowd can die (17 §2).
- **Endings:** `door` feeds `plot` (17 §1). The Ninth Hour (ending 4) needs `door >= 14` or the letter undelivered.
- **The journal's "Signs" page** lists in words what Elias has seen ("At Spello the dogs would not go into the church."), never a value.
- **Never:** the Door does not touch shrine blessings, confession or the guardian angel. God's help is not rationed by the enemy.

## 13. The fallen road: Elias as the enemy's instrument

If Elias turns, he is **courted and used**. Bernardo sees himself in him, and the demon sees a second, younger Bernardo. Every stage below follows from what Elias has already done. **Every stage has an off-ramp**, and grace keeps calling at each one (§4).

| Stage | Trigger (deterministic) | What happens | Off-ramp (always reachable) |
|---|---|---|---|
| I. **Grievance** | Act 2–4 end with `not grace` and wrath or vengeance ≥ 50 | Notes left at his lodging in Bernardo's hand: "We both know what your father did. We both know what Rome does." Nuccio watches him from rooftops | Bartolo (Act 3), the Remnant boy's burial (17 §5) |
| II. **The offer** | Act 7 crossroads, in mortal sin | The noonday devil offers the mirror of Ugolino's pact: "Bernardo had a list. Make yours. I will open every door." Accepting is an action: Elias writes a name in the dust with the chisel. **Mortal; a despairing oath; `door` +3** | Corrado (if alive) scuffs the name out and walks with him; Azarias's memory |
| III. **Doors** | Act 8, Stage II taken | At Farfa Elias opens the postern for En Berenguer's men. The monks he could have warned die by their records | The Catalan boy he once spared (if he did) refuses to go in; Bartolo shrives the dying in front of him |
| IV. **The pyx** | Act 11, Stage III taken | Elias holds the recovered pyx and gives it to Ugolino knowingly. **The gravest act in the game; `door` +3** | The real priest at St Peter's calls him by name; Mira's voice in the crowd |
| V. **The Vigil** | Act 12, Stage IV taken | Elias stands in the Remnant line and kills those the plot needs dead (the deacon with the triple candle, the marshal's men). He is never asked to harm the Pope (history requires Boniface to live) | The priest at the Lateran side door; **Bernardo himself**, who may turn before Elias does (a mirror reversed); Mira |

**The point of no return is death in final impenitence, and nothing else.** No stage locks redemption while Elias lives. At every authored death point (17 §4b), if Elias is dying, the **pray** input stays live for his last breaths. The guardian angel's warmth is there; a single bell sounds. Holding pray is an act of contrition, and it is enough (09 §1: perfect contrition with the intention to confess). Doing nothing is the choice the game respects.

**Who opposes him on it:** good and lawful men and his own former friends, in **redemption fights** where they refuse to kill him (06 §4b). Demons walk beside him and turn on him only when he wavers or turns back, which is the cost of returning; at the end comes their betrayal.

**What the fallen road gives:** nothing worth having. There are no power-ups, no dark abilities and no shortcuts. The Remnant feeds him and calls him brother; that is all. 100% never requires it (07 §4).

## 14. How Elias looks: the visible soul (with 04, Appearance)

The model shows **who Elias has become**, slowly and plausibly. No glowing eyes, veins, horns or cartoon corruption: only what a medieval eye would read in a man.

| State (derived; never a number) | Clothes and gear | Face and body | Posture and animation |
|---|---|---|---|
| **Light path** (`path == light`, in grace most of the time) | Tunic and cloak mended and brushed; the **paternoster cord** at the belt; pilgrim badges on the hat; Anselm's small crucifix on a thong | Clean-shaven or trimmed; washed when water is near | Upright; nods at shrines; crosses himself at church doors |
| **Neutral / struggling** | Worn but kept | Stubble; tired eyes | Default |
| **Dark path** (`path == dark`, or `fallen_stage` ≥ II) | Unmended tears, wine and blood **stains** (brown, not gore), mud left on; the paternoster cord gone (sold or thrown away, an authored beat); badges torn off; Remnant salt-cord at the wrist from Stage III | Unwashed; beard grown ragged; a harder jaw set; eyes that don't settle on faces | Shoulders forward; hand rests on the weapon in towns; walks past shrines; never crosses himself |
| **Penitent / returning** (`path == returning` after confession) | **Plain undyed penitent's tunic** (a real period custom for public penitents), rope belt, bare head in churches; ashes on the forehead on the day of confession; the paternoster cord back | **Scars kept**: every wound taken on the dark road stays on the model; hair cropped short | Slower; kneels longer; eyes lowered before priests, steady before enemies |

**Thresholds:** the state layer updates only at rest points (sleep, confession, act transitions), never mid-scene, with a fade of 2–3 steps per change so that the change reads as time passing.

**Reputation and the look (09 §10):**
| Look | NPC reaction |
|---|---|
| Light | Children approach; innkeepers offer the near table; priests greet him by "pilgrim" |
| Dark | Mothers pull children in; gates question him longer (+1 hour wait, 18); a friar stops him to ask if he wants confession; Remnant men nod to him |
| Penitent | Pilgrims share bread; some mock; priests treat him gently; former victims recognise him and may speak (09 §10.4) |

**Rules:** the look always reflects the state, but **disguise is possible** (a clean cloak or a borrowed tunic hides clothes, not the face). The look never locks content; it is flavour and reputation input only.

## Sources
- Justice and defence (§2a): Aquinas, *Summa theologiae* II-II q.31 a.3, q.40 a.1, q.64 a.3, a.6, a.7, q.108, q.158, q.188 a.3 (newadvent.org/summa); CCC 2263–2265.
- Aquinas, *Summa Theologiae* I-II q.88 a.3 (venial disposes to mortal); I-II q.51–52 (habits); II-II q.62 (restitution); q.64 a.3, a.7 (killing; self-defence; double effect); q.110 (lying). New Advent: https://www.newadvent.org/summa/
- Fourth Lateran Council (1215), canons 20–21: Papal Encyclicals Online / Fordham Medieval Sourcebook.
- Boniface VIII, *Antiquorum habet fida relatio* (22 Feb 1300). The Latin text is verified (Univ. Wien Kirchengeschichte PDF). It grants pardon to those "vere poenitentibus et confessis", "plenissimam omnium suorum… veniam peccatorum"; Romans must visit "ad minus triginta diebus", pilgrims and outsiders "diebus quindecim", "saltem semel in die". **The bull contains no clause for pilgrims hindered on the road.** That is why the priest in §6 offers it only as hope.
- Catholic Encyclopedia: "Indulgences", "Contrition", "Sacramentals", "Restitution", "Actual Grace".
- Peter Lombard, *Sentences* IV d.17 (contrition and confession), via the Catholic Encyclopedia, "Contrition".
