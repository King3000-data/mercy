# 10 — Audio and Art Direction

## 1. Music principles
1. **Melodic gothic for combat and exploration:** viella, lute, psaltery, hurdy-gurdy, recorder, shawm and frame drum, over a modern string section and low brass. Medieval modes (Dorian, Phrygian, Mixolydian) with modern harmony underneath.
2. **Chant only at sacred moments.** Chant is never used as battle music and never remixed with drums. Approved chant cues are listed below. A chant fragment can appear *broken* only to show demonic wrongness (the Ciuto boss), never as parody.
3. **Silence is a cue.** No music plays over a death. The noonday devil fight is almost silent.
4. **Leitmotifs:** Elias (rising fourth), Mira (a lullaby in Dorian), Bernardo (a lament that grows from the Act 9 duel to the finale), the Road (a walking 6/8), and Grace (an open fifth on organ or voices with no text, used at shrines).

### Godot music map (existing keys in `music.gd`) → design
| Key | Design cue |
|---|---|
| `battle` (legion) | Rename the asset: `battle_remnant` (melodic); the Legion boss gets its own `boss_legion` |
| `boss` (boss_malacoda) | **Retire "malacoda"** (01 §2). Per-boss themes below |
| `ave` (church) | Church ambience. A sung Ave only at the prologue vigil (Ave without *Sancta Maria*) |
| `valley` (road) | Act 1 road theme |
| `village` (orchard) | Monteriggioni hub |
| `rosary` (shrine) | **Rename `shrine`** (no rosary in 1300; 13 §6) |

### Per act
| Act | Exploration | Hub | Chant moments (sacred only) |
|---|---|---|---|
| P | Silence and candle crackle → `vigil` (viola, recorder) | — | *Te lucis ante terminum* (Compline); the *Exsurgat* spoken; the *Proficiscere* spoken |
| 1 | `burning_valley` (shawm, drums, low strings) | `valcorvo` (lute, psaltery) | *In paradisum* (absolution and burial; ad libitum, if the abbey stands) |
| 2 | `siena_streets` (lute, frame drum, quicker) | `scala` (organetto) | Sunday Mass Introit *Oculi mei* (Lent III) at the cathedral door |
| 3 | `chiana_marsh` (drone, recorder) | `le_celle` (hurdy-gurdy) | Bartolo's absolution (spoken); *Salve Regina* at Compline |
| 4 | `trasimeno` (harp, low choir hum) | `armeni` (Armenian sharakan-style melody, *verify* use) | — |
| 5 | `assisi` (recorder, viella) | `subasio` | Annunciation: *Ave Maria* offertory (Gregorian) |
| 6 | `tobit_road` (warm strings, 6/8) | `monteluco` | Passion Sunday: *Vexilla Regis* |
| 7 | `gorge` (falls, drums, silence) | `narni` | — |
| 8 | `farfa_siege` (brass, drums) | `farfa` | Monks' Vespers |
| 9 | `palestrina` (Bernardo lament) | `tivoli` | Palm Sunday: *Gloria, laus et honor* |
| 10 | Near silence; wind; Mira's lullaby on a single voice | — | *Miserere* psalm tone (the Accuser) |
| 11 | `roma` (crowd, bells, full ensemble) | `santo_spirito` | Holy Thursday: Gloria then bells stop; *Pange lingua* |
| 12 | `vigil_fight` (Bernardo theme, full) | — | *Lumen Christi*, the *Exsultet*, the Litany, the Gloria with all bells |
| Epilogue | `home` | — | Easter: *Victimae paschali laudes*; *Haec dies* |

### Bosses
Themes as in 06: `boss_legion`, `boss_corrado`, `boss_hound`, `boss_baldo`, `boss_ciuto`, `boss_lying`, `boss_mammon`, `boss_asmodeus`, `boss_noonday`, `boss_berenguer`, `boss_bernardo_I`, `boss_accuser`, `boss_ugolino`, `boss_bernardo_II`.

### Sound
- **Bells:** every church has its own bell pitch. Bells silent only from the Gloria of Holy Thursday to the Gloria of the Vigil, when wooden clappers (*crotalus*) are heard instead.
- **Foley:** mail rustle; wool; stone footsteps that change with surface; the lever-spin of crossbows as an audible tell.
- **Voice:** Italian-accented English or full Italian VO option. Latin in prayer is always Latin, pronounced the Italian way (ecclesiastical).

## 2. Art direction
- **Style:** gothic painted realism. Lighting reads like a Sienese panel at night: deep umbers, candle gold, lapis only on sacred images.
- **Rules (from the user):**
  - Gold only on holy things.
  - No glowing eyes on humans (eyeshine on animals comes from reflected light only).
  - Elias wears mail, gambeson and kettle hat.
  - Adults 7–7.5 heads tall; Mira about 5.5.
  - Crucifixes (13 §2.7): **painted crosses** use the older 4-nail type (Giunta Pisano, Cimabue's Arezzo cross); **carved corpora** use 3 nails, right foot over left. *Christus patiens*, no crown of thorns, side wound on the right, titulus *HIC EST IHESVS NAZARENVS REX IVDEORVM*. The Cimabue-type painted cross keeps 4 nails.
  - No pews, no altar tabernacle.
- **Pipeline:** Godot 4.7, Blender + MPFB for characters, painted textures; 2.5D lanes. 60 fps on all platforms (LODs, baked lighting where possible).

### Palettes by region
| Region | Palette | Light | Reference |
|---|---|---|---|
| Montagnola / Monteriggioni | Ochre stone, burnt umber, smoke grey, ember orange | Fire at night; pale March dawn | Monteriggioni; Ambrogio Lorenzetti's countryside (1338–39; later, used as reference only) |
| Siena | Burnt sienna, black-and-white *balzana*, terracotta | Narrow streets, shafts of light | Siena cathedral striping; Palazzo Pubblico (begun 1297) under construction [S] |
| Chiana / Cortona | Grey-green marsh, olive, damp ochre | Fog, low sun | — |
| Trasimeno / Perugia | Silver water, slate, rose stone | Fog then bright | Fontana Maggiore |
| Assisi | Pink-white Subasio stone, lapis and gold inside the basilica | Clear spring light | Upper Church frescoes |
| Spoleto valley | Olive-silver, warm green | Soft | Ponte delle Torri |
| Valnerina | Wet black rock, white water | Harsh noon | Marmore falls |
| Sabina / Farfa | Brown-gold fields, abbey grey | Siege smoke | — |
| Palestrina | **Salt-white** on charred stone | Flat overcast | — |
| Campagna | Night blue, aqueduct black | Moon | — |
| Rome | Brick red, travertine, crowds of colour; gold and porphyry at the basilicas | Torchlight; Holy Saturday morning sun | Old St Peter's (reconstructions), the Lateran |

### UI art
Illuminated-manuscript margins (13th-c. Italian), uncial headings, ink-and-vermilion. No modern iconography. The codex is Elias's journal.

## Sources
- Gregorian chant propers: Graduale Romanum / gregobase.selapa.net (for cue choice).
- Palazzo Pubblico begun 1297: Wikipedia.
- Ambrogio Lorenzetti, *Allegory of Good and Bad Government* (1338–39): Wikipedia.
- Crotalus (Holy Week wooden clapper): Catholic Encyclopedia "Crotalus".
