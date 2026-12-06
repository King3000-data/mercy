# MERCY

Reference copy of the MERCY game files: a 2D Catholic action-adventure set on the road to Rome in the Jubilee year 1300. Snapshot taken 6 Dec 2026 from the Claude artifacts listed below. The artifacts stay the live source; this repo is for reference by Jared and Hermes Agent.

## Layout

| Path | What it is | Source artifact |
| --- | --- | --- |
| `game/index.html` | Mercy: The Burning Valley, the playable browser vertical slice | https://claude.ai/artifact/BnYKGUZ5yxERGmRqckrCq7 |
| `characters/elias/model-viewer.html` | Elias Model Viewer (the character model to improve next) | https://claude.ai/artifact/RhztSfUd27hsAXxeJfh4d6 |
| `characters/elias/look-test.html` | MERCY 3D Look-Test (toon-shaded Elias in the church) | https://claude.ai/artifact/4PwqbGjuWw3exDrLSroUcg |
| `characters/codex.html` | MERCY Character Codex | https://claude.ai/artifact/QPmPjM5toDEALfkFXYWPwn |
| `docs/full-game-plan.md` | MERCY — Full Game Plan (story, systems, art pipeline, roadmap) | https://claude.ai/artifact/B6mUWBSm1NVL8boEdbHPKv |
| `docs/character-turnaround-briefs.md` | Character turnaround briefs for the 3D artist | https://claude.ai/artifact/U24UmapfuhV4RaxaBRxW5Y |

Each HTML file is self-contained: open it in a browser to run it. The docs are Markdown exports of Claude Docs.

## Not included yet

- The Godot 4.7.2 starter project (`mercy-godot`) mentioned in the game plan. Add it under `godot/` when it is available.

## Updating

When an artifact changes, re-export it over the matching file and commit. Keep paths stable so links from other tools keep working.
