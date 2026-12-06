# MERCY — Sound effects & ambience credits

All samples come from OpenGameArt.org. Licences were read from each page on 2026-12-06. Every file was downmixed to mono, resampled to 48 kHz and transcoded to Opus 56 kbps (.ogg). Any further edits are listed in the table. The samples are played by `game/v3/audio.js`, which decodes each file once and caps one-shot voices at 8 (5 on mobile).

| File | Source asset | Author | Source URL | Licence | Use / edits |
|---|---|---|---|---|---|
| `fire_loop.ogg` | Fireplace Sound loop (`fire.wav`) | pagdev | https://opengameart.org/content/fireplace-sound-loop | CC0 1.0 | Crackle bed, positional (gain and pan follow the nearby burning houses). Re-looped with a 3 s equal-power crossfade, loudnorm -20 LUFS. |
| `fire_roar.ogg` | Fire Loop | qubodup | https://opengameart.org/content/fire-loop | CC BY 3.0 | Low roar layered under the crackle when the player stands close to big fires. Attribution: "Fire Loop" by qubodup, CC BY 3.0. |
| `pops.ogg` | Fire Crackling (`fire-1.wav`) | antumdeluge | https://opengameart.org/content/fire-crackling | CC0 1.0 | Random pops, rate and volume scale with fire proximity. |
| `snap1..4.ogg` | 100 CC0 metal and wood SFX (`wood_cracking_01..04`) | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 1.0 | Snapping and splitting timber, random pitch. |
| `creak1.ogg` | Tree Creaking | antumdeluge | https://opengameart.org/content/tree-creaking | CC0 1.0 | Groaning beams near burning houses (pitched down, lowpassed), and the lead-in to a roof collapse. |
| `creak2.ogg` | 100 CC0 metal and wood SFX (`wood_squeak_01` + `_02`) | rubberduck | https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 1.0 | Two squeaks layered and pitched to 0.8×. |
| `collapse.ogg` | 35 wooden cracks/hits/destructions (`impactwood06`, `crack03`, `impactwood21`) + 100 CC0 metal and wood SFX (`wood_falling_01`, `wood_falling_05`, `wood_breaking_02`) | qubodup (pack from Independent nu ljudbank) + rubberduck | https://opengameart.org/content/35-wooden-crackshitsdestructions · https://opengameart.org/content/100-cc0-metal-and-wood-sfx | CC0 1.0 | Six samples staggered over 2 s into one roof-collapse crash, lowpass 7 kHz, limited. |
| `wind.ogg` | wind whoosh loop | sketchman3 | https://opengameart.org/content/wind-whoosh-loop | CC0 1.0 | Outdoor wind; gain and pitch follow the visual gusts (FX.gust). Stronger on the Gallows Ridge. |
| `crows.ogg` | Crows singing | ignasd | https://opengameart.org/content/crows-singing | CC0 1.0 | Occasional crows outdoors when no fight is on. |
| `bell.ogg` | Church Bell | qubodup | https://opengameart.org/content/church-bell | CC BY-SA 3.0 | A distant alarm bell (three strokes, lowpassed) from a neighbouring village. Attribution: "Church Bell" by qubodup, CC BY-SA 3.0. The derived file is CC BY-SA 3.0. |
| `crickets.ogg` | Crickets | dklon | https://opengameart.org/content/crickets | CC BY 3.0 | Night insects in the open countryside (orchard, ridge, hollow, gate). +20 dB, limited. Attribution: "Crickets" by dklon, CC BY 3.0. |

The church reverb is not a sample. It is an impulse response generated at runtime: 2.6 s of darkening noise decay plus four early reflections, played through a ConvolverNode.

**Round 4 audit (2026-12-06):**

- Each OpenGameArt page above was fetched again and its licence field was re-read. All entries match the table:

  | Asset | Uploader | Licence |
  |---|---|---|
  | fireplace-sound-loop | pagdev | CC0 |
  | fire-loop | qubodup | CC BY 3.0 |
  | fire-crackling | antumdeluge | CC0 |
  | 100-cc0-metal-and-wood-sfx | rubberduck | CC0 |
  | tree-creaking | antumdeluge | CC0 |
  | 35-wooden-crackshitsdestructions | qubodup | CC0 |
  | wind-whoosh-loop | sketchman3 | CC0 |
  | crows-singing | ignasd | CC0 |
  | church-bell | qubodup | CC BY-SA 3.0 |
  | crickets | dklon | CC BY 3.0 |

- Every `.ogg` now has an AAC `.m4a` twin (96 kbps) for browsers without Ogg Opus, such as older iOS Safari.
- Sample URLs carry `?v=` cache busting (`audio.js`).
