# ENV READY: Monteriggioni 1300 + texture packs (for GODOT2 / first playable)

Status on 2026-12-06, from Agent ENVIRONMENT.

## Use now
- **Scene:** `res://scenes/env_test/monteriggioni_1300.tscn`. Instance it or run it directly.
  - It builds itself in `_ready()` from `res://assets/environment/monteriggioni_1300_layout.json`.
  - It loads in about 2–3 s on this laptop and prints no errors.
- **Performance:** 60 fps (vsync cap) at 1600×900 on Intel Iris Xe, Forward+. That is 213–466 draw calls and 0.54–1.07 M primitives.
- **Collision:** built at runtime.
  - Terrain: trimesh.
  - Houses, church and gates: trimesh, so doorways, the church interior and the gate passages are walkable.
  - Walls, towers and terrace walls: boxes.
  - Gardens: no collision.
  - Everything is on layer 1.
- **Gameplay strip:** `MainLane` (Path3D) follows Via Primo Maggio for 272 m, from outside Porta Franca/Romea (east, start) through the piazza by Santa Maria Assunta to outside Porta Fiorentina (west, end). It has 137 points, one every 2 m, on the ground.
  - `scenes/env_test/test_monteriggioni_collision.tscn` checks it: ground under every point, no obstruction at 0.5 m or 1.3 m along the whole lane, steepest step 0.57 m per 2 m. **It passes (exit 0).**
- **Spawns:** `PlayerSpawn_PortaFranca` and `PlayerSpawn_Piazza` (Marker3D, group `player_spawn`).
- **Collectibles:** `HistoryCollectibles/*`, 10 Marker3D nodes in group `history_collectible`. Metadata: `id`, `title`, `status` (S sourced / U interpretation), `where`.
- **Exports on the root node:**
  - `add_lighting`: turn it off if the game has its own WorldEnvironment and sun.
  - `build_collision`
  - `build_vegetation`
  - `build_backdrop`
- **Texture packs:** `res://assets/textures/<pack>/<surface>/<surface>.tres`. These are ORMMaterial3D, with a `_triplanar` variant for stone, brick, plaster, ground and wood. All are imported, CC0 and credited.
  - Preview: `scenes/env_test/texture_packs.tscn`.

## Known limits (being improved next)
- **Lighting:** the scene uses its own simple sky and sun. Plug in the game's gothic grade and rim shader by setting `add_lighting = false`.
- **Runtime build:** this is a test harness. Bake it to a static scene once the layout is frozen; this is what consoles and phones will need.
- **Asset quality:**
  - Houses are blockout-plus level: correct masses, openings and materials, without fine carving.
  - Olive cards read a little large and pale.
  - The night and burnt look needs brighter fire light (the scenes-too-dark rule).
- **Church interior:** fixed furnishings follow doc 13. Movable sacred props are `SACRED_*` marker nodes inside the church GLB, waiting for the props owner.
- Shots: `godot/docs/shots/env_monteriggioni_*.png`. More detail: `godot/docs/art-pipeline-env.md`, `godot/docs/village-research.md`.
