# 14 — Demo Compliance: What in the Current Demo Must Change

This is a list for the developers. The demo lives in `game/v3/` (JS) and is being ported to `godot/`. **Dec 2026 revision:** the prologue moved to **1295** with a five-year time skip (timeline.md). The Godot-side text changes are listed in `docs/story-revision-handoff.md`; rows below are updated to the new canon. Line numbers come from a grep made on 2026-12-06 and may drift. **This document edits no code.**

| File:line | Current | Problem | Change to |
|---|---|---|---|
| `church.js:666` | Holy Thursday title card | The prologue is now Thu **10 March 1295**, the third week of Lent (timeline §2) | "*Thursday in the third week of Lent, the tenth day of March, in the Year of Our Lord 1295…*" |
| `church.js:706` | Bell "bound at the Gloria" line | Bells ring normally in Lent; Holy Thursday silence doesn't apply | One toll with no ringer (15 P5) |
| `church.js:713, 737, 755` | Count Ruggero lines | The Count is **not on screen** in the prologue (only a silhouette at the gate); Bernardo is **not present in 1295** | Shepherds' shouts and Vieri's lines (01 §6.4–6.8; handoff §A) |
| `church.js:763` | St Michael flash | Angelic appearance as a power-up | Remove. Legion is driven off by Anselm's *Exsurgat* |
| `church.js:783` | Cardinal Penitentiary line | **Move to 1300**: the letter is Don Bindo's, given at dawn on 11 Mar 1300 (01 §5) | Anselm's last line in 1295: "Put it out. He is not here: I have received Him." Bindo's in 1300: "The Cardinal Penitentiary must have this before Holy Thursday." |
| `church.js:343` | Inscriptions "MCCXIIII" and "+ S VGOLINI DE VALCORVO…A D MCCLXII" (both retired) | **Change.** The church is now Santa Maria Assunta (the real church of Monteriggioni; 13 §2.1). The 1262 tomb slab may stay, but rename it so it doesn't clash with Fra Ugolino (for example "+ S IACOBI…A D MCCLXII"). Replace "MCCXIIII" with the dedication board "SANCTA MARIA…MCCXXXV" (15 P3) | Also rename every "St Lucy" / "Santa Lucia" string in `church.js`, `story.js`, `game.js`, `world.js` and `levels/act1.js` |
| Church exit card | "Follow the Count's riders into the hills." | Time skip | "***Five years later.***", then "*I. The Burning Valley. Friday, the eleventh day of March, 1300.*" (15 P14–P16) |
| `bosses.js:1` | Corrado | Keep, re-motivated (06 §5 1a) | — |
| `bosses.js:206` | "…The Count holds him so that I obey." | Corrado serves the Remnant, and the Count is its patron | "My son rides with the company, younger than you. If I don't come back, they'll ask him why." |
| `bosses.js:210, 216` | Hound lines (rename: the Hound of the Montagnola) | Keep; make the demonic origin Legion (Mk 5:13) | — |
| `bosses.js:386–437` | **Malacoda** boss, flag `malacoda="seen"` | Dante's literary demon (c.1308–20) | Reuse the fight as Legion phase 2. Flag → `legion_phase2` |
| `enemies.js:4, 39–41, 357–379` | Count model and arms "Or, a raven sable — Valcorvo" | Old Count | Re-dress as **Bernardo** (02). Drop the raven arms entirely: the gates of Monteriggioni carry Siena's black-and-white *balzana*. The **new** Count (Castelselva) needs a separate rig later (briefs) |
| `cloth.js:1` | Count's mantle | Count | Bernardo's faded Colonna surcoat (arms cut away) |
| `game.js:56`, `levels/act1.js:56` | "Rosary" | Anachronism | "Paternoster cord" |
| `mercy.js:30`, `story.js:171` | Mercy toasts | Text verdicts are cheesy (00) | Remove. Behaviour and codex only |
| `story.js:190` | "Not anger. Resolve." | Cheesy verdict | Remove |
| `story.js:199`, `game.js:1091` | Bell lines | Lent bell logic | As P5 |
| Any crusader red cross on Elias (level-authoring) | Wrong for a pilgrim | 13 §8 | Plain mantle or a pilgrim's badge |
| `music.gd` keys | `boss_malacoda`, `rosary` | See 10 | `boss_legion`…, `shrine` |
| Tabernacle/reservation | Verify it is a wall aumbry with a lamp, not an altar tabernacle | 13 §2.4 | — |
| The pyx | Ensure no lay hands touch the Host | 13 §5.3 | **1295:** Anselm consumes the Hosts before the doors break; nothing is profaned. **1300 (offscreen raid):** the pyx with the Hosts is stolen (01 §2a). No lay hands touch the Host, ever |
| Font and bell in the prologue church | Any 1296 font or 1299 bell in the nave | Anachronism in 1295 (timeline §2) | No font (stoup only); older bell |
| Ages | Elias 16 / Mira 9 | Now 16 / 6 in 1295 and 21 / 11 in 1300 | Two Elias models (beardless, bearded) and two Mira scales (briefs) |

## Sources
Repo grep; 01, 06, 12, 13.
