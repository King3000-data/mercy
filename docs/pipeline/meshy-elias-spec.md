# Elias (16, 1295) — AI-mesh → game-character spec

Purpose: one exhaustive, numeric spec so an AI-generated mesh (Meshy first) becomes a
correct MERCY character. Every number below is a pass/fail gate, not a suggestion.

**Division of labour (important):** Meshy's image-to-3D is driven by the *input image and
settings*, not by a long text prompt. It only gives us a **shape + paint starting point**.
Rig, weights, cloth/hair physics, weight and motion are done by **our** Blender/Godot
pipeline against this spec. Meshy's auto-rig/animations are used only as a reference.

Sources of truth: `docs/character-bible/elias_young/*` (turnaround, details, equipment,
model_target_approved), `docs/design/timeline.md` (1.70 m at 16),
`docs/bc-style-research.md` (BC look), `docs/draw-to-fix-handoff.md` (§1 ink, §2 albedo,
§3 MercyCloth).

---

## 0. Units & frame
- 1 unit = 1 m. +Y up, character faces −Z in Blender export (Godot forward), feet at Y=0.
- Rest pose for skinning: **A-pose, arms 45° below horizontal, elbows 10° bent, palms in,
  feet 0.18 m apart, toes forward.**
- Gameplay read size: figure ≈ 205 px of 1080 (19 %); head ≈ 30 px. Judge everything at
  1:1 and 3×.

## 1. Input image (what Meshy sees)
- File: `scratch/meshy/elias16_front_input.png` (front view cropped from the approved
  turnaround, plain parchment background, full figure, nothing cut off).
- Pass 2 (if pass 1 is weak): a cleaned "model sheet" image made from the same drawing:
  **A-pose, buckler/staff/trowel/pouch removed** (props are modelled separately, see §6),
  cloak hanging straight behind the arms, flat even lighting, no cast shadows, no rim
  glow. Props in the hands are the #1 cause of fused, broken AI meshes.
- Pass 3 (paid tiers only — NOT used): multi-view front/side/back.

## 2. Meshy settings
| Setting | Value | Why |
|---|---|---|
| Model | Meshy 6 Lite for the downloadable test; 7.1 preview for shape comparison only | free plan downloads are Lite only |
| Pose | **A-Pose** | clean shoulders for our rig |
| Texture | On | gives a paint guide (we repaint to albedo-only) |
| Image enhancement | **Off** | it "improves" the design away from the drawing |
| Topology | Triangle (we retopo) | |
| License | CC BY 4.0 (forced on free) | credit Meshy in CREDITS.md |
| Texture prompt (if a field exists) | see below | |

Texture prompt (only if Meshy offers one):
> Hand-painted stylised medieval apprentice, flat albedo colours with no baked lighting,
> no highlights, no shadows, no specular. Rust-red wool knee-length tunic, dark blue-grey
> wool hooded cloak, brown wool hose, brown leather turn-down ankle boots, brown leather
> belt with brass buckle, leather pouch, pewter scallop-shell badge on the cloak, dark
> brown curly hair, warm olive-tan skin. Matte, painterly, clean colour blocks.

## 3. Proportions (16-year-old, 1.70 m)
| Measure | Value (m) | Tolerance |
|---|---|---|
| Total height (sole → hair top) | 1.70 | ±0.02 |
| Head height (chin → crown, excl. hair volume) | 0.235 (≈7.2 heads) | ±0.01 |
| Hair volume above crown | 0.04–0.06 | |
| Shoulder width (acromion to acromion) | 0.38 | ±0.02 — slim teen, not adult |
| Hip width | 0.30 | |
| Crotch height | 0.80 | ±0.02 |
| Knee height | 0.47 | |
| Arm length shoulder→wrist | 0.56; hand 0.18 | hands hang to mid-thigh |
| Tunic hem | 0.52 above floor (just above knee) | |
| Cloak hem | 0.30–0.35 above floor (mid-shin) | |
| Boot top | 0.20 | turn-down cuff |
- Beardless, no stubble. Face: narrow oval, slightly prominent nose, heavy-ish brows,
  dark brown eyes. Eyes painted large enough to read at 30 px (iris ≥ 2 px at 1:1).

## 4. Mesh & topology gates
- Budget **8,000–10,000 verts**, 3 materials: **Body**, **Hair**, **Cape** (BC recipe).
- Edge loops: ≥3 loops at each elbow/knee, ≥5 around shoulder, 2 at wrist/ankle, eye
  and mouth loops; quads on deforming areas.
