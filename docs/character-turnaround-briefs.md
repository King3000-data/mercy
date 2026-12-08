# MERCY character turnaround briefs

Dec 5, 2026 · @Jared

## How to use these briefs

> **Story revision (Dec 2026):** the game opens with a **1295 prologue** (Elias 16, Mira ~6) and jumps **five years** to Lent 1300 (Elias ~21 and bearded, Mira ~11). Count Ruggero returns as **of Castelselva** (no raven, no sorcery). Where this brief disagrees with `docs/design/timeline.md`, 02 or the character-bible canon notes, **those win**. Sections below are corrected where marked.

These briefs are for the 3D character artist on MERCY, a side-view Catholic action-adventure set on the road to Rome in the Jubilee year 1300. Characters are modelled and animated in 3D, then rendered in Godot 4 with a toon shader so they read as hand-painted 2D against painted backgrounds. The visual target is the look of *Castlevania: Belmont's Curse*. Match the method and the level of finish, but every design here is original. Do not borrow costume details, faces or weapons from that game.

**Deliverables for each character**

1. A turnaround sheet: front, three-quarter front, side, three-quarter back and back, in a neutral A-pose, flat colour, on one page.
2. Expression sheet (heroes and named cast only): neutral, determined, grief, fear, praying, small smile.
3. The model as glTF 2.0 (.glb): +Y up, facing +Z in Godot (Blender's -Y forward), feet at the origin, real-world scale in metres.
4. Rig and animation clips named as in the Godot project README (idle, run, jump, double\_jump, fall, land, roll, attack\_1 to attack\_3, hurt, kneel, pray). Animate at full frame rate, fluid and weighty (see Detail, form and motion below).

**Technical budget**

|  | Heroes | Named cast | Enemies |
| --- | --- | --- | --- |
| Triangles | 60k to 90k in game, from a high-poly sculpt | 35k to 55k | 15k to 35k |
| Texture | 4096 hand-painted colour map plus a normal map baked from the sculpt | 1024 to 2048 | 1024 |
| Bones | full body, fingers, face (jaw, brows, lids) | body, simple fingers, jaw | body only |
| Physics chains | cloak, hair, accessory | one flowing element | as needed |

**Rules for every character**

- Proportions are about 7 to 7.5 heads tall for adults, long-limbed, never chibi. Mira is a child: about 5 heads at 6 (1295) and about 6 heads at 11 (1300).
- Read the silhouette first. Each character must be recognisable as a solid black shape from the side, because that is how the player sees them.
- Paint flat colour with large painted value shapes in the texture (folds, wear, a little brush grain). Do not bake lighting or ambient occlusion; the toon shader adds the light bands, the rim light and the ink line.
- Keep the normals clean and smooth across seams so the ink outline does not break. Name eye and small-decal meshes `*_noink` so they skip the outline.
- Each hero has one signature flowing element that moves on every action. Build it as a bone chain for Godot's SpringBoneSimulator3D.
- **Gold is reserved for holy things** (the crucifix, relics, halos, the angels' light). Ordinary people wear no gold.
- **Humans never have red eyes**, possessed or not. Possession shows in posture and shadow, not in glowing eyes.
- No gore on anyone. Wounds read as torn cloth and dust, never blood or open flesh.
- Everything is right for central Italy in 1300: wool, linen, leather, iron, wood. No front buttons on a commoner's tunic, no buckles that look modern, and no plate armour beyond what a man-at-arms of 1300 would wear (mail, a padded gambeson, a kettle hat).

The browser look-test of Elias and the Godot starter project show the target shading, line weight and scale.

## Anatomy and proportion (every body, head to foot)

Jared's rule: every character is anatomically correct and proportional through the whole body. Work the way figure artists use a wooden mannequin: build the correct body first, then dress it.

**Mannequin workflow**

1. Start every character from an anatomical base mesh (a nude, neutral male, female or child body with correct skeleton landmarks), never from clothing shapes.
2. Set the height in head units first on a proportion grid (head unit = chin to top of skull, without hair). Place the joints on the landmarks below before sculpting any detail.
3. Pose-test the bare body (deep squat, arms overhead, a lunge, a kneel) and check that no joint collapses, then sculpt the clothes over it with real thickness.
4. Every turnaround sheet shows the bare body beside the dressed one, both on the head-unit grid.

**Landmarks (adult, 7.5 heads; scale for the heights in the table)**

| Heads from the top | Landmark |
| --- | --- |
| 0 | top of the skull |
| 1 | chin |
| 1.33 | shoulder line; shoulder width about 2 heads (men), 1.75 (women and Elias) |
| 2 | nipples, armpits |
| 3 | navel; the elbow sits here with the arm hanging |
| 3.75 | crotch, which is half the height; the wrist sits here |
| 4.5 | fingertips at mid-thigh |
| 5.5 | just below the knee |
| 7.5 | sole of the foot; the foot is about 1 head long |

Other checks: arm span equals height; upper arm 1.5 heads, forearm 1.25, hand 0.75; the knee is halfway between the hip joint and the sole; the eyes sit halfway down the head.

**Heights in heads**

| Character | Heads | Notes |
| --- | --- | --- |
| Elias, 16 (1295) | 7.25 | narrow shoulders still filling out, big hands and feet |
| Elias, ~21 (1300) | 7.4 | ~1.76 m, filled out: broader shoulders (1.9 heads), mason's forearms, short beard |
| Mira, ~6 (1295) | 5 | ~1.15 m, round face, milk-tooth gap |
| Mira, ~11 (1300) | 6 | shorter legs (crotch below half height), bigger head, no adult proportions scaled down |
| Tomas | 7 | heavy, thick neck and forearms |
| Fr Anselm | 7 | stooped about 10 degrees, thin limbs |
| Bartolo | 7.5 | huge frame, 2.25 heads across the shoulders |
| Count Ruggero of Castelselva | 7.75 | long limbs and hands, lean (not gaunt-monstrous) |
| Giulia | 7.25 | female base mesh |
| Vartan, Corrado | 7.5 | standard adult male |

The [Elias model viewer](https://claude.ai/artifact/RhztSfUd27hsAXxeJfh4d6) has a Head grid button that draws this ladder over the model; the stand-in measures 7.4 heads with the elbow at the navel and the wrist at the crotch.

**Rig rules (how Belmont's Curse characters are set up)**

A modding guide for that game confirms the same method we use: one humanoid armature per character, GLB export, Blender facing -Y with Z up, at most 4 bone influences per vertex with normalised weights, every mesh with normals facing outward and one UV set, and textures embedded as PNG. Its characters use separate material slots for body, hair and cape, because each gets its own shading template. So for MERCY:

- Name material slots `body`, `skin`, `hair`, `cloak` (or `cape`) and `props`; Godot gives hair and cloth their own toon settings.
- Use one shared humanoid bone naming for the whole cast (`Hips, Spine, Chest, Neck, Head, UpperArm_L, LowerArm_L, Hand_L, UpperLeg_L, LowerLeg_L, Foot_L` and the `_R` side), so animations can be shared and retargeted.
- Weight props such as the satchel and knife to a bone; thin cloth needs real back faces.
- No game assets from that title are used or referenced; only the method.

## Detail, form and motion (the bar Jared set)

Jared's reference is the character work in *Castlevania: Belmont's Curse*: richly detailed, smooth, organic models that move fluidly. Nothing may look boxy or built from parts. Treat these as hard requirements.

**Form**

- Sculpt every character in ZBrush or Blender sculpt first, then retopologise. Anatomy must be real under the clothes: collarbones, shoulder blades, the bend of the wrist, the calf, the arch of the foot.
- One continuous body mesh, skinned with smooth weights. No visible joints, no separate limb pieces, no hard seams where a sleeve meets a shoulder unless it is a real seam in the garment.
- Clothing has thickness, layers and gravity: wool that folds heavily at the elbow and the back of the knee, linen that creases finely, leather that wrinkles at the bends and is scuffed at the edges.

**Detail**

- Sculpt and bake to the normal map: fold memory, seams and stitching, darns and patches, frayed hems, the grain of the walnut staff, rivets on a belt, the weave of a gambeson, the links of mail. The Godot toon shader reads the normal map, so this detail shows inside the painted light bands.
- Paint the colour map by hand at 4K for heroes: wear, dust on the hems, sun on the cheeks, darker wool where hands grip. No photo textures.
- Every accessory is its own modelled object with real thickness: Elias's knife and sheath, the paternoster cord with individual beads and a tassel, the lead ampulla, the scallop badge, the satchel with its buckle and flap.
- Faces get the most care: real eyelids, a defined lip line, ears with proper folds, hair modelled as clumped strands with flyaway locks, not a helmet.
- Check every detail against 1300: no buttons down the front, no modern buckles, no medals, nothing machine-made.

**Motion**

- Fluid, weighty, never robotic. Every move has anticipation, a fast committed action, follow-through and a slow settle. Attacks wind up, snap through, overshoot and recover.
- Overlapping action everywhere: the head and chest lag the hips, the hair and hood trail, the cloak follows with spring bones, the satchel and cord swing.
- Weight shifts: the hips lead every step, the body sinks into each landing, the planted foot never slides.
- Turning is a real turn through the camera side, never a mirror flip.
- Blend all transitions (0.08 to 0.15 s). Animate on 1s at 60 frames per second with eased curves; no stepped or linear keys.
- The browser look-test shows the target behaviour in miniature: one continuous skinned body, spring-driven secondary motion and a real turn. The artist's work should go far beyond it in detail.

## Elias, the hero (build first)

**Who he is (Dec 2026 canon):** **16 in the 1295 prologue, ~21 and bearded in 1300**, son of Tomas the stonemason, from **Monteriggioni** (Siena). *(Superseded: "a hill village in Umbria".)* Build **two** models from one identity: the approved 16-year-old (prologue) and a 21-year-old variant (main game; Jared approves the sheet first). Quiet, stubborn, prays badly but honestly. He carries his grief through the whole game and must choose hope where the Count chose despair. He is a boy doing a man's journey, so he should look capable but not yet hardened.

**Silhouette:** a lean, long-legged figure with a hooded pilgrim cloak that flares behind him and a carved staff longer than he is tall. From the side the read is: hood, the cloak's long sweep, the staff's diagonal. Nothing else should compete.

**Proportions:** 1.72 m, 7.25 heads. Narrow shoulders still filling out, big hands and feet (a stonemason's son), slightly long neck.

**Face:** oval, strong straight brows, a nose with a small bump, a closed, serious mouth. Dark brown eyes, warm and direct. Olive Umbrian skin with sun on the cheekbones. Dark brown hair, thick and untidy, falling to the jaw, with two or three loose locks over the forehead that move (bone chain). **1295:** no beard; a faint shadow on the upper lip at most. **1300:** a short dark beard, trimmed but not neat; hair tied back for work; a healed nick through the left eyebrow.

**Costume, inside out:**

| Layer | Description | Colour |
| --- | --- | --- |
| Shirt | undyed linen camicia, sleeves rolled to the forearm | off-white #d8ccb0 |
| Tunic | knee-length brown wool tunic, side slits for movement, darned at one elbow | #5b4636 |
| Belt | plain leather belt, iron ring buckle, knife in a sheath on the left hip | #4a3020 |
| Hose and garters | footed dark wool hose, tied below the knee with cloth garters (leg wraps were out of use by 1300); low turnshoes with a strap and wooden toggle over the instep | #3a3029, garters #5e3426 |
| Shoes | low leather turnshoes, worn at the toes | #3d2a1c |
| Satchel | leather scrip on a strap across the chest (right shoulder to left hip) | #4a3020 |
| Cloak | hooded grey pilgrim cloak to mid-calf, heavy wool, frayed hem, warm grey with a green cast | #4d4f47, lining #3a3b35 |
| Badge | lead pilgrim scallop badge pinned on the cloak's left breast (lead, not gold) | #8a8d90 |

**Props:**

- The staff his father carved: walnut from the tree by the mill, carved over three winters, 1.9 m, a carved band of interlace near the grip and a small cross cut into the top. It is a pilgrim's bourdon, used as his weapon. Worn smooth where he holds it.
- A small wooden rosary-style prayer cord hangs from the belt. In 1300 this is a paternoster cord of beads, not the later rosary with its medal and crucifix.
- Holy water flask: a small lead pilgrim's ampulla on a cord, stamped with a shrine's image.

**Signature motion:** the cloak and hood, plus the forehead locks. Rig the cloak as three bone chains (left, back, right) of 5 bones each. It must flare on runs, wrap on rolls and settle slowly after landing.

**Expression notes:** his default face is guarded. Grief is quiet (jaw tight, eyes wet), never wailing. When praying, the brow softens and the eyes close; this is the one time he looks his age.

**Pose for the turnaround:** A-pose, cloak hood down, staff drawn separately at the side of the sheet.

## Mira, his sister

**Who she is (Dec 2026 canon):** **~6 in the 1295 prologue, ~11 in 1300**, bright, fearless, sees more than she should. Taken by the Count's rider in the 1295 prologue, she keeps praying for him all game, and her forgiveness is what breaks him. She is the moral centre, so she must read as a real child: never doll-like, never sexualised, never chibi.

**Silhouette:** small and upright, a long dress, and a red ribbon whose tails stream behind her. From across a dark room, the red ribbon is how the player finds her.

**Proportions:** **1295:** ~1.15 m, about 5 heads. **1300:** ~1.42 m, about 6 heads, still a child (no adolescent figure). Thin wrists, scuffed knees under the hem, slightly big eyes for her face (a child's proportions, not a cartoon's).

**Face:** round chin, freckles across the nose, the same strong brows as Elias but finer. Hazel eyes. Long dark-brown hair in a loose plait down her back, tied with the ribbon.

**Costume:**

| Layer | Description | Colour |
| --- | --- | --- |
| Shift | linen undershift, visible at the neck and wrists | #ddd2b8 |
| Dress | ankle-length woad-blue wool gonnella, laced at the side, a let-down hem from growing (a band of slightly different blue) | #3f5f95, hem band #4a6a9c |
| Apron | small linen apron, often dirty | #cbbd9c |
| Ribbon | **1295 only:** their mother's faded blue ribbon (canon per bible; supersedes red). Lost in the prologue; Elias carries it in 1300 | faded blue |
| Cloak (1300) | Costanza's small green wool cloak, fur-edged | deep green |
| Shoes | soft leather shoes | #4a3020 |
| Keepsake | a tiny wooden cross on a cord, carved by her father | #6b4a2c |

**Signature motion:** the ribbon tails and the plait, as two bone chains.

**Expression notes:** curious, frank, often smiling even when frightened. In captivity she gets thinner and dustier across the acts (make a second texture set, "captive"), but her face never goes empty. Her praying face is calm, not tearful.

**Animations she needs:** idle, walk, run, kneel, pray, hug, carried, plus a captive idle with tied wrists (rope, no injury shown).

## Supporting cast

Named cast use the "named cast" budget. Each gets a turnaround, an expression sheet and one flowing element.

### Tomas, the father

Stonemason, about 40. He dies shielding his children in the 1295 prologue (killed by a deceived shepherd), so the player must love him within one scene. **Silhouette:** broad and square, thick forearms, a leather mason's apron. **Height:** 1.78 m, 7 heads, heavier build. **Face:** weathered, a short greying beard, laugh lines, a nose broken once. Kind brown eyes. **Costume:** undyed linen shirt, a dark brown wool tunic hitched into the belt for work, a heavy leather apron with stone dust in its folds, a leather cap, mallet and chisel at the belt. Colours #6a5240, apron #5a3d28. **Flowing element:** the apron's lower edge and a short shoulder cape for Sunday. **Animations:** idle, walk, kneel, pray, shield (arms wide over the children), fall. His death happens off-camera or with him turned away; no injury is shown.

### Father Anselm, the parish priest

About 55 (canon; portrait reads older), small and bent, with great dignity. In 1295 he consumes the consecrated Hosts so they cannot be profaned, then dies in the church doorway trying to stop the rider who has Mira. **Silhouette:** a narrow vertical shape, slightly stooped, sleeves hanging long. **Face:** thin, deeply lined, tonsured white hair, clean-shaven, pale blue eyes. **Everyday dress:** a long black wool tunic to the ankle (the cassock as worn around 1300), a hooded black mantle. **For Mass:** a full, bell-shaped Gothic chasuble in red or white wool with a simple orphrey cross on the back, over an alb and amice, with a stole and maniple. Gold thread is allowed only on the vestments, because they are holy. **Props:** a small silver pyx (no gold on the pyx itself so that the corpus on the crucifix stays the single brightest holy object), a breviary. **Animations:** walk with a stick, bless, elevate, kneel, pray.

### Brother Bartolo, Franciscan lay brother

About 40, a former mercenary, the heavy fighter of the party until he dies in Act 6. **Silhouette:** huge, round-shouldered, the hood of his habit up in the rain. **Height:** 1.92 m. **Face:** broad, a scar through one eyebrow, a big beard, shaved crown under the hood. **Costume:** a patched habit of undyed grey-brown wool (Franciscans in 1300 wore grey, not the later dark brown), a white cord with three knots, bare feet in sandals. **Weapon:** a long oak quarterstaff bound with iron at both ends (a friar does not carry a blade). **Flowing element:** the hood and the cord ends.

### Vartan, Armenian pilgrim archer

About 30, from Cilician Armenia, which in 1300 was a Christian kingdom in union with Rome. He represents the universal Church. **Silhouette:** slim and upright, a tall felt cap, a composite bow on his back, a long split coat. **Face:** long, a black trimmed beard, dark eyes, heavy brows. **Costume:** a knee-length quilted coat in deep madder red over a linen shirt, wide trousers tucked into soft boots, a sash, a felt cap. A small Armenian hand cross on a cord. **Weapon:** a recurved composite bow and a quiver of arrows. Arrows are used on demons and beasts; against humans he aims to disarm and pin. **Flowing element:** the coat's split tails and the sash.

### Giulia, Dominican tertiary and scholar

About 28, the theology voice who solves the Latin puzzles. **Silhouette:** a white tunic, a black mantle and a white veil: high contrast, instantly readable. **Face:** sharp and intelligent, grey eyes, ink on her fingers. **Costume:** the habit of the Dominican penitent women of the period: a white wool tunic, a leather belt, a black mantle, a white veil. A satchel of books and a wax tablet with a stylus. **Weapon:** none at first. She fights with blessed salt and prayer, then a short staff. **Flowing element:** the mantle.

### Bruno, the dog

A medium-large stray, a nod to St Roch's dog. Shaggy grey-brown coat, one torn ear, a white blaze on the chest. He wears a scrap of rope as a collar. Needs: idle, trot, run, sit, sniff, bark, dig (he finds hidden relics), whine. Ears and tail as bone chains.

## Antagonists (human)

Every human enemy can be subdued and converted, never killed. Their designs must show people, not monsters. Possession and corruption show in posture, shadow and neglect, **never in red or glowing eyes**.

### Count Ruggero of Castelselva (revised Dec 2026; see 02)

> **Overrides below:** ~38 in 1295, ~43 in 1300; clean-shaven; deep mourning black-brown wool; **no raven arms, no heraldry shown**, no vair-and-sorcerer read; no "cult master" or shadow-mesh stage (he is a man, never possessed); carries his dead daughter Costanza's small **green cloak**, not a coral necklace. Stages: (1) mourning lord 1295; (2) exile among the Palestrina refugees 1300, worn; (3) after Mira's forgiveness, kneeling, mantle off. He is **not** a combat boss.

About 50 *(superseded)*, a lord who lost his daughter and, by consenting to a lie, sought to have her back. He is Elias's dark mirror: the same road of grief, the opposite choice. He is a grieving man, not a monster, and he can still be saved.

- **Silhouette:** tall and gaunt, a great floor-length mantle that pools and drags behind him, a high collar. From the side he is a long dark vertical with one sweeping curve. He should feel like a wound standing up.
- **Height:** 1.88 m, 7.5 heads, long hands.
- **Face:** once handsome. Hollow cheeks, a neglected greying beard, shadowed eye sockets, grey eyes that are tired, not evil. Hair long and uncombed, silver at the temples.
- **Costume:** fine noble clothes of 1300, now neglected: a long fitted cotte of deep wine-black wool, a sideless surcoat bearing his arms (a black raven on silver, faded and torn), a heavy mantle lined with grey squirrel fur (vair) closed by an iron brooch. He still wears his dead daughter's small coral bead necklace wrapped around his wrist. No gold on him anywhere; his rings are iron and silver.
- **Flowing element:** the mantle, as 5 chains of 6 bones. It should move like smoke when he is near despair and hang heavy when he hesitates.
- **Stages:** three texture or shape states across the game: (1) mourning lord, cared for; (2) cult master, mantle frayed, collar open; (3) the final confrontation, almost consumed by shadow (a dark shadow mesh around him, not a change to his body). After Mira's forgiveness, a fourth state: kneeling, mantle off, simply a man.

### Sergeant Corrado

*(Dec 2026: Corrado is Bernardo's Remnant sergeant, 38; no raven band, no raven shield, per 02 and the bible.)* The Count's man-at-arms, about 35, the first human mini-boss. He is spared in the demo and may return. **Silhouette:** solid and wide, a kettle hat with a broad brim, a padded gambeson that makes him barrel-shaped. **Face:** square jaw, stubble, a broken tooth, the eyes of a tired soldier. **Costume:** a quilted gambeson in faded ochre, a mail shirt underneath to the hips, a kettle hat, leather gauntlets, the Count's raven on a cloth band on the arm. **Weapon:*** a flanged mace (decided by Jared): an ash haft about 60 cm with a leather grip and wrist thong, and an iron head of six flanges. A heater shield painted with the raven.* **Animations:** idle, walk, the three weapon attacks with long tells, stagger, kneel (subdued), and a "lays down his weapon" animation.

### Cultists (enemy family)

*(Superseded by the Remnant and Casalino shepherds; see 02/06.)* Ordinary people who followed the Count out of fear or grief: peasants, a few townsmen, one or two lapsed clerics. Build one base body (male and female) with swappable parts.

- **Look:** everyday 1300 clothes of wool and linen, darkened with soot and ash, with ragged black hoods. They carry farm tools and clubs (threshing flail, pitchfork, billhook, cudgel), all in the forms used in 1300. A cord of black knots around the wrist marks a cultist.
- **Variants:** brawler (club), pitchfork (reach), torchbearer (fire zone), preacher (buffs others, carries a book), crossbowman (ranged; crossbows are right for 1300).
- **Faces:** tired, frightened or angry. Never grotesque, never red-eyed.
- **Animations:** idle, walk, run, attack (per variant), hurt, subdued (kneel, drop tool, hands open), converted (stands, makes the sign of the cross, walks away).

## Spiritual beings

This is where gold and light belong. Angels are mighty and calm, never cute and never feminised cherubs. Demons are fallen angels: their designs are **ruined, not gory**. Think shadow, ash, cracked stone, broken wings and wrongness of shape. Demons are named only from Scripture. Christ has already won: the final enemy is cast down by St Michael, not out-fought by Elias.

### Elias's guardian angel (unnamed)

Present from the opening scene. It must never be given a name on screen, in files or in credits (call the asset `guardian_angel`). **Look:** a tall figure of about 2.4 m, a young but ageless face, neither boy nor woman, eyes closed or downcast. A plain white alb-like robe and great wings of layered white feathers, warm-tipped. The edges dissolve into light rather than having an ink line (set the outline width low and let the bloom carry it). **Gold:** a soft gold light, not a solid halo disc. It is mostly seen at a distance or as a presence beside Elias, so its silhouette and light matter more than face detail. **Animations:** hover idle, gesture, shield (wings closing round Elias), kneel in adoration.

### St Raphael, disguised (Act 3)

As in Tobit, he walks as a young travelling companion, "Azarias". **Look:** an ordinary young man of about 20 in a traveller's short tunic, a broad-brimmed hat, a staff and a fish slung on a cord (the Tobit sign players can spot). Only a few clues give him away: he never has dust on him, and the rim light on him is gold where everyone else's is warm orange. **Reveal state:** the same face, now in white and light, with wings, for one scene.

### St Michael (Act 12)

The Prince of the heavenly host, who casts the Dragon down. **Look:** 3 m, armoured in light: a long white tunic under a stylised mail-and-plate of pale gold (this is allowed, he is holy), a red mantle, great wings, a sword of flame, a round shield with a cross. Face calm, almost gentle, never angry. He should feel unstoppable without straining. Ink line thin, strong bloom.

### Demons and possessed creatures

| Name (Scripture) | Brief |
| --- | --- |
| The Hound | A wolf possessed in Act 1. Still a wolf: too long in the leg, its fur clumped and smoking, shadow pooling off it like dripping tar. Its eyes are dull embers in the shadow of the brow (it is an animal, so ember light is allowed, but keep it dim). |
| Legion (Mark 5:9) | Not one body but a crowd: dozens of thin shadow figures that merge into one towering shape with many arms, then scatter. Build as one mesh with blend shapes plus instanced small figures. No faces, only hollows. |
| Asmodeus (Tobit 3:8) | The destroyer of homes. A tall shape made of broken household things (a doorframe ribcage, scorched bed hangings as a cloak, a hearth-chain), with a hollow featureless face. Attacks the bonds between companions. |
| Mammon | A heavy, slow shape draped in rotting rich cloth, coins that stick to it like scales. Coins are tarnished brass and dark silver, **never true gold**. |
| Beelzebub | "Lord of the flies": a robed figure whose body is a dense, buzzing swarm held in shape. Mostly particles around a simple core mesh. |
| Abaddon's locusts (Revelation 9:7-10) | Per Revelation: like horses prepared for battle, with human-like faces, hair like women's hair, breastplates like iron, tails like scorpions. Keep faces masked and blank so they are not human. Their "crowns like gold" are dull tarnished brass, so gold stays holy. |
| The Dragon (Revelation 12:3) | The great red dragon with seven heads, ten horns and seven diadems, vast enough to be shown only in parts (heads, coils, wings across the sky). Deep blood-red scales gone black at the edges, diadems of black iron. It is cast down by Michael. |
| Elias's shadow (despair) | A shadow version of Elias with his exact rig: the same silhouette made of black smoke, cloak torn into tendrils, no face. Reuses his animations. |

## Order of work and review checklist

**Order of work**

1. **Elias** turnaround and expression sheet. Review with Jared before any modelling.
2. **Elias** model, rig, cloak chains and the first-milestone clips (idle, run, jump, double\_jump, fall, land, roll, attack\_1 to attack\_3, kneel, pray). Drop it into the Godot starter project, which applies the toon shader on import, and judge it in the painted church. This milestone proves the look; nothing else is built until it passes.
3. **Mira, Tomas, Father Anselm** (the prologue cast), then **the Hound** and **Corrado** (the first fights).
4. **Count Ruggero** in his first state, and the cultist base body.
5. The rest of the companions, then the demons in act order, then the angels.

**Review checklist for every character**

- [ ] Readable as a black silhouette from the side at game zoom.
- [ ] Proportions match the brief (heads tall, height in metres).
- [ ] No baked lighting in the textures; flat colour and painted value shapes only.
- [ ] The ink outline is unbroken in Godot (smooth normals, no open seams).
- [ ] Gold appears only on holy things.
- [ ] No red or glowing eyes on any human.
- [ ] No gore or open wounds.
- [ ] Clothes, weapons and objects fit Italy in 1300 (flag anything doubtful).
- [ ] The signature flowing element moves on every action and never passes through the body.
- [ ] Clip names match the Godot README, and attack timings match the controller.
