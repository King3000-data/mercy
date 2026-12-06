# MERCY — Music Credits

## Cue map (round 4, 2026-12-06)

The score follows Castlevania's model:
- **Exploration:** each zone has its own stage theme, with a strong melody and drive.
- **Fights and bosses:** cinematic themes, with a different theme for each boss.
- **Holy places:** luminous, reverent choir.

**Gregorian chant is reserved for three sacred moments only:**
- `adoramus`: the altar prayer that opens the prologue, and Father Anselm's blessing.
- `requiem`: Tomas's death.

**Church, wayside crosses, angel and Calvary** (`church`, `shrine`, `angel`, `dawn`) use serene, radiant choir with strings, harp and flutes. They are never dark.

**Code wiring:**
- Zone cues come from `meta.music` in `levels/act1.js`, with `world.js` as the fallback.
- The church interior uses `W3.BR.church.music` in `church.js`.
- Praying at a wayside cross or shrine (a checkpoint) cues `shrine`. It plays for at least 10 s and holds while the player stays within 6 m (`shrineMusT` in `game.js`).

`MUS.ALIAS` redirects the old cue names that other modules still request:

| Old name | Now plays |
|---|---|
| `ave` | `church` |
| `kyrie` | `resolve` |
| `valley` | `road` |
| `village` | `orchard` |
| `rosary` | `shrine` |
| `battle` | `legion` |
| `boss` / `boss2` | `boss_malacoda` |

**Cache busting:** every music and sfx URL carries `?v=<MUS.V>`, so browsers and the GitHub Pages CDN fetch new files after an update. **Bump `MUS.V` in `game.js` (and the `?v=` in `audio.js`) whenever a file changes.**

**Safari fallback:** every `.ogg` has an AAC `.m4a` twin. Browsers that cannot play Ogg Opus, such as older iOS Safari, use the twin.

**Processing applied to every file:**
- Silence trimmed at both ends.
- Two-pass EBU R128 normalisation to **-16 LUFS integrated**, true peak at or below -1 dBFS (`loudnorm=I=-16:TP=-1.5:LRA=11`, linear). Measured results: -15.6 to -16.5 LUFS for every cue.
- 3 s fade-out; 2 s fade-in on excerpts.
- Output: 48 kHz stereo, Opus 96 kbps `.ogg` plus AAC 128 kbps `.m4a`.
- The original downloads are kept outside the repo.

## Licences

