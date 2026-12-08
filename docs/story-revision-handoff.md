# Story revision handoff: 1295 prologue and five-year time skip (for FIX / game code)

**From:** the story-canon pass (Dec 2026). **To:** whoever edits `godot/` (currently FIX).
**Canon:** `docs/design/timeline.md` comes first. After it: `01-story.md` §6 (prologue), §6b (time skip), Act 1 and Act 12; `02-characters-npcs.md`; `15-demo-spec.md` P1–P16 and A1–A14.
**Not done here:** no game file was edited and nothing was committed. Line numbers come from a grep at HEAD `16c4188` plus the current working tree, so they may drift.

---

## 0. What changed, in five lines
1. **Prologue:** Thu 10 Mar **1295**, Lent III. Elias is **16** and beardless; Mira is **~6**. The church is a parish church in 1295, not a pieve, so it has **no font** and no 1299 bell.
2. **The attack:** grieving shepherds from Casalino were lied to by the Count's man, Guidaccio, who told them a mason from the castle burned their children. **There is no Remnant, Bernardo or Corrado in 1295.**
3. **Deaths:** **Vieri** (a shepherd) kills Tomas. **Guidaccio** takes Mira and kills Anselm. **Anselm consumes the Hosts first**, so nothing is profaned. **Legion kills no one.**
4. **Time skip:** "Five years later." The game resumes on Thu 10 Mar **1300**, the fifth anniversary. Elias is **~21**, bearded and already armed with Tomas's sword; Mira is **~11** and with the Count. That night the **Remnant** raids Monteriggioni and takes the Hosts.
5. Gualtieri opens the gate in **both** years. The Remnant and Bernardo belong to **1300 only**. Corrado can stay in the 1295 demo as **the Count's hired man at the gate**: this is §C Option A, a pending decision for Jared.

---

## A. `godot/data/story/story_dates.json` (FIX already made this data-driven: thank you)

Replace the values as follows. The demo (church + town slice) is all **1295** (§C Option A). Add a 1300 block only when a 1300 scene exists.

```json
{
  "_note": "1295 prologue + 1300 main game (docs/design/timeline.md).",
  "prologue": {
    "year": 1295,
    "save_date_label": "Thursday 10 March 1295",
    "church_card_place": "Santa Maria Assunta, Monteriggioni",
    "church_card_date": "Thursday in the third week of Lent, the tenth day of March, 1295",
    "town_card_place": "Monteriggioni, a castle of the Commune of Siena",
    "town_card_date": "Thursday in the third week of Lent, the tenth day of March, in the Year of Our Lord 1295",
    "menu_subtitle": "Tuscany  ·  Lent, 1295 – 1300"
  },
  "time_skip": { "card": "Five years later." },
  "ages": { "elias": 16, "mira": 6, "elias_1300": 21, "mira_1300": 11 }
}
```
- The town slice keeps reading `prologue.*`, which now says 1295 (§C Option A).
- `save_system.gd:96`: the default label `"Holy Week, 1300"` should become `"Lent, 1300"`, because the demo never reaches Holy Week.

## B. Prologue church: `godot/data/dialogue/en/slice.json` (`pro.*`) and `church_level.gd`

**Why these must change:** in 1295 there is no Jubilee ("year of pardon", "Rome"), no Remnant, and no robbery for the chalice. The night is the mother's anniversary vigil. The scene structure can stay (explore → bell → fight → after); the **text and the outcome** change.