- Cloak: single-sided or 6 mm thick shell, **≥5 vertical columns × ≥8 rows** so the spring
  chains can bend it; vertical fold ridges modelled (4–6 soft folds, depth 1–2 cm),
  NOT a cone: at rest the cloak's max horizontal distance from the body capsules
  ≤ **0.06 m** at the arms and ≤ 0.12 m at the hem.
- No interpenetration at rest: min gap cloth↔body ≥ 4 mm everywhere (checked by
  ray-cast script). Hidden body under clothes is deleted (saves verts, prevents poke-through).
- Hands: separate fingers in groups (index, middle+ring+little as 2 segments, thumb),
  a closed-fist blend shape or pose that shows thumb over knuckles.
- Watertight per piece; no specks (loose islands < 50 tris deleted).

## 5. Paint (albedo-only, BC style)
- No baked lighting; Godot cel shader supplies 2 bands + rim.
- Target albedo (sRGB): skin lit 224/152/104, skin shadow tone 188/119/79,
  tunic 144/63/39, cloak 60/67/89, hose ~92/62/42, boots ~120/74/44, hair ~58/36/24.
- 1024² Body, 512² Hair, 512² Cape. Mip bias −1.5 on Body (face readability).
- Ink 1.0–1.4 px, none on hair.

## 6. Props (modelled/kept separately, attached to bones)
| Prop | Size | Attach | Note |
|---|---|---|---|
| Shepherd's crook staff | 1.75 m, Ø 0.035 m | RightHand grip socket | DrawnStaff.make(); crook must clear the face in front/¾/side |
| Round buckler | Ø 0.30 m, 2 cm thick, boss | LeftForeArm when carried, hip hook when stowed | no clipping with cloak |
| Mason's trowel | 0.24 m | belt, right hip | pendulum bone |
| Pouch | 0.14×0.12×0.05 m | belt, left front | pendulum bone |
| Scallop badge | 0.05 m | cloak, left chest | rigid to clasp |

## 7. Skeleton
- Humanoid, Godot `SkeletonProfileHumanoid` names (Hips, Spine, Chest, UpperChest, Neck,
  Head, Left/RightShoulder, UpperArm, LowerArm, Hand, fingers ×3 segments, UpperLeg,
  LowerLeg, Foot, Toes). Copy BoneMap from `elias_bc.glb.import`.
- Extra twist bones: UpperArm_twist, LowerArm_twist (50 % roll) to stop candy-wrapper wrists.
- Secondary chains (match `elias_bc_cloth.json`): cloak 5 columns × 4 bones
  (l2, l1, c, r1, r2), hood 2, hair fringe/crown/back 2 each, pouch 1, trowel 1.
- Bone lengths in chains: cloak segments ≈ hem length / 4 ≈ 0.25–0.30 m.

## 8. Skin weights (the math)
- ≤ **4 influences** per vertex, weights normalised (Σw = 1), prune w < 0.02.
- Joint blend band: for limb radius r, blend region width b = **0.6 r** centred on the
  joint; weight across it w(t) = smoothstep(t) = 3t² − 2t³, t ∈ [0,1].
  (elbow r≈0.04 → b≈2.4 cm; knee r≈0.06 → 3.6 cm; shoulder uses UpperChest/Shoulder/
  UpperArm 3-way blend over 6 cm).
- Linear blend skinning loses volume at bends: elbow/knee volume at 120° flex must stay
  ≥ 85 % of rest (measure cross-section area); if not, add a corrective shape key
  driven by bend angle.
- Tunic skirt: weights from Hips (0.6) + UpperLeg L/R (0.2 each) at hem, fading to Hips 1.0
  at belt — prevents legs ripping through the skirt during run strides.
- Cloak: top 15 cm rigid to UpperChest/Shoulders; below, each vertex weighted to its two
  nearest chain columns by inverse distance (w ∝ 1/d²), then to the two nearest chain
  bones along the column (linear in height).
- Hair: rigid to Head except lock tips, which go to hair chains.
- Gates: no vertex moves > 1 mm when the skeleton is in rest pose; full ROM test (see §11)
  shows no tearing or clipping.

## 9. Physics with weight (MercyCloth parameters, derived)
Spring per chain bone: stiffness from natural frequency f and damping ratio ζ:
`k = (2πf)²`, `c = 2ζ(2πf)` (per unit mass; MercyCloth integrates per particle).

