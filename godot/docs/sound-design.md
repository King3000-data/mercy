# MERCY — Sound design (Agent SOUND)

## 0. Integration quick-start (for GODOT / GODOT2)

**One line to add to `project.godot` [autoload]** (GODOT owns that file):

```
Sfx="*res://scripts/audio/sfx.gd"
```

Until then, `SfxManager.get_instance()` lazily creates the same node, so calls like the ones
below work either way (use `SfxManager.get_instance()` instead of `Sfx` if the autoload is absent).
Events are loaded automatically from `res://assets/audio/sfx/events/**/*.tres`. An unknown id
pushes one warning and returns `null`. It never crashes.

The manager creates its own buses: `SFX` (→Master), `World` (→SFX, with reverb), `Voice` (→World),
`UI` (→SFX) and `Ambience` (if `music.gd` hasn't created it). `music.gd`'s `Music` bus is ducked
automatically by big hits and by `Sfx.dialogue(true)`.

### Calls by gameplay moment

| Moment | Call |
|---|---|
| Footstep (anim event / stride timer) | `Sfx.footstep(ground, global_position, "walk"/"run"/"sneak", armour)` |
| Ground material | `SfxSurface.ground_at(get_world_3d(), global_position, [get_rid()])` (ray down) or `SfxSurface.material_of(collider)` → cobbles, earth, grass, wood, stone, ash, mud, water. Tag colliders with `set_meta("sfx_material","cobbles")` or group `sfx_cobbles` |
| Landing | `Sfx.land(ground, fall_speed_mps, global_position, armour)`. Light below 9 m/s, heavy below 15 m/s, critical at 15 m/s or more |
| Jump / roll | `Sfx.play("move.jump", {"position": p})` / `Sfx.play("move.roll", {"position": p, "material": ground})` |
| Cape / cloth flap | `Sfx.play("move.cloth", {"position": p})` |
| Sword draw / sheathe | `Sfx.play("sword.draw", {...})` / `"sword.sheathe"` |
| Swing | `Sfx.swing("light"/"medium"/"heavy"/"staff", p)` |
| Weapon hit | `Sfx.hit(weapon, target_material, intensity, p, hitstop_seconds)`. weapon: sword, club, axe, spear, claw, bolt (others fall back to sword). target: flesh, mail, gambeson, plate, shield, wood, stone, demon. intensity: light, heavy, critical, execute, parry |
| Target material of a character | `SfxSurface.material_of(node)` (meta `sfx_material` on the node or up to 3 parents; e.g. soldier = mail, bandit/zealot = gambeson, brute = flesh, demon/imp = demon). Armour jingle: `SfxSurface.armour_of(node)` (meta `sfx_armour`) |
| Parry / block | `Sfx.hit("sword", mat, "parry", p)` → `parry` (+ring tail) / `Sfx.play("block", ...)`, `"block.shield"` |
| Enemy bark | `Sfx.play("voice.alert"/"voice.attack"/"voice.hurt"/"voice.death"/"voice.yield", {"position": p, "material": enemy_type})`. enemy_type: zealot, brute, bandit, crossbow (soldier uses the base event) |
| Yield | `voice.yield` + `Sfx.play("item.weapon.drop", ...)` |
| Death fall | `Sfx.play("body.fall", ...)` (+ `move.armour.mail/plate` for armoured) |
| Crossbow | `crossbow.crank`, `crossbow.loose` (swing family), `bolt.flyby`, `hit.bolt` |
| Holy water | `holy.flask.throw`, `holy.flask.break` (auto-layers `holy.flame.ignite`), loop `holy.flame.loop` |
| Prayer | `sacred.prayer` on start, `sacred.prayer.end` |
| Demons | `demon.growl` (`material:"imp"` → pitched up), `demon.attack`, `demon.hurt`, `demon.death`, `demon.move`, loop `demon.breath`; Legion: `demon.legion` (one-shot), loop `demon.legion.loop`; hounds: `hound.bark`, `hound.growl` |
| Burning house | `var h = Sfx.play("env.fire.loop", {"position": p})` (keep the handle; `Sfx.stop(h)`); big: `env.fire.big`; `env.fire.snap`, `env.fire.flare`, `env.embers`, `env.collapse` |
| World | `env.door.open/close/big`, `env.latch`, `env.creak`, `env.bell.toll`, `env.bell.hand`, `env.crows`, `env.horse`, `env.dog.distant` |
| Ambience beds (2D) | `amb.wind`, `amb.insects`, `amb.church`, `amb.village`, `amb.forest`, `amb.crowd`, `amb.crowd.church` |
| Reverb space | `Sfx.set_space("church"/"street"/"road"/"forest"/"house"/"crypt")` on area enter (church = long dark tail; street = village) |
| UI | `ui.move`, `ui.confirm`, `ui.back`, `ui.save`, `ui.blip` (dialogue, optional) |
| Dialogue ducking | `Sfx.dialogue(true)` / `Sfx.dialogue(false)` |

Options for `play(id, opts)`: `position: Vector3` or `node: Node3D` (follows), `material`, `intensity`,
`volume_db`, `pitch`, `delay`, `hitstop` (tail layers wait for the freeze to end).

Loops return the player node. Stop it with `Sfx.stop(handle, fade)`, or `Sfx.stop_all("loop")`.

## 1. System
- `SfxEvent` (`scripts/audio/sfx_event.gd`): data Resource with pool (4–8 variations), pitch/volume
  jitter, no-immediate-repeat, routing, voice limit and steal policy, cooldown, priority, layers,
  intensity layers, tail layers, music duck.
- Id resolution, most specific first: `hit.sword.mail.heavy` → `hit.sword.mail` → material fallback
  (e.g. gambeson → flesh) → `hit.sword.heavy` → `hit.sword`.
- `SfxSurface` (`scripts/audio/sfx_surface.gd`): material lookup (meta → group → PhysicsMaterial
  name → node-name word) and fallbacks.
- `SfxManager` (`scripts/audio/sfx.gd`):
  - 48-voice global pool, plus a per-event limit.
  - 3D attenuation (inverse-square, `unit_size`/`max_distance`).
  - Ray occlusion: low-pass to 1.1 kHz and -7 dB, 8 rays per frame.
  - Reverb per space.
  - Hit-stop-synced tails.
  - Music ducking.
- `SfxAudit` (`scripts/audio/sfx_audit.gd`): the automated gate used by tests and the lab.

## 2. Loudness targets (integrated LUFS, BS.1770; ceiling -1 dBTP; tolerance ±1.5 LU)

| Category | Target | Content |
|---|---|---|
| combat | -17 | weapon impacts, parry, block |
| impact | -19 | body falls, landings, glass, collapse, intensity layers |
| creature | -19 | demons, hounds |
| voice | -20 | barks |
| ui | -21 | menu |
| env | -22 | doors, bells, world one-shots |
| swing | -23 | swings, draw/sheathe, crossbow mechanics, ring tails |
| sacred | -25 | prayer tones |
| foley | -26 | footsteps, armour, cloth, debris |
| loop | -27 | fire, flame pool, demon breath (spatial) |
| ambience | -31 | 2D beds |

All files are 48 kHz OGG Vorbis: mono for one-shots and spatial loops, stereo for ambience beds.

Build pipeline (not shipped): numpy/ffmpeg scripts. Each variation goes through layer, trim, filter,
loudness normalise and limit, then encode at Vorbis q5 (beds q4).

## 3. Testing
- `tests/test_sfx.gd` (run: `tests/run.sh -- --only=test_sfx`):
  - the bank loads and all core ids exist
  - every ground × gait resolves exactly, and every landing resolves
  - every target material × intensity resolves
  - unknown materials fall back
  - enemy-type barks resolve
  - structural audit passes: pools 4–8, files exist, layers resolve, size budgets
  - no immediate repeat
  - landing speed maps to the right intensity
  - voice limit holds
  - full decode audit passes: loudness within ±1.5 LU of target, peak below -0.5 dBFS
- Sound lab, `scenes/lab/sound_lab.tscn`:
  - pick any event, material/type, intensity and reverb space
  - set distance/angle around the listener and toggle an occluder wall
  - Space plays, A plays the event on every material, R repeats ×8 to hear the variation, F starts a fire loop
  - "Run audit" prints the per-category loudness table
  - `-- --audit` prints the table headless and quits

## 4. Sources
All sources are CC0 or CC BY. The full list is generated into `godot/CREDITS.md`:
- **Kenney:** Impact Sounds, RPG Audio.
- **OpenGameArt CC0 packs:** rubberduck, qubodup, Little Robot Sound Factory, haeldb (used under the CC0 option), and others.
- **CC BY:** holgib's crossbow sounds (CC BY 3.0 option).
- **Freesound:** HQ previews, CC0 only (116 sounds).
- **Carried over:** existing MERCY fire/creak/collapse/crow sounds.

Crowd beds are low-passed and pitched so no words are intelligible. The only intelligible voice is
Latin ("moriaris", zealots); Legion uses stacked whispered Latin. There is no chant outside `sacred.*`.