**Kevin MacLeod pieces** come from incompetech.com (`https://incompetech.com/music/royalty-free/mp3-royaltyfree/<Title>.mp3`). They are **CC BY 4.0** (https://incompetech.com/music/royalty-free/licenses/).
- Each ISRC and instrument list was checked against incompetech's catalogue (`pieces.json`).
- Pieces whose catalogue entry lists synths, guitar or drum kit were rejected.
- Required attribution for each piece: "<Title>" Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0 License, http://creativecommons.org/licenses/by/4.0/

**Chant recordings:** licences were read from each Wikimedia Commons file page (wikitext) on 2026-12-06.

## Cue table

### Exploration stage themes

| Cue | Piece | Composer / performer | Instruments (catalogue) | Licence | Where it plays | Edit |
|---|---|---|---|---|---|---|
| `road` | *The Pyre* (ISRC USUAN1100846) | Kevin MacLeod | Cellos, violins, mandolin, percussion | CC BY 4.0 | The Burning Road (zone); also the legacy `valley` cue | Full piece, 3:49 |
| `lane` | *Darkling* (USUAN1700050) | Kevin MacLeod | Strings, flutes, clarinets, percussion; 140 bpm, "Driving" | CC BY 4.0 | Lane of the Smiths | Full piece, 2:46 |
| `orchard` | *Lord of the Land* (USUAN1400022) | Kevin MacLeod | Lute, flute, percussion | CC BY 4.0 | The Orchard Walk; also the legacy `village` cue | Full piece, 3:05 |
| `chapel` | *Wretched Destroyer* (USUAN1700041) | Kevin MacLeod | Pipe organ, strings, bassoons, English horn, percussion; 140 bpm | CC BY 4.0 | Square of St Lucy (the burning village square) | Full piece, 3:15 |
| `ridge` | *Moonlight Hall* (USUAN1200095) | Kevin MacLeod | Choir, strings, woodwinds, celesta, timpani; 136 bpm | CC BY 4.0 | The Gallows Ridge | Full piece, 3:14 |
| `hollow` | *Malicious* (USUAN1700045) | Kevin MacLeod | Strings, flutes, clarinets, percussion; 140 bpm | CC BY 4.0 | The Hollow of Tenebrae | Full piece, 3:41 |
| `gate` | *Serpentine Trek* (USUAN1100428) | Kevin MacLeod | Flutes, clarinets, violin, percussion | CC BY 4.0 | The Pyre Gate | Full piece, 1:44 |
| `tension` | *Halls of the Undead* (USUAN1100355) | Kevin MacLeod | Pipe organ, choir, brass, chimes, percussion | CC BY 4.0 | The Pyre of Malacoda (ring branch), before the boss rises | Cut 0:10–3:10 (round 3), renormalised to -16 LUFS |

### Holy places and angelic cues

| Cue | Piece | Composer / performer | Instruments (catalogue) | Licence | Where it plays | Edit |
|---|---|---|---|---|---|---|
| `church` | *For Originz* (USUAN1100700; "Bright, Calming, Mystical, Relaxed") | Kevin MacLeod | Strings, choir, soft percussion | CC BY 4.0 | Inside the church of St Lucy. Also the prologue from Mira's entrance (legacy `ave` cue), and the lull after the ambush in the chapel square (`AMB.music = "ave"`). | Full piece, 3:37 |
| `shrine` | *Ever Mindful* (USUAN1700033; "Relaxed, Bright, Calming") | Kevin MacLeod | Strings, choir, flutes, clarinets | CC BY 4.0 | Praying at a wayside cross or shrine (checkpoint); also the legacy `rosary` cue | Excerpt 0:00–3:37 of 26:39 |
| `angel` | *Frozen Star* (USUAN1100356; "Calming, Mystical, Relaxed, Uplifting") | Kevin MacLeod | Harp, choir, flutes, helicons | CC BY 4.0 | The angel's appearance (`story.js`) | Full piece, 3:38 |
| `dawn` | *Ever Mindful* (USUAN1700033), a later section | Kevin MacLeod | Strings, choir, flutes, clarinets | CC BY 4.0 | Calvary at dawn (zone), the cross at the finale, and the dawn scene in `story.js` | Excerpt 6:20–10:20 |

### Sacred chant moments

| Cue | Piece | Performer | Source | Licence | Where it plays | Edit |
|---|---|---|---|---|---|---|
| `adoramus` | *Vexilla Regis prodeunt*, Passiontide hymn (Venantius Fortunatus, 569; Gregorian melody) | Cistercian monks of Vyšší Brod Monastery | https://commons.wikimedia.org/wiki/File:Vexilla_Regis.ogg | CC BY 3.0 (`{{Youtube CC-BY}}`, from the monks' own channel; licence review by MGA73, 2023-02-02) | The prologue altar prayer, and Father Anselm's blessing (`church.js`) | Full piece, 3:33, renormalised to -16 LUFS |
| `requiem` | *De profundis*, Tract of the Requiem Mass (Gregorian) | Rick Dechance (Commons user Peirigill) | https://commons.wikimedia.org/wiki/File:De_profundis.ogg | CC BY-SA 3.0 (also GFDL and CC BY-SA 2.5/2.0/1.0, `{{self}}`). The derived file is CC BY-SA 3.0. | Tomas's death (`church.js`) | Full piece, 3:29, renormalised to -16 LUFS |

### Story moments

| Cue | Piece | Composer / performer | Instruments (catalogue) | Licence | Where it plays | Edit |
|---|---|---|---|---|---|---|
| `dread` | *Night Vigil* (USUAN1900047; "Mystical, Somber") | Kevin MacLeod | Choir, flute, cellos, basses | CC BY 4.0 | The phantom bell and the Legion's arrival in the church | Full piece, 4:39 |
| `memory` | *Lamentation* (USUAN1100607) | Kevin MacLeod | Solo harp | CC BY 4.0 | Mercy and memory scenes (flask, reliquary), boss-death scenes, and the player's death | Full piece, 3:11 |
| `resolve` | *Long Road Ahead B* (USUAN1100589) | Kevin MacLeod | Choir, strings, brass, percussion | CC BY 4.0 | Mira takes up Tomas's sword and heads for the door (legacy `kyrie` cue) | Full piece, 1:40 |
| `title` | *Agnus Dei X* (USUAN1100679) | Kevin MacLeod | Choir, pipe organ | CC BY 4.0 | Title screen | Round 3 file |

### Combat and boss cues

These cues are from round 3. Round 4 only added `?v=` cache busting and the `.m4a` twins.

| Cue | Piece | Composer | Licence | Where it plays | Edit (round 3) |
|---|---|---|---|---|---|
| `combat` | *Obliteration* (USUAN1700042) | Kevin MacLeod | CC BY 4.0 | Ordinary fights. The zone theme keeps playing underneath at 20 % and swells back afterwards. | Full piece, 2:29 |
| `ambush` | *Interloper* (USUAN1100401) | Kevin MacLeod | CC BY 4.0 | Ambush fights | Cut 0:30–4:00 |
| `legion` | *Final Count* (USUAN1100657) | Kevin MacLeod | CC BY 4.0 | The Legion fight in the church prologue (legacy `battle` cue) | Cut 0:00–3:22 |
| `boss_corrado` | *Clash Defiant* (USUAN1600003) | Kevin MacLeod | CC BY 4.0 | Boss: Corrado | Cut 0:00–3:30 |
| `boss_hound` | *Grim Idol* (USUAN1700043) | Kevin MacLeod | CC BY 4.0 | Boss: the Hound | Cut 0:00–3:42 |
| `boss_malacoda` | *Unholy Knight* (USUAN1700052) | Kevin MacLeod | CC BY 4.0 | Final boss: Malacoda (legacy `boss` and `boss2` cues) | Cut 0:00–2:01 |
| `victory` | *Long Road Ahead* (USUAN1100588) | Kevin MacLeod | CC BY 4.0 | After Malacoda falls, until Calvary | Section 1:28–2:26 |

## Removed or replaced in round 4

**Removed from the repo.** `MUS.ALIAS` redirects these names.

| Cue | Was | Reason |
|---|---|---|
| `valley` | *Crux fidelis*, Vyšší Brod | Chant is now reserved for sacred moments |
| `village` | *Improperia*, Membeth | Chant is now reserved for sacred moments |
| `ave` | *Salve Regina*, Petits Chanteurs de Passy | Replaced by the angelic `church` cue |
| `kyrie` | Kyrie 55, Rick Dechance, solo voice | Replaced by `resolve` |

**Overwritten under the same name:**

| Cue | Was | Now |
|---|---|---|
| `dread` | *Lamentation III*, Membeth (amateur solo voice) | *Night Vigil* |
| `memory` | *Alma Redemptoris Mater*, Rick Dechance | *Lamentation* |
| `angel` | *Veni Sancte Spiritus*, Membeth | *Frozen Star* |
| `dawn` | *Resurrexi*, Tudor Consort | *Ever Mindful* |

**Removed in round 3:** `battle`, `boss`, `boss2`, the old `combat`, the old `ambush` and `rosary` (see git history).

## Notes

- **Period fit.** The non-diegetic score is modern orchestral and choral writing, with no synths, electric instruments or drum kit. This is consistent with the brief's allowance for cinematic CC BY tracks outside sacred moments. The diegetic sacred moments use real Gregorian chant from before 1300. The soundtrack contains no Renaissance polyphony (Palestrina, Allegri or later).
- **Loops.** Each file ends with a 3 s fade-out, and the `<audio>` element loops it. There is a short breath at each loop point; these are not sample-accurate seamless loops.