| Part | Real mass | f (Hz) | ζ | Gravity scale | Why |
|---|---|---|---|---|---|
| Wool cloak (~1.6 m² × 350 g/m²) | 0.56 kg | root 2.0 → tip 1.0 | 0.35 | 1.0 | heavy wool: slow, low bounce |
| Hood (folded wool) | 0.12 kg | 2.5 | 0.5 | 1.0 | |
| Hair locks (short curls) | ~0.01 kg | 4.0 | 0.55 | 0.6 | springy, settles fast, never floppy |
| Pouch (0.15 m hang) | 0.25 kg | 1.3 | 0.25 | 1.0 | pendulum: f = (1/2π)·√(g/L) = (1/2π)·√(9.81/0.15) ≈ 1.29 Hz |
| Trowel (0.12 m hang) | 0.3 kg | 1.4 | 0.2 | 1.0 | √(9.81/0.12)/2π ≈ 1.44 Hz |

Air drag on the cloak while running (v = run_speed 5 m/s):
`F = ½ ρ C_d A v²` = ½ × 1.225 × 1.2 × (0.5 m² effective, body-sheltered) × 25 ≈ 9.2 N.
Gravity on cloak: m g ≈ 5.5 N. Uncapped lift angle θ = atan(F / mg) ≈ 59°, but wool is
partly sheltered by the body and torso swing, so **clamp lift to 35° at full run, ~15° at
walk (v≈2 m/s → F≈1.5 N → atan(1.5/5.5) ≈ 15°)**. Hair lift at run ≤ 20°.

Collision: particle radius 0.03 m (cloak), 0.015 m (hair); body capsules as in
`elias_bc_cloth.json`; constraint: distance from capsule axis ≥ r_capsule + r_particle +
0.01 m. Ground plane at Y=0 + 0.02 m. Max stretch per segment 3 % (distance constraint,
4 iterations). Facing flip: mirror chain state instantly (no 180° swing-through).
Cost budget: ≤ 0.2 ms/character.

## 10. Motion (weight and contact)
- Gameplay run 5.0 m/s. Animation root speed must equal gameplay speed; if not,
  playback rate = v_game / v_anim (no foot sliding: planted foot drift < 1 cm/frame).
- Run: cadence ≈ 3.0 steps/s → step length = 5.0/3.0 ≈ 1.67 m (≈ 1.0 × body height, normal for an 18 km/h run);
  pelvis bob 3–4 cm, lowest at foot contact + 1 frame; torso lean 7–8° forward
  (style lean 0.13 already in code); counter-rotation shoulders vs hips ±8°.
- Walk 2.0 m/s: cadence ≈ 1.9 steps/s, pelvis bob 2 cm, lean 2°.
- Contact frames: heel strike → full foot within 2 frames at 60 fps; foot IK keeps soles
  on ground ±1 cm.
- Weight: landing from a jump compresses knees 15–20° over 4–6 frames; staff swings
  anticipate 4 frames, follow-through 8 frames.
- Symmetry: left-facing and right-facing runs must match speed within 1 % and cloak
  centroid within 3 cm (current bug: ~10 cm; must be fixed before sign-off).

## 11. Acceptance tests (all must pass)
1. Silhouette overlay vs turnaround front/side at 205 px: IoU ≥ 0.85.
2. Colour samples within ΔE ≤ 6 of §5 targets under neutral light.
3. ROM test: arms 0–170°, elbows 0–140°, knees 0–140°, hips ±90°, spine twist ±40°:
   no tearing, no clipping (body/cloth penetration count = 0 frames > 2 mm).
4. Cloth: drop test settles < 1.5 s; run test lift ≤ 35°; flip test mirror error ≤ 3 cm.
5. Perf: ≤ 0.2 ms cloth, ≤ 10k verts, 3 draw calls.
6. Vision check at 1:1 and 3× vs `model_target_approved.png`: ≥ 7/10, face readable,
   hands read as fists with thumbs, cloak drapes, staff clear of face.
7. Canon check: beardless 16-year-old, period-correct clothing, scallop badge, no anachronisms.

## 12. Order of work
Meshy test (pass 1) → score vs §3/§4 → if shape is good: retopo to §4 in Blender,
repaint to §5, rig §7–§8, cloth §9, motion §10, run §11 → only then replace `elias_bc.glb`.
If shape is poor: pass 2 image; if still poor, keep our Blender build and use the Meshy
mesh only as a shape guide (as with Hunyuan3D).