| ID | Current | Replace with | Why |
|---|---|---|---|
| `pro.vespers[3]` | "…The Holy Father has opened the year of pardon. We leave for Rome after Easter…" | "A while, Father. It's Mamma's night. Papa wants us to keep the vigil until your Mass at dawn." | No Jubilee until 22 Feb 1300; the night is now Cecilia's anniversary (d. 10 Mar 1289) |
| `pro.vespers[6]` | "Trim the candles… confess before the road." | "Trim the candles, and say your prayers before the altar. Pray for our new Holy Father too. He will need it. I'll be here if you'd like to confess." | Boniface VIII, elected 24 Dec 1294; there is no road yet |
| `pro.mira[0]` | "Elias! Papa says Rome. Rome, Elias!" | "Elias! Papa says we can stay up all night. All night, Elias!" | No pilgrimage in 1295; Mira is 6 |
| `pro.mira[4]` | "Then she'll pray for us all the way to Rome." | "Then I'll pray for her. And for the sad lord at the ashes. He was crying." | Mira prays for the Count before she knows him. **This is the line that breaks him in Act 12.** Keep it |
| `pro.tomas[3]` | "I'm wanted with the watch at the Porta Franca. Take Mira home when you're done here." | "I'll sit at the back. Keep your sister by you tonight, Elias. Whatever happens." | Tomas stays in the church and dies there. "Whatever happens" sets up the hand Elias lets go |
| `pro.confess_ask[0]` | "Before a long road a man should set down what he carries…" | "On your mother's night a man should set down what he carries. Will you confess, Elias?" | No road |
| `pro.confess[2]` | "…And when the Remnant burned the Bianchi farm, I wished them dead." | "I've been short with my father. I was lazy at my prayers. And I've been angry at God for taking Mamma, and I never told Him." | No Remnant in 1295 |
| `pro.confess[3]` | "Anger at a wrong is no sin. The wish for a man's death is. Pray for them, Elias, even them." | "Then tell Him. He would rather have your anger than your silence. Then let Him answer you." | Theme of the night; orthodox (the Psalms of lament) |
| `pro.confess[4]` | "…once more for the men of the Remnant." | "For your penance, say the Pater noster seven times tonight: once for your mother, and once for whoever you find hardest to love." | Pays off in 1300, when his Ash Wednesday penance is to pray for Tomas's killers |
| `pro.confess[5]` | absolution formula | **keep** | — |
| `pro.bell[0]` | "Who rang? Elias, who is in the tower?" | **keep** | — |
| `pro.bell[1]` | "Silver for the Remnant, priest! The chalice…" | Speaker **Shepherd (Vieri)**: "Where is the mason? The big one, with the hammer! You've hidden him in here!" | The shepherds were lied to; they come for a man, not for silver |
| `pro.bell[2]` | "You will not touch the altar. Elias, stay behind me." | "This is God's house. Elias, take your sister behind the screen." | Then Anselm goes to the aumbry (new line below) |
| `pro.after[0]` | "They came for the chalice. They will come back with more." | **Cut** in the full prologue (see the new scene list). For a reduced demo: "They were looking for a man they'd been told about. Someone lied to them." | — |
| `pro.after[1]` | "The Lord is safe. The lamp still burns. Go to your father at the Porta Franca…" | **Cut** in the full prologue. Anselm's last words are now "Put it out. He is not here: I have received Him." | The lamp goes **out**, by Elias's hand |

**New lines to add** (IDs are suggestions; the full beats are in 15 P3–P13):

