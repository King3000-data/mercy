# MERCY — level authoring

A level is a plain data object in `game/v3/levels/<id>.js`. It registers itself in `window.LEVELS[id]`. The level that gets built is `window.LEVEL`: `?level=<id>` picks one, and `act1` is the default. Load each level file in `game/v3.html` **before** `world.js`.

Act I (`levels/act1.js`) is the reference. Copy it and change the data.

## The model in one paragraph

Elias moves along a 1D line (`br` = branch id, `s` = metres along it) in a real 3D world. `lat` is a small sideways offset; +lat is toward the camera, which is ↓ on screen. Branches are joined end-to-start by **links**. A branch whose end splits in two has a **fork**. The player keeps walking to take the main way, or holds ↓ (side 1) / ↑ (side -1) in the last 16 m to take the side way. There is no button, prompt or menu for this. Turning back from either way and walking on returns you the way you came. Every branch must lead somewhere, so a side way has to rejoin (link its end to a later branch).

## Fields

| field | what it does | read by |
|---|---|---|
| `id`, `title` | level id, act card title | – |
| `seed` | random seed for scatter / dressing; same seed gives the same level | world.js |
| `start` | `{br, s, name}`: first checkpoint / spawn point | game.js |
| `branches[]` | `{id, pts:[[x,z,y],…], r?, raw?, loop?, meta:{name, music, paved}}` | world.js |
| `links[]` | `[a, b]`: the end of `a` joins the start of `b` (`[x, x]` on a `loop` branch closes it) | world.js |
| `forks[]` | `{br, alt, side}`: at the end of `br`, `alt` is the side way. `side: 1` = hold ↓, `-1` = hold ↑ | world.js / game.js |
| `spawns` | `{branch: {kind: [s, …]}}`. Kinds are registered by game.js `KIND` / enemies.js | game.js `populate` |
| `pickups` | `{branch: {ave|flask|bread|pater: [s, …]}}` | game.js |
| `beads[]` | `{br, s, id, lat?, y?}`: one rosary bead per side way (the reward) | game.js |
| `shrines[]` | `{br, s, name}`: wayside crosses = **checkpoints** (refill flasks, wake here after death). `s` may be `"55%"` | game.js |
| `npcs[]` | `{key, h, br, s, lat, f, kneel?, anim?}`: ambient people (vchar cast keys) | game.js |
| `ambush` | `{br, trig:[a,b], a, b, waves:[[[kind, s],…],…], reward[], checkpoint, music, musicUntil}`: an arena lock fought in waves | game.js |
| `boss` | `{br, kind, ahead}`: entering `br` starts the boss, `ahead` m in front of the player | game.js |
| `finale` | `{br, fromEnd}`: end-of-level trigger (`fromEnd` m before the end of `br`) | game.js |
| `props` | `{trees, scatter}`: density multipliers for the generic vegetation / rock passes (1 = as authored) | world.js |
| `dresser` | name of a hand-placed set-dressing function in `W3.dressers` (houses, churches, the pyre) | world.js |

### Branch rules

- **Points** are `[x, z, y]` in metres. Corners are rounded with radius `r` (default 6, capped at 45 % of each segment). Branches are resampled every 0.25 m.
- `meta.name` is the area title card shown on entry. `meta.music` is the music zone cue (`MUS` names). `meta.paved: 1` gives cobbles (village, 2.4 m half-width); otherwise the path is packed earth (2.0 m half-width). Those are the only two road widths, so do not invent per-branch widths.
- Terrain is flattened under every path automatically (inverse-distance blend to the path height, about 4.6 m falloff).
- Where strips overlap at a fork they stack: paved, then main earth, then side way, a few mm apart. This keeps junctions free of z-fighting.
- A side way should run **behind** the main way (away from the camera) when you can manage it. A way that turns toward the camera is harder to read.
- Keep 18 m clear on the camera side of every path (the camera sits about 15.5 m out on the path normal). `W3.free(x, z, rad, h)` checks this, and every scattered prop must pass it. Elias walks a line and has no collision with props, so **nothing may stand on a path strip**.

### Fork rules (what the player sees)

- world.js builds each fork automatically: a signpost with two arms pointing down each way and a lamp, 9 m before the split, plus a lantern on a post at the mouth of the side way, on its far side.
- Give each side distinct scenery, enemies and music (`meta.music`), plus **one reward** (a bead).
- Both ways must rejoin: link both ends to the same next branch.

## Shared mercy / execute interface (humans)

When a human foe (`e.human`) is beaten, `killFoe` puts him in `e.st = "yield"`. He kneels, defenceless, and stays until the player acts. `game/v3/mercy.js` resolves it:

- **Mercy:** hold pray (`I.pry`: keyboard, pad or touch hold) within 2.4 m for 0.8 s. This calls `e.onSpare(G)` if defined; otherwise he stays kneeling in prayer (`"repent"`). If the player walks away (over 24 m for 2.5 s, or the man drops out of the active range), it also counts as mercy, with `how = "walked"`.
- **Execute:** a *fresh* heavy blow, thrust or plunge that touches a yielding man. A chained third combo hit never executes. This runs the cut-away: letterbox, close camera cut, white flash, one heavy sound, no HUD and no blood. Then it calls `e.onExecute(G)` if defined, otherwise he falls (`Death01`) and lies still.
- **Karma:** `SAVE "karma" = {mercy, exec}` and `SAVE "karmaLog"` (the last 200 events). `window.KARMA = {mercy(e, how), exec(e, how), get()}`. The HUD shows only a toast ("Mercy shown" / "A life taken").
- Per-personality reactions (`e.personality`, `e.onYield`, `e.onSpare`, `e.onExecute`) belong to enemies.js.

## Sword gating

`E.hasSword` (also `V3API.hasSword`, `V3DBG.sword(v)`) is false during the prologue until Tomas's "Take it". church.js sets `CHURCH.flags.sword`, and the core then saves the flag `sword`. A game that starts after the prologue (save flag `prologueDone` / `sword`, `?noprologue`, or no church) always has the sword.

- **Before the sword:** Elias carries the pilgrim staff. Attack is a staff shove that pushes and never wounds. No scabbard, no cloth cross.
- **After the sword:** sword, scabbard, and the red cloth cross on the right shoulder of the grey mantle. The scallop badge is always worn.

## Testing a level (browser console)

```js
V3DBG.start(); V3DBG.skip(); V3DBG.god();          // start, close dialogue, invulnerable
V3DBG.tp("road", 140);                              // teleport (branch, metres)
V3DBG.run(2, {r: 1, d: 1});                         // simulate 2 s holding → and ↓ (fork test)
V3DBG.die();                                        // death: no slide, fade, wake at checkpoint
V3DBG.sword(0);                                     // back to the staff
ENEMIES.dbg.show("bandit", 1.6); ENEMIES.dbg.yieldNow(e);
V3DBG.run(1, {pry: 1});                             // spare
V3DBG.run(.02, {hvy: 1});                           // execute
KARMA.get();
```

Screenshots: render with `V3DBG.run(.02)`, then copy the WebGL canvas to a 2D canvas, call `toDataURL("image/png")` and save it as `.png` in `game/shots/`.
