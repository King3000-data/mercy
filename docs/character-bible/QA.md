# Character Bible — QA and handoff

## Status

Reference-only **draft**, not a claim that the complete request is finished. `README.md` and `coverage.json` enumerate the actual files, shared-only coverage and missing dedicated sheets. No game code or installed art was changed. No commit was made.

Images are AI-generated via Codex CLI using the already signed-in ChatGPT account, then edited with PIL for serif headings, readable captions, palette swatches and a construction crop. Each delivered JPG is checked for successful decode and the requested approximately 3 MB ceiling. Original generations remain in the user's Codex generated-images storage; rejected versions and prompts remain in the scratch workspace, not in game assets.

## Rejections and repairs observed

| Job | Fault | Outcome |
|---|---|---|
| Elias details/equipment first copies | Portrait input path had a trailing carriage return; reference failed to load | No-reference copies excluded; regenerated with valid LF path list |
| Anselm expressions | Whole bodies instead of face close-ups | Head-only style block; replaced |
| Corrado expressions | Whole bodies instead of face close-ups; reference-path failures on retries | Replaced with actual head close-ups |
| Faction bandits | Shared SAME PERSON wording cloned different units | Multi-character style block; replaced |
| Elias combined shields | Produced a turnaround instead of requested action/construction layout | Retained as shield turnaround only; separate buckler and heater jobs added |
| Elias weapons | Held-weapon lineup, not dynamic attacks | Retained as weapon/prop lineup; separate combat sheet added |
| Elias buckler first action sheet | Only one figure in gambeson; bash became sword cut | Replaced; useful bottom construction strip cropped separately |
| Elias heater first sheet | Cloak covered mail/surcoat; missing visible carry routing | Replaced with no-cloak kit; full cushion/guige attachment still unresolved |
| Fra Matteo first chart | Anachronistic confessional grille/booth | Replaced with open-stool confession |
| Mira first turnaround | Adult-length body despite nine-year-old specification | Regenerated with shorter child proportions; other sheets still require age consistency |
| Dragon first concept | Excess horns | Regenerated with explicit 2+2+2+1+1+1+1 horn distribution; second image is a draft legacy/unassigned concept |
| Secondary villager lineups | Unreliable one-to-one identity count; duplicated/ambiguous figures and inconsistent costumes | Excluded from delivery; individual secondary charts used instead |
| Militia first group | Diagonal Siena stripes and modern-looking papal colours | Replaced with white-over-black balzana and plain proposed papal kit |
| Whisperers first concept | Invented a different young Elias face and irrelevant model-sheet panels | Regenerated with approved Elias portrait input and only two wall-shadow panels |
| Combat and military-order jobs | Generator sometimes refused benign fictional weapon poses as instructional | No paid workaround; later attempts produced art; failures are not counted as sheets |

Several early retry counters/logs were reset during CLI-path and prompt debugging. Therefore current `.tries` files are **not a trustworthy total-attempt audit**, and compliance with the requested maximum of three attempts per sheet cannot be certified retrospectively. The visible run exceeded three calls for some jobs; this is a process defect, not a quota event.

## Not approved despite inclusion as a draft

- Elias and Mira read older than their canonical 16 and 9; Mira's first turnaround was rejected and replaced with shorter child proportions. The other Mira sheets still read older and continuity needs repair. Do not change their ages to fit these images.
- Siena militia and the papal guard were regenerated: the new balzana is horizontally white over black, and the papal guard no longer has a modern-looking blue/yellow livery. The plain replacement kit is still a proposal, not evidence of a documented papal uniform.
- Creature overview silhouettes drift from the individual sheets (notably Mammon). Individual sheets take precedence; the overview is composition/scale ideation, not the modelling reference. The Lying Spirit's ancient-soldier armour has not been checked against the battle-of-217-BC context.
- Secondary designs have no approved portrait and use proposed ages/builds/colours. Per-character descriptions do not establish new canon.
- Faction, angel, paired-NPC and creature group sheets are not a substitute for each entity's dedicated turnaround, poses, expressions and details. The coverage matrix marks those missing.
- Wide grids sometimes omit a requested pose or fine construction feature. Captions describe intended categories, not proof that every requested gesture is exact. Inspect visually before modelling.
- Small hands cannot establish five distinct fingers everywhere. Some mail mittens, straps, helmet silhouettes and weapon grips require closer repair.
- I.33 is a relevant comparison, but Royal Armouries' current exhibition describes research pointing to around 1330. This does not by itself prove exact Tuscan practice in 1300.
- Sacred vestments, crosses, angel imagery and demonic silhouettes need a specialist pass; no historical/theological certification is claimed.

## Scope boundaries

No Count Dracula analogue is introduced. Ruggero is flagged legacy, because Bernardo is the current antagonist. Folklore-only stories (witches, werewolf, lamia, basilisk, Sibyl, Befana) are not fabricated as real enemies. The accused human NPCs remain human. Whisperers must remain unseen except for Elias's altered shadow. Natural animals are distinct from possessed animals.

## Verified delivery snapshot

- 120 unique JPGs in 84 image folders; 84,013,330 image bytes total. Largest image: 906,846 bytes, below the approximately 3 MB ceiling.
- 120 roster records: 115 have individual or shared draft imagery. The five without imagery are four backstory-only deceased people whose on-screen depiction is not established, plus Malacoda, explicitly cut by current design/theology docs.
- Six portrait-anchored characters have all four dedicated draft files: Elias, Mira, Tomas, Anselm, Corrado and the Remnant spearman. Elias has 12 files including equipment, weapons, moral states, combat, buckler, heater and grip-construction studies.
- Other records mostly use combined charts or shared group sheets; their missing dedicated-sheet statuses remain in `coverage.json`. Anonymous ensembles are represented by proposed base designs, not an invented count of named people.
- All 120 images decoded successfully; all README local links resolved; all 120 SHA-256 image hashes were distinct. `verification.json` and `provenance.json` contain the machine-checked results and source paths.
- Generation queue completed and exited. No quota/rate-limit marker was encountered; no purchase was made. Prompt metadata is explicitly the latest job prompt and may differ from an earlier accepted generation after revisions.

## Remaining work

1. Resolve the portrait/story-age conflict without losing identity.
2. Finish every missing dedicated sheet in `coverage.json`, especially per-creature five-view turnaround, attack poses and measured Elias-scale reference; split shared characters into individual folders/charts.
3. Repair the flagged equipment, livery and construction details; verify native-size hands/face crops and continuity across sheets.
4. Replace illustrative lineups with measured model-scale lineups once heights are approved.
5. Obtain Jared's approval, then promote selected sheets from draft to production reference. Until then, written corrections override visual errors.

Scratch tooling and logs: `C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/`.