| New ID | Speaker | Text |
|---|---|---|
| `pro.sparrow.001` | Mira | "It can't fly with one wing." |
| `pro.sparrow.002` | Elias | "Tomorrow." |
| `pro.song.001` | Mira | "Sing Mamma's song." |
| `pro.song.002` | Elias | "I only know the tune." *(He hums; leitmotif. No lyric.)* |
| `pro.knock.001` | Tomas | "Three taps. If it rings, it's sound. If a mason hears it through a wall, it means *I'm here.*" |
| `pro.doors.001` | Tomas | "Hold her. Whatever happens." |
| `pro.consume.001` | Anselm | *(kneeling at the aumbry, low)* "Domine, non sum dignus…" *(no close-up of the Host; he rises, closes the empty pyx)* |
| `pro.lastlook.001` | Mira | "Knock, Elias. I'll hear you." *(three knocks on the rider's mail)* |
| `pro.tomas_dying.001` | Tomas | *(to Vieri)* "You've lost children. Look at you." |
| `pro.tomas_dying.002` | Tomas | *(to Elias; the sword and chisel)* "Don't make them pay for it. Bring her home." |
| `pro.anselm_last.001` | Anselm | "Put it out. He is not here: I have received Him." |
| `pro.oath.001` | Elias | "Help me find her." |
| `pro.skip.card` | card | "Five years later." |
| `pro.skip.vo.001–005` | Elias (V.O., one line per still) | "Orvieto. Everyone had seen a girl. No one had seen her." / "I found the man. I let him live. I didn't let him go." / "Palestrina. I needed the wage. I told myself it was only stone." / "Her name, under a bench. Three marks beside it." / "Ash Wednesday. I went back to confession. Father asked me to pray for them. I'm trying." |

**Choice to implement (P7, no prompt):** Elias holds Mira's hand (hold guard). Pressing attack **lets go** (`let_go = true`) and he goes for Vieri. Holding guard keeps her hand about 3 s, then the rider pulls her free (`let_go = false`). **Either way she is taken.** The flag only changes later memory lines ("I let go" or "I couldn't hold on").

**`church_level.gd` set and staging:**

| Line | Now | Change |
|---|---|---|
| header comment (l.9) | "…Remnant thieves come for the chalice" | "…deceived shepherds break in; Anselm consumes the Hosts; Tomas falls; Mira is taken; Legion" |
| l.189 | "west door (open, daylight beyond)" | **Night** (Vespers, then the third hour). The door is shut and barred until it breaks |
| font | none present: **good** | Keep it absent in 1295 (the font arrives in 1296). The stoup at the door (l.191) is fine |
| bell (l.200, 864–869) | toll with no ringer | **keep**; any visible bell date must not read 1299 |
| aumbry (l.228) | grille and mason's mark | **keep**; the lamp must be able to go **out** at the end |
| altar (l.250) | violet Lenten frontal | **keep** (Lent III). The painted cross stays **unveiled** (veiling starts Passion Sunday, 20 Mar 1295) |
| l.773 stoup toast | "In nomine Patris…" | keep |
| l.62 chapter | "Prologue: The lamp before the Lord" | keep (it fits even better now) |
| cast | Elias model in the church | Use the **approved 16-year-old** Elias (`model_target_approved.png`), beardless |
| cast | Mira | Her current asset reads about 9. She should be **~6 (about 5 heads)**; until a new asset exists, scale and flag it. **Child rule.** |
| cast | Tomas, Anselm | Ages ~40 and ~55 (portraits read older; acceptable for the demo, but flagged) |

## C. Town slice: `slice_level.gd` and `slice.json` (`act1.*`)

**Conflict.** The slice has Tomas alive at the gate handing Elias the sword, and Corrado of the Remnant holding the gate. Under the new canon, Tomas dies in the church in 1295 and the Remnant exists only from 1299. **Jared's standing direction is that the demo is the 1295 prologue, with Elias 16 and beardless.** So the slice must become part of the **1295 night**. Two ways to do that are below; **Jared picks**. Option A is recommended because it reuses the built Corrado boss and mercy payoff.

**Option A, recommended: the chase to the gate (1295), with Corrado as the Count's hired man.**
- **The new beat.** After Legion and Tomas's death, Elias, 16, runs out with his father's sword after the riders who have Mira. He goes through the piazza to the **Porta Fiorentina**, which Gualtieri opened to "the Count's officer". **Corrado**, about 33 in 1295, is a sword-for-hire from Cave in Colonna country, retained by the Count through his late wife's lands. He holds the gate while Guidaccio rides out with Mira. Elias fights him and gets the spare/execute choice. Either way the riders are gone into the dark.
- **What it keeps:**
  - the Corrado boss, rig and phases
  - Elias's first sword fight
  - "A man on his knees is still a man"
  - the end card "Corrado lives, and owes you a son"
- **The payoff is five years later.** In Act 1 (1300), Corrado is the Count's man lent to the Remnant as its sergeant. **If he was spared in 1295**, he yields at once and repays the debt: he tells Elias that Mira is alive and in the Count's cart ("I owe you a son"). **If he was executed**, the Act 1 mid-boss is another sergeant, and **Nuccio** (15 in 1300) hunts Elias from Act 1 instead of Act 9.
- **Canon impact: NOT yet applied to the docs.** If Jared approves, update the following:
  - `timeline.md` §3 (Corrado's 1295 role) and §5 (Corrado held the gate and killed no one)
  - `01-story.md` §6, adding a scene "8b. The gate" between 8 and 9
  - `02-characters-npcs.md`, Corrado's entry
  - `06` §1a (the arena is the Porta Fiorentina in 1295; the burnt mill rematch is in 1300)
  - `15-demo-spec.md`, adding a P-row
  - `17`, Corrado's state and the Nuccio vendetta timing

| ID | Current | Replace with (speaker) |
|---|---|---|
| `act1.tomas_sword.*` (8 lines) | Tomas at the gate gives the sword before the attack | **Cut as a scene.** The sword is now given dying in the church (`pro.tomas_dying.002`). Keep the mercy tutorial line and move it to Elias at the gate as a memory: *"A man on his knees is still a man."* If a pre-attack town walk is kept, **Gualtieri** speaks .001–.002: "Riders on the Siena road, Count's livery. Their officer has business with the castellan, he says." / Elias: "At this hour?" |
| `act1.corrado_gate.001` | "The mason's boy. With Tomas's sword. Go home, ragazzo; the gate is ours tonight." | Corrado: "The mason's boy. With his father's sword. Go home, ragazzo. There's nothing for you past this gate tonight." |
| `act1.corrado_gate.002` | "Then I'll go home through it." | Elias: "My sister is past this gate." |
| `slice_level.gd:821` | toast "The Remnant! In the piazza!" | "Riders! In the piazza!" |
| `slice_level.gd:826` | boss bar "Corrado da Cave", "Sergeant of the Remnant" | "Corrado da Cave", "Sword for hire" |
| `slice_level.gd:88` | chapter "Slice: The Remnant at the gate" | "Prologue: The gate" |
| `slice_level.gd:883, 890, 916, 1141`, `title_shot.gd:24` | Corrado yield, weapon swap, "I owe you a son", end cards | **keep** |
| end of slice | — | After the end card, P13–P16 of 15: the oath, then "Five years later." (or, in a short demo, the oath card alone) |

- **Dates:** the slice uses `prologue.*` (1295). Drop the `slice` 1300 block from §A until a 1300 scene exists.
- **Elias model:** the **approved 16-year-old** (`model_target_approved.png`). He starts with the **staff** in the church and gets the **sword** from Tomas at his death, before the chase.
- **Night:** the slice is night, at the third or fourth hour. The town's dusk sky can stay for the earlier walk, if one is kept.
- **Scene and asset names:** `monteriggioni_1300.tscn` and `_layout.json` can keep their file names. The **walls are the same in 1295**: Monteriggioni was built 1214–19.

**Option B: the slice is the night of the 1300 raid** (only if the demo is later extended past the time skip). Ranieri replaces Tomas at the gate; Corrado is the Remnant's sergeant ("Elia di Tomaso. The mason. Your name's on a list"). This needs the **21-year-old bearded** Elias, which doesn't exist yet and needs Jared's approval, plus a canon tweak (Elias reaches home at dusk on 10 Mar 1300, not dawn on the 11th). **It conflicts with "demo = 1295 prologue", so it is not recommended now.**

## D. Other strings

| File:line | Current | Change |
|---|---|---|
| `scripts/ui/manuscript_menu.gd:214` | "Elias carries a pilgrim's staff. At the castle he meets Tomas; the road ahead leads toward Rome." | "1295: a boy with a pilgrim's staff keeps vigil with his father and sister. Five years later he comes home with his father's sword, and the road leads to Rome." |
| `scripts/debug/title_shot.gd:24` | end card "Corrado lives, and owes you a son." | keep (1300) |
| `scripts/ui/tools/ui_capture.gd:82` | "The road to Rome lies before us." | keep (a test string) |
| `godot/data/dialogue/dialogue.csv` | mirrors `act1.*` | regenerate from `slice.json` after §C |
| `godot/data/story/characters.json` | no ages found | if ages are added later, use timeline §3 |
| Tests: `church_autotest.gd`, `slice_autotest.gd` | may assert old strings or dates | update expected strings with §B and §C (not inspected line by line here) |

## E. Hard rules for the implementation (orthodoxy and kids)
- **No lay hand touches the Host**, and the Host is never shown in close-up. Anselm consumes the Hosts reverently, kneeling, off-focus.
- **Legion kills no one.** The killing is done by men. Legion is driven off by God (*Exsurgat*), not "defeated".
- **No gore:** deaths are off-frame or turned away, with a single swing at most. **Mira is never struck.** The Count never strikes her.
- **Mira at 6 and at 11 is a child:** proportions and costume per the bible.
- No chant except at sacred moments. **No music over the deaths**: wind only, then a single viola.
- The Count does **not** appear in the 1295 church, only as a silhouette at the gate. **No raven arms** anywhere.

## F. Not touched by this pass
- **Game files:** all `godot/` files (scripts, scenes, data, assets, tests).
- **Art:** the character-bible images; `docs/character-bible/QA.md`, `coverage.json`, `provenance.json` and `verification.json`. QA.md still mentions the legacy Count Ruggero.
- **Older docs:** `game/v3/` (the JS demo); `docs/design/09` and `19` beyond the one row noted.
- **Git:** no commit.
