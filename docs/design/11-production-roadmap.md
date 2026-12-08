# 11 — Production Roadmap

Assumption: **one creator plus AI helpers** (code agents, art and audio tools, writing support). The plan is honest about what that team can ship.

## 1. Milestones
| # | Milestone | Content | Exit criteria | Est. |
|---|---|---|---|---|
| M0 | **Design lock** | This GDD; the user resolves the open questions | Antagonist and route signed off | 2 wks |
| M1 | **Demo / vertical slice** (15) | Prologue + Act 1: 3 bosses, 7 named records, confession, reputation, saves/menu | All 8 demo checks (15 §4); 60 fps on min-spec PC and Steam Deck | 4–6 mo |
| M2 | **Systems complete** | StoryState extended (soul, reputation, rumours, triggers); codex; NG+; full combat move list; 4 difficulties | Every 09/17 data type loads from JSON; ending evaluation unit-tested over all axis combinations | 2–3 mo |
| M3 | **Alpha, Acts 2–4** | Siena, Chiana, Trasimeno | Playable end to end, greybox OK | 4 mo |
| M4 | **Alpha, Acts 5–8** | Assisi to Farfa | Same | 4 mo |
| M5 | **Alpha, Acts 9–12 + epilogue** | Branches, finale variants, 10 endings | All endings reachable | 4 mo |
| M6 | **Content complete / beta** | Art pass, VO, music, 100% content | No placeholder; bug bar | 4–6 mo |
| M7 | **Ports and release** | PC (Steam), Steam Deck, consoles (Switch 2, PS5, Xbox via porting partner), mobile last | Cert; 60 fps | 3–4 mo |

**Total: about 30–38 months** for a solo creator with AI help. The risk range is +50%.

## 2. What the demo must prove (risk retirement)
1. Combat feel at 60 fps with real telegraphs and working inputs (the round-4 feedback).
2. Spare, bind and execute by action, with authored payoffs visible inside an hour.
3. Confession that reads the real sin records.
4. Reputation shown through behaviour (Monteriggioni arcs).
5. Liturgical correctness that the user and a priest-reviewer accept.
6. A boss pipeline: one human, one beast, one demon.
7. The save system (20 slots), the menu with a live 3D scene, options.
8. That the content-authoring rate (records, triggers, dialogue) is sustainable. **Measure hours per named record** in the demo, then re-plan.

## 3. Scope risks and cuts (cut first → last)
| Order | Cut | Saves | Cost to vision |
|---|---|---|---|
| 1 | Mobile port | Months of UI/perf | Low |
| 2 | Optional region (Norcia lake) and 2 optional bosses | ~1.5 mo | Low |
| 3 | Full VO → key scenes only, text elsewhere | Large budget | Medium |
| 4 | Companion C1 (Corrado joining) → he helps once and leaves | Branch content | Medium |
| 5 | Act 4 and Act 7 merged (Trasimeno + gorge travel montage) | ~3 h content | Medium |
| 6 | Endings 9 and 10 folded into variants of 1 and 7 | Ending cinematics | Medium |
| **Never cut** | Mercy/execute by action; consequences; confession; liturgical accuracy; Bernardo's humanity; the Vigil finale | — | — |

## 4. What a solo creator + AI can realistically do
- **Feasible:** systems code (Godot GDScript agents), data authoring in JSON, greybox levels, MPFB characters with clothing kits, AI-assisted texture painting, a temp music sketch, a writing draft.
- **Needs humans or contractors:** final music (a composer for leitmotifs and live medieval instruments), chant recording (a schola), VO, animation polish (mocap or a contractor), console porting, **a theological/liturgical reviewer** (a priest or liturgical historian), and a medievalist for the Italian sources.
- **Content rate targets:** about 120 named records × (6 outcome lines + 3 triggers) ≈ 1,000 authored beats. At 10 per day, that is about 100 days of writing.

## 5. Handoffs to the godot team (not done here)
- `StoryState`: add `soul`, `reputation` (per-NPC axes, temperament, knows[]), `rumours` (channels, carriers), `triggers` (evaluated at level load), `restitutions`, `penances`.
- `ngplus_carry.json`: difficulty ids `pilgrim, wayfarer, penitent, martyr` (it currently has `normal`; rename or alias).
- `music.gd`: rename `rosary` → `shrine` and `boss_malacoda` → per-boss keys.
- Demo JS → Godot port: rewrite Count lines per 14 and `docs/story-revision-handoff.md` (1295 prologue).
- **Time, travel and weather:**
  - **Autoloads:** `GameClock` (with a pause stack: boss, cutscene, dialogue, menu, confession, death), `Calendar`, `Weather`, `WorldEvents` (countdown and knowledge ranges) and `Schedules`.
  - **Boss fights:** a lighting and weather snapshot is taken at the arena seal and restored on retry, and saving is locked during the fight.
  - **Rendering:** a sun/moon-driven sky, with baked 4-state lighting on the phone tier.
  - **Data files:** listed in 18 §10. This is the M1 vertical-slice scope for the demo (18 §9).

## Sources
Planning estimates are design judgements, not sourced figures.
