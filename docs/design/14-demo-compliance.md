# 14 — Demo Compliance: What in the Current Demo Must Change

This is a list for the developers. The demo lives in `game/v3/` (JS) and is being ported to `godot/`. Line numbers come from a grep made on 2026-12-06 and may drift. **This document edits no code.**

| File:line | Current | Problem | Change to |
|---|---|---|---|
| `church.js:666` | Holy Thursday title card | The prologue is now Thu **10 March** 1300, the second week of Lent (12) | "*Thursday of the second week of Lent, the tenth day of March…*" |
| `church.js:706` | Bell "bound at the Gloria" line | Bells ring normally in Lent; Holy Thursday silence doesn't apply | One toll with no ringer (15 P5) |
| `church.js:713, 737, 755` | Count Ruggero lines | The Count is cut (01 §2) | Bernardo's lines (01 §6.3) |
| `church.js:763` | St Michael flash | Angelic appearance as a power-up | Remove. Legion is driven off by Anselm's *Exsurgat* |
| `church.js:783` | Cardinal Penitentiary line | Keep, but tie it to the letter (01 §5) | "The Cardinal Penitentiary must have this before Holy Thursday." |
| `church.js:343` | Inscriptions "MCCXIIII" and "+ S VGOLINI DE VALCORVO…A D MCCLXII" (both retired) | **Change.** The church is now Santa Maria Assunta (the real church of Monteriggioni; 13 §2.1). The 1262 tomb slab may stay, but rename it so it doesn't clash with Fra Ugolino (for example "+ S IACOBI…A D MCCLXII"). Replace "MCCXIIII" with the dedication board "SANCTA MARIA…MCCXXXV" (15 P3) | Also rename every "St Lucy" / "Santa Lucia" string in `church.js`, `story.js`, `game.js`, `world.js` and `levels/act1.js` |
| Church exit card | "Follow the Count's riders into the hills." | Count | "*I. The Burning Valley. Friday, the eleventh day of March, 1300.*" |
| `bosses.js:1` | Corrado | Keep, re-motivated (06 §5 1a) | — |
| `bosses.js:206` | "…The Count holds him so that I obey." | Count | "My son rides with the company. If I don't come back, they'll ask him why." |
| `bosses.js:210, 216` | Hound lines (rename: the Hound of the Montagnola) | Keep; make the demonic origin Legion (Mk 5:13) | — |
| `bosses.js:386–437` | **Malacoda** boss, flag `malacoda="seen"` | Dante's literary demon (c.1308–20) | Reuse the fight as Legion phase 2. Flag → `legion_phase2` |
| `enemies.js:4, 39–41, 357–379` | Count model and arms "Or, a raven sable — Valcorvo" | Count | Re-dress as **Bernardo** (02). Drop the raven arms entirely: the gates of Monteriggioni carry Siena's black-and-white *balzana* |
| `cloth.js:1` | Count's mantle | Count | Bernardo's faded Colonna surcoat (arms cut away) |
| `game.js:56`, `levels/act1.js:56` | "Rosary" | Anachronism | "Paternoster cord" |
| `mercy.js:30`, `story.js:171` | Mercy toasts | Text verdicts are cheesy (00) | Remove. Behaviour and codex only |
| `story.js:190` | "Not anger. Resolve." | Cheesy verdict | Remove |
| `story.js:199`, `game.js:1091` | Bell lines | Lent bell logic | As P5 |
| Any crusader red cross on Elias (level-authoring) | Wrong for a pilgrim | 13 §8 | Plain mantle or a pilgrim's badge |
| `music.gd` keys | `boss_malacoda`, `rosary` | See 10 | `boss_legion`…, `shrine` |
| Tabernacle/reservation | Verify it is a wall aumbry with a lamp, not an altar tabernacle | 13 §2.4 | — |
| The pyx | Ensure no lay hands touch the Host | 13 §5.3 | Anselm is struck down before he can consume; the pyx with the Hosts is stolen (01 §2a). No lay hands touch the Host, ever |

## Sources
Repo grep; 01, 06, 12, 13.
