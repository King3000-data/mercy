# 16 — Menus, Saves and New Game+

## 1. Title menu
- **A live 3D scene behind the menu,** not a static image. It changes with the furthest progress on the profile:
  - New profile: the nave of Santa Maria Assunta at night, one lamp burning before the aumbry, snow-light through the windows (March), the veil before the sanctuary.
  - After Act 1: the burning valley at dawn, seen from the walls of Monteriggioni.
  - After any ending: Rome at Easter morning from the Gianicolo; bells far off.
  - The camera drifts slowly. No characters pose for it.
- **Items:** Continue (the latest save on the last slot) · New Pilgrimage · Load · New Game+ (after one ending) · Options · Codex (profile-wide: endings seen, bestiary, NG+ memories) · Credits · Quit.
- **Music:** `menu`, the Grace motif on organ and viola. No chant.

## 2. Save system
| Feature | Spec |
|---|---|
| Slots | **20 slots**. Each slot is one pilgrimage (one playthrough) |
| Per slot | 1 rolling **autosave** + up to **10 manual saves** (more can be made by overwriting) |
| Autosave triggers | Shrine rest; act start; before each boss; after major story choices (after the consequence is recorded, so it can't be "scummed" past); quit |
| Manual save | At any shrine (Pilgrim/Wayfarer also anywhere outside combat). Martyr's Road: shrines only |
| Checkpoints | **Shrines and wayside crosses** (rest, level, travel, save). Death returns to the last checkpoint or the pre-boss autosave |
| **Slot card metadata** | Chapter (act name), location, **1300 date** ("Friday, 11 March 1300"), playtime, difficulty, NG+ tier, a **soul-and-world summary in words** ("In grace · Monteriggioni grateful, wary · Mira: taken"), thumbnail (screenshot at save) |
| No consequence-free resets | Manual saves exist (for life and bugs), but saving is disabled for 10 s after a recorded moral act, and the autosave records it at once. Loading an older save is allowed. The game doesn't punish that, but it won't create save points *inside* a moral choice. **The only full reset of the world is NG+** |
| Backends | `godot/scripts/save/save_backend.gd` (local, Steam Cloud, console). State: `SaveSystem.state.story` holds StoryState, soul and reputation (09, 17) |

## 3. Options
| Tab | Contents |
|---|---|
| Game | Difficulty (08; Penitent locked once chosen); assists; subtitles; Latin translation toggle; HUD elements; tutorial hints |
| Controls | Full remap: pad/KB/touch; hold vs toggle; sensitivity; vibration; one-handed preset |
| Video | Resolution, display mode, V-sync, FPS cap (60 target; 30 option on handheld only if needed), render scale, shadows, AO, volumetrics, texture quality, motion blur off by default, brightness/gamma calibration (candlelight test screen), HDR |
| Audio | Master, music, chant, voice, SFX, ambience; dynamic range; mono; VO language; subtitles language |
| Accessibility | 08 §3 |
| Language | 08 §3 |

## 4. New Game+
- Unlocked after any ending. Choose a **slot** (new or overwrite) and a **difficulty** (any, including higher).
- Carry and reset: 03 §7. Tiers: 08 §4.
- The NG+ prologue card adds: "*Another road. The same Lent.*"
- `endings_seen` and codex memories are **profile-wide**, marked "From another road".

## Sources
Design specification; `godot/scripts/save/save_backend.gd` and `godot/data/ngplus_carry.json` (read-only reference).
