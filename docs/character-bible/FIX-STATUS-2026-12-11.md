# Character-bible fix pass — status (11 Dec 2026)

Brief: docs/agent-briefs/art-fix-2026-12-11.md. Generator: Codex CLI via runner (one generation at a time).
Legend: DONE (evidence path) / PARTIAL / NOT STARTED / BLOCKED / QUEUED. Originals archived to `_archive/<folder>/<name>.2026-12-11.jpg` before replacement (install_fix.py never overwrites an existing archive, so the archive is always the pre-fix original).
Workfiles: `mercy-workfiles/charts/fix1211/` (jobs/, out/, stage/, runner.log; scripts mkjobs_elias.py, mkjob_e6.py, mkjobs_tpose.py, mkjobs_u.py, finish_t.py, ruler.py, ruler_batch.py, measure_sheet.py, views.py, deborder.py, erase.py, install_fix.py, figs.py, chkfigs.py, grid.py, contact.py).
Review method for every install: full sheet + native-resolution crops of T-pose hands/fingers and faces (stage/_z*.png, _c*.png), chkfigs.py for equal crown/sole across views.

## Environment
- runner2.sh `Q=` now `${Q:-/c/Projects/Personal/Games/mercy-workfiles/charts}` (backup runner2.sh.bak-2026-12-11); post.sh cd fixed. Runner runs with Q=fix1211 in background (log fix1211/runner.log); the old charts/STOP is untouched (different queue).

## 1. Elias 16 (elias_young/) — 176.3 cm / 5'9"
| Item | Status | Evidence |
|---|---|---|
| New turnaround (6 views incl. TRUE T-pose, beardless, buckler on left forearm, code ruler cm + ft/in) | DONE | elias_young/turnaround.jpg (src fix1211/out/e1c_elias16_turnaround.png). Old → _archive/elias_young/turnaround.2026-12-11.jpg. Rejected e1, e1b |
| measurements.jpg (176.3 cm / 5'9", 7.6 heads, landmark table cm / in / ft-in) | DONE | elias_young/measurements.jpg (new; fix1211/measure_sheet.py) |
| Meshy views | DONE | docs/pipeline/elias16_views/front_tpose.png, side_tpose.png, back_tpose.png, views.json, README.md (src e6; 5.177 px/cm, shared ground line) |
| heater.jpg duplicate sword | DONE | e2b; old archived. Rejected e2 |
| details.jpg turnshoe / staff head | DONE | e3; old archived |
| combat.jpg labels + ampulla + buckler | DONE | e4; old archived |
| weapons.jpg sword prop length | DONE | e5; old archived |
| README Elias-16 height (lines 652, 799, 842) | DONE | 1.763 m (5'9") |

## 2. Elias 21 / Mira 6 / Mira 11
| Item | Status | Evidence |
|---|---|---|
| elias/turnaround border removed + ruler 176.3 cm | DONE | deborder.py + ruler.py; old archived |
| elias/turnaround buckler at hip | DONE | out/u_elias_turnaround.png → elias/turnaround.jpg (T-pose, buckler strapped on left forearm, ruler 176.3 cm) |
| mira_young/expressions + mira/expressions caption order | DONE | captions rewritten; old archived |
| mira_young/turnaround T-pose + ruler 110 cm | DONE | out/t_mira_young_turnaround.png → mira_young/turnaround.jpg |
| mira/turnaround T-pose + ruler 140 cm, child proportions | DONE | out/t_mira3_turnaround.png → mira/turnaround.jpg. Rejected t_mira (read ~7.5 heads, teen) and t_mira2 (still teen); t_mira3 used the Mira-6 sheet as a proportion ref, ≈6.3 heads |

## 3. High severity
| Item | Status | Evidence / job |
|---|---|---|
| dragon 8th head | DONE | out/u_dragon_sheet.png → dragon/sheet.jpg (7 heads / 10 horns / 7 crowns counted per view) |
| noonday devil casts shadow | DONE | out/u_noonday_sheet.png → noonday/sheet.jpg (no shadow in any view; Elias-21 scale figure keeps his) |
| berta age (55–60) — turnaround | DONE | out/t_berta3_turnaround.png → berta/turnaround.jpg (+ruler 155 cm proposed). Native crops: face ~55, plain red hem tape, flat strap turnshoes. Rejected t_berta (~70), t_berta2 (floral trim, heeled look) |
| berta age — details | DONE | out/u_berta_details2.png → berta/details.jpg. Rejected u_berta_details (heeled derby shoes, floral trim) |
| berta expressions | DONE | out/u_berta_expressions.png → berta/expressions.jpg (8 heads, no text, ~55; order neutral·anger·fear·grief / prayer·resolve·pain·smile, captioned in code) |
| berta poses | DONE | out/u_berta_poses.png → berta/poses.jpg (6×2 grid, 5-finger hands, one spoon, flat shoes) |
| nuccio chart vs turnaround costume | DONE | out/u_nuccio_chart.png → nuccio/chart.jpg (olive hood-capelet, patched tunic, rag armband, puttees, coiled sling — matches turnaround) |
| corrado_widow look | DONE | out/u_corrado_widow_chart.png → corrado_widow/chart.jpg (black mourning, barbette, bucket, ring) — look PROPOSED |
| gemma look | DONE | out/u_gemma_chart.png → stray offering hand (floating arm with coins) painted out in code (rect_erase.py → stage/gemma_clean.png) → gemma/chart.jpg. Indigo kerchief, iron-grey plait, sheepskin jerkin, satchel, charred distaff — look PROPOSED |
| lena look | DONE | out/u_lena_chart.png → lena/chart.jpg (saffron headcloth, auburn braids, moss-green gown, rust-red hooded cape, gourd, staff, wooden pattens) — look PROPOSED |

Standard restored (17:05): details/chart/sheet installs again carry the palette strip + secondary-motion notes like install_sel.py (install_fix.py now does this automatically; hand-written notes for the 3 new looks). Re-installed with it: elias_young/details, berta/details, corrado_widow/chart, dragon/sheet, gemma/chart, lena/chart, noonday/sheet, nuccio/chart.

## 4. Turnarounds: true T-pose + code ruler (cm + ft/in)
Regenerated (T-pose) + finished + ruler + installed (old archived to _archive/<folder>/turnaround.2026-12-11.jpg):
| Folder | Height on ruler | Source |
|---|---|---|
| acquasparta | 170 cm (proposed) | t_acquasparta |
| agnese | 160 cm (proposed) | t_agnese |
| azarias | 175 cm (proposed) | t_azarias (stray angel figure painted out in code, stage/azarias_clean.png) |
| bartolo | 162 cm | t_bartolo |
| bernardo | 185 cm | t_bernardo |
| berta | 155 cm (proposed) | t_berta3 |
| bindo | 172 cm (proposed) | t_bindo |
| chiara | 100 cm | t_chiara |
| giacomina | 160 cm (proposed) | t_giacomina |
| guidaccio | 178 cm (proposed) | t_guidaccio |
| ruggero | 183 cm (proposed) | t_ruggero |
| vartan | 175 cm | t_vartan |
| vieri | 174 cm (proposed) | t_vieri |
| cecco_young | 150 cm (proposed) | t_cecco_young (old sheet had no true T-pose) |
| mira_young / mira | 110 / 140 cm | see §2 |

Existing sheets that already had a true T-pose — ruler added only (ruler_batch.py): tomas 178, anselm 168, corrado 180, corrado_1300 180, nuccio 162, nuccio_young 138, costanza 115 (proposed), remnant 170 (proposed).

## 5. Med/low findings A–F
Code fixes (PIL/cv2, anatomy-safe removals + re-captions; original archived to _archive/<folder>/<name>.2026-12-11.jpg):
| Item | Status | Evidence |
|---|---|---|
| jordi/chart disembodied hand taking bolt (E, med) | DONE | rect_erase.py --flat → stage/jordi_clean.png → jordi/chart.jpg (zoom-checked: no remnant, bolt intact) |
| floating crucifix: gaoler, imp, harrower, faceless_child, mocking_choir, noonday poses (D, med) + mammon processional cross (low) | DONE | rect_erase.py --flat → stage/<c>_poses_clean.png; recaptioned (recap.py) "…recoil from holy water and from a crucifix held up off-panel…" → <c>/poses.jpg. Zoom-checked each |
| beasts/sheet caption "Fallen angels…" on real animals + 1.72 m (D, low) | DONE | recaptioned → beasts/sheet.jpg ("Real animals… NOT demons"; Elias 21 1.76 m) |
| lupino/chart, wild_man/chart disembodied bread-giving arm (E/F, med) | QUEUED | code erase tried (stage/lupino_clean.png, wild_man_clean.png) → donor fingers wrap over the loaf, can't remove cleanly → rejected; regenerating v_lupino_chart, v_wild_man_chart |
| caption mismatches: elias/heater, elias/combat, elias_young/combat (A), costanza/poses boilerplate (B) | DONE | recap.py re-finish with corrected captions (recap_batch1.sh) → archived + installed |
| abaddon_locusts turnaround + details: scorpion tail missing (D, med) | DONE | v_abaddon_turnaround / v_abaddon_details regenerated, tail in every view, reviewed → installed |
| acquasparta/details heeled shoes + censer (C) | DONE | v_acquasparta_details: flat turnshoes, no censer; zoom-checked hands/shoes |
| agnese/details heels (C) | DONE | v_agnese_details; generator swatch row inpainted out (stage/agnese_details_clean.png) |
| azarias/details heels (C) | DONE | v_azarias_details; swatch row inpainted. Embroidery swatch still shows a lily-like motif (low; left) |
| arrigo/chart parti-colour flip (E, med) | DONE | v_arrigo_chart: black on his right in front/back/poses, checked |
| generator-drawn swatch rows inside art: nuccio/details, nuccio_young/details, corrado_1300/details (item 4) | DONE | inpainted (stage/*_details_clean.png), reinstalled with standard palette; nuccio motion notes fixed (no "Beard" on a 15-y-o; LOOK_NOTES) and nuccio/chart re-finished with the same notes |
| corrado_1300/poses drawn sword + sheathed hilt in 2 poses (item 4) | OPEN — job prepared | v_corrado_1300_poses (not run, budget) |
| baldo/chart duplicate buckler (E, med) | DONE | v_baldo_chart: one buckler per figure, reviewed → installed |
| bindo/details heels (C) | DONE | v_bindo_details: flat turnshoes, reviewed → installed |
| cecco/chart armband side flip (E) | DONE | v_cecco_chart: armband on his left arm in front/back/poses → installed |

### Session end 17:25 — budget reached, runner stopped cleanly (RUNNER EXIT 17:23:51, no codex.exe left)
Prepared but NOT run (jobs in fix1211/jobs/, built by mkjobs_v.py; run `Q=…/fix1211 bash runner2.sh` from mercy-workfiles/charts, review, then install with `bash iv.sh <name>` or install_fix.py):
v_ciuto_chart, v_corrado_1300_poses, v_elias_buckler, v_elias_shields, v_elias_young_heater, v_gualtieri_chart, v_guidaccio_details, v_lupino_chart, v_mugnaio_chart, v_noonday_expressions, v_orsini_chart, v_ruggero_details, v_shadow_elias_sheet, v_smoke_dog_poses, v_tomas_poses, v_vieri_details, v_vieri_expressions, v_wild_man_chart, v_wrong_bird_turnaround.
Pitfall for v_ installs: do NOT pass --job=v_… (job text contains CORRECTIONS → keyword motion notes misfire); omit --job so notes come from coverage.json. Check generated outputs for a generator-drawn colour-swatch row and inpaint it (rect_erase.py, no --flat for big areas).

(Session 3: creature scale, corrado scar side, Mira heights and Ruggero gold are now DONE — see §5c.) Still open, not queued (need design decision or a new job): creature scale (gaoler/asmodeus ~5 m vs 3.5 m, hound shoulder 1.6 m vs 0.9 m; D), dragon/turnaround circlet + ghost horn (D), angels Guardian/Michael look-alike, luca, penitentiary/necromancer look-alikes (E/F), pandolfo skirt halves, berenguer crossbow side, annuccia braid flip, corrado scar side (README left vs art right), tomas/details short sword, remnant poses age drift + teal swatch, factions (lapo, militia, remnant standard-bearer, zealots), mira_young/portrait strap, mira/expressions teeth, mira_young/poses + nuccio_young/poses headless-cropped adults (pose-grid standard), elias/elias_young weapons sword length & staff-head carving, elias_young portrait pink glint, larvae colours, template motion notes on gaoler/hound/legion/palestrina/beasts/elites/larvae (ciuto chart too: "Wings — large"; fix by re-finishing with install_fix.py + LOOK_NOTES), azarias embroidery lily motif, notary/pope/ranieri/pagano/tessa/sara_cousins/matteo/mugnaio-pink lows (F).

Item 4 recheck results: nuccio details (swatch row removed, beard note fixed), nuccio poses OK, nuccio_young details (swatch row removed) / poses (headless adult in row 3 — open, low), cecco_young poses+details OK (one candlestick only), corrado details+poses OK (no duplicate swords), corrado_1300 details (swatch row removed) / poses (duplicate sword — job prepared), anselm poses+details OK (blessing hand correct, no buttons/collar, reads ~55).

QA: verify_bible.py run 17:24 → 303 images, 683 links, pass, 0 errors (previous provenance/verification json backed up to fix1211/stage/*.pre.json). index_bible.py NOT run: it regenerates README.md from the roster and would overwrite the hand-edited Elias 1.763 m lines. qa_md.py not run (regenerates QA.md from the old main queue). install_sel.py not run (would reinstall old selections over the fix-pass sheets).

CREDITS: the character-reference-sheet credit is godot/CREDITS.md line 574 (game/CREDITS.md has only 73 lines and no character-bible section). Not edited because the brief forbids touching godot/. Proposed text to append to line 574 by Jared: "Fix pass 2026-12-11: true T-pose turnarounds with code-drawn cm/in rulers (Elias 16 = 176.3 cm / 5'9"), regenerated and code-cleaned sheets per audit-2026-12-11; originals in `_archive/<folder>/<name>.2026-12-11.jpg`; AI-generated with ChatGPT image generation (Codex CLI), edited (PIL/OpenCV inpainting, labels, rulers)."

## Open questions for Jared
- Should the character-bible CREDITS line in godot/CREDITS.md be updated (text above)?
- May index_bible.py be re-run (it would overwrite manual README edits) or should README stay hand-maintained?
- Corrado scar side: README says left; turnaround/expressions show the character's right. Which is canon?
- Creature scale targets (gaoler/asmodeus 3.5 m? hound 0.9 m shoulder?) before regenerating those sheets.
- Mira heights: README 1.15–1.20 / 1.40–1.45 m vs rulers 1.10 / 1.40 m.
- Proposed looks (Gemma, Lena, Corrado's widow, Berta 155 cm, etc.) need approval.

Regeneration queue (fix1211/mkjobs_v.py, series v_, refs = current bible sheet + canonical turnaround): v_abaddon_details, v_abaddon_turnaround (scorpion tail), v_acquasparta/agnese/azarias/bindo/vieri/ruggero_details (heels; ruggero also gold/heraldry), v_guidaccio_details (gold/fleur-de-lis), v_arrigo_chart & v_cecco_chart (side flips), v_baldo/mugnaio/orsini_chart & v_tomas_poses & v_elias_young_heater (duplicate props), v_ciuto_chart (arm), v_elias_buckler (missing buckler), v_elias_shields (red gambeson), v_gualtieri_chart (unheld spear), v_noonday_expressions (face), v_vieri_expressions (trim), v_shadow_elias_sheet (off-model ref Elias), v_smoke_dog_poses (5–6 legs + crucifix), v_wrong_bird_turnaround (back views). Each reviewed before install; status below.

## 5b. Session 2 (17:27–) — v_ queue run + code fixes
Runner restarted 17:27 (`Q=…/fix1211 bash ../runner2.sh`, log fix1211/runner.log), one Codex at a time.
| Item | Status | Evidence |
|---|---|---|
| Template motion notes on creature/group sheets ("Wings" from 'swinging', "Short hair" on animals/demons, generic one-liners) | DONE | fix1211/renote.py repaints only the notes block (art, title, caption, palette untouched; originals archived): gaoler/details, hound/sheet+details, legion/sheet+details, palestrina_one/sheet+details, beasts/sheet, elites/sheet, larvae/sheet, plus found by notes_audit.py: luca/chart (false "Wings"), orders/chart, giacomina_pietro/chart, angels/chart (were a lone "Short hair") |
| ciuto/chart "Wings" note + arm from back | DONE | v_ciuto_chart (2 arms/2 legs per figure, human eyes, zoom-checked) installed with LOOK_NOTES['ciuto'] |
| azarias/details lily/fleur-de-lis embroidery swatch | DONE | swatch erased cleanly (rect_erase.py --all → stage/azarias_details_clean2.png) → azarias/details.jpg. Small trefoil vine on the tunic hem bands left (reads as vine, not heraldic) |
| corrado_1300/poses duplicate sword | DONE | v_corrado_1300_poses t1: empty scabbard whenever the sword is drawn; same 4×3 layout as before; zoom-checked |
| elias/buckler missing buckler | DONE | v_elias_buckler t1: buckler gripped in left hand in all 5 figures, bearded 21, single-grip back study |
| elias/shields red gambeson | DONE | v_elias_shields t1: tan quilted gambeson, mail coif, decorative border gone. Same composition as the old sheet: kneeling prayer figure in the gambeson row, buckler not visible in the 3/4-front and back views (low, open) |
| elias_young/heater duplicate sword | DONE | v_elias_young_heater t2 (t1 rejected: second blade behind the shield in the lunge). One sword, empty scabbard when drawn. Archive keeps the pre-fix-pass original; the morning e2b version is in fix1211/out/e2b* |
| gualtieri/chart unheld spear | DONE | v_gualtieri_chart t2 (t1 rejected: armband switched arms between views). Spear gripped in every view, armband on left arm, grey temples |
| guidaccio/details gold/heraldry, heeled boots | DONE | v_guidaccio_details t1: plain dark surcoat, iron brooch and fittings, flat-soled riding boots with prick spurs, one sword and one dagger |
| lupino/chart second person's hand in the bread pose | DONE | v_lupino_chart t1: kneels alone, loaf in both of his own hands, soot-black hands, greying beard |
| mugnaio/chart second crossbow / badge side | DONE | v_mugnaio_chart t1: one crossbow, foot in stirrup, brick-red/cream, badge on cream everywhere. Free-floating open hand beside the spanning pose erased (rect_erase → stage/mugnaio_clean.png) |
| noonday/expressions face | DONE | v_noonday_expressions t1: all 8 heads blank pale ovals under the ragged hat, matches turnaround |
| orsini/chart duplicate sword | DONE | v_orsini_chart t1: empty scabbard when the sword is drawn, buckler hung on the sword hilt in the turnaround, plain dark-red surcoat |
| ruggero/details gold/heraldry, heeled shoes | DONE | v_ruggero_details t1: plain black-brown wool, iron seal ring, ink-stained fingertips, flat turnshoes. Generator fabric-swatch squares filled with parchment (patch_fill.py → stage/ruggero_clean.png). OPEN: ruggero/turnaround still shows gold embroidered borders, which no longer matches the plain details sheet. Needs a decision: plain mourning wool, or bring the gold back |
| shadow_elias/sheet off-model reference Elias | DONE | v_shadow_elias_sheet t2 (t1 rejected: all six Shadow figures came out in colour). Reference Elias is on model: 21, short beard, blue cloak, red tunic, buckler on left forearm, walnut staff, trowel, scallop. Six Shadow figures are monochrome faceless smoke |
| smoke_dog/poses 5–6 legs + crucifix | DONE | v_smoke_dog_poses t3 (t1 and t2 rejected: 5 paws in the howling pose). t3 has 4 legs in all 10 poses (howl and crouch zoom-checked), no crucifix, holy-water droplets in the recoil pose |
| tomas/poses duplicate sword | DONE (retouched) | v_tomas_poses t3 (t1 and t2 rejected: sheathed hilt at the hip while holding the sword; t2 also had a broken, repeated-row grid). t3 has a clean 4×3 grid at age 40, but the hilt still showed in the raised and presenting poses. Pommel and crossguard painted out at the scabbard throat (fill_rects.py → stage/tomas_clean.png); reads cleanly at native size. Lunge pose had no hilt. Retry cap reached |
| vieri/details heeled shoes | DONE | v_vieri_details t1: flat turnshoes, patched undyed wool, sheepskin vest, wrapped legs, no gold. Hands OK. Temple grey shows in the profile head only, which is plausible. Texture swatches kept as material callouts |
| vieri/expressions coloured hood band / hair | DONE | v_vieri_expressions t1: plain undyed hood and collar, consistent hair, same man. Archive `_archive/vieri/expressions.2026-12-11.jpg` |
| wild_man/chart floating props / bread pose | DONE (session 3) | v_wild_man_chart t1 kept (bread pose correct). The disembodied staff-arm + leg callout top right erased in code (new fix1211/plate_erase.py: inpainted low-frequency parchment plate from parchment-only pixels + matched paper-grain noise, rects 1566,15–1672,175 and 1490,172–1672,530 → stage/wm_erased.png). Raised-hand bust intact; no patch visible at native or 2x. Installed with hand-written LOOK_NOTES['wild_man'] (the template gave "Short hair"). Archive `_archive/wild_man/chart.2026-12-11.jpg` |
| wrong_bird/turnaround back views / not frightening | DONE (session 3), see note | v_wrong_bird_turnaround t2 (t1 rejected; original prompt kept in fix1211/logs/v_wrong_bird_turnaround.prompt1.bak). New prompt asked for four large views and wrong anatomy (not heraldic), with wrong_bird/poses as a palette-only ref. Result: four page-filling views (front, 3/4, side, back from behind showing the spine and the back of the skull). It reads as a gaunt, wrong corvid: bare-bone skull face, ember eye, head twisted on the neck in every view, heron-thin legs, ash-smoke feather tips, no gold or symbols. No scale figure, so the caption states the size (about 0.5 m standing, 1.2 m wingspan). OPEN: the new design (gaunt, long-legged) no longer matches the eagle-like wrong_bird/details, poses and expressions sheets. Archive `_archive/wrong_bird/turnaround.2026-12-11.jpg` |

Session 2 close (18:05): runner finished ("QUEUE COMPLETE", 18:03:50); no runner2.sh or Codex left running. No quota hit and no refusals. 17 of 19 v_ jobs installed; wild_man and wrong_bird are still open (see above). Code-only fixes are done: template motion notes on 14 sheets, the azarias swatch, and retouches on mugnaio, ruggero and tomas.

## 6. Re-check lost folders
PARTIAL: nuccio, nuccio_young, cecco_young, corrado, corrado_1300, anselm, acquasparta turnarounds viewed while adding rulers (cecco_young and acquasparta regenerated). details/poses sheets of these folders not re-checked.

## Open questions (cannot ask Jared)
- RESOLVED: Elias 16 = 1.763 m (5'9", Jared). README (incl. line 831 citation) and 02-characters-npcs line 11 now say 1.763 m.
- Proposed heights (not canon, labelled "proposed" on sheets): acquasparta 170, agnese 160, azarias 175, berta 155, bindo 172, giacomina 160, guidaccio 178, ruggero 183, vieri 174, cecco_young 150, costanza 115, remnant 170.
- Mira: README says 6 ≈ 1.15–1.20 m, 11 ≈ 1.40–1.45 m; rulers use 1.10 m and 1.40 m. Confirm.
- Landmark numbers on measurements.jpg are modelling targets (Drillis & Contini ratios); only head height measured from art (23.2 cm). Drawn arm span ≈ 0.87 × height vs target 1.0.
- Gemma / Corrado's widow / Lena distinguishing looks are my proposals; confirm.

## 5c. Session 3 (18:06–): Jared delegated the open decisions
| Item | Status | Evidence |
|---|---|---|
| Corrado scar side | DONE | Checked every corrado/ and corrado_1300/ sheet with zoomed head crops: the turnaround front, 3/4, side (right cheek toward the viewer) and T-pose heads, all 16 expression heads, both details head callouts and the poses faces. All show the scar on the character's RIGHT brow and cheek. One exception: the bare-head callout on corrado_1300/details had an extra slash on his LEFT forehead. It was inpainted (2 thin line masks plus grain → fix1211/stage/corr1300_details_fix.png, installed --raw; the archive from earlier today was kept). README lines 731, 938 and 952 now say right. No other Corrado scar side appears in docs/ or godot/docs. |
| Ruggero turnaround (plain mourning wool) | DONE | New job v2_ruggero_turnaround (t1, 18:13), built from the t_ruggero prompt with a "PLAIN MOURNING WOOL ONLY, no gold/embroidery/jewels/heraldry" correction and ruggero/details as the ref. Six figures: front, 3/4, side, 3/4 back, back and a true T-pose. Plain dark-brown wool, iron and leather belt, flat turnshoes, green child's cloak (not in the T-pose); the face matches details. Re-finished by finish_t.py with the code ruler at 183 cm (proposed). The earlier archive `_archive/ruggero/turnaround.2026-12-11.jpg` was kept. |
| Creature scale (README 803–805) | DONE | New fix1211/creature_scale.py works from the archived originals. It cuts out the grey human silhouette, erases it (plate_erase.py), re-pastes it at Elias-21 size (176.3 cm) relative to the creature's canon size on the same ground line, re-finishes the sheet, and adds the code ruler with labelled dashed lines (ruler.py: new ref_y/top_cm/extra/label_bg options). Gaoler: the old silhouette implied ~5 m and now reads 3.5 m. Asmodeus: ~5 m → 3.5 m. Hound: the old silhouette implied a 1.71 m human → 1.6 m shoulder; it now reads 0.9 m at the withers. No regeneration was needed. Earlier archives in `_archive/{gaoler,asmodeus,hound}/turnaround.2026-12-11.jpg` were kept. Zoomed checks: no ghost silhouette or patch, feet on the ground line. |
| Mira rulers 118 / 142 cm | DONE | finish_t.py heights changed 110→118 (mira_young) and 140→142 (mira); re-finished from the ruler-free T-pose generations out/t_mira_young_turnaround.png and out/t_mira3_turnaround.png. The Dec-8 archive originals predate the T-pose fix; using them would undo it. The archives (Dec 8) were kept. The dashed line sits at the crown in both sheets. |
| wrong_bird details/poses/expressions matched to the new canon turnaround | DONE | Isolated queue fix1211/wb (jobs from fix1211/mkjobs_wb.py; ref = the new turnaround art band without text, wb/refs/wrong_bird_turnaround_art.jpg). One runner (Q=…/fix1211/wb), 18:48–18:52, each sheet passed on try 1 (no retries). Full-res zoom review: same gaunt bone-skull crow in every figure, ember eyes, thin bare heron legs, 4 toes (3 forward, 1 back), exactly 2 wings/2 legs, no eagle/heraldic drift, no text/swatches/frames, no hands or crucifix (the old poses sheet had a floating hand with a cross). Installed with install_fix.py (code titles/captions; details gets palette + new hand-written LOOK_NOTES['wrong_bird'] motion notes): details (flight study with extra wing joint, head, eye, foot, 2 surface tiles, form/whole/crumble row), poses (10: idle, stalking walk, flight, lunging peck, talon dive, wind-up, recoil holy water, recoil holy light, stunned, banished), expressions (8 heads). Originals → `_archive/wrong_bird/{details,poses,expressions}.2026-12-11.jpg`. README wrong_bird motion notes updated to match the sheet + a canon-look line. |
| 'proposed' removed from ADOPTED heights (code only) | DONE | fix1211/unpropose.py. Captions repainted on the flat caption band and redrawn in the same font/size without "(proposed height)": ruggero (183 cm / 6'0"), acquasparta, agnese, azarias, berta, bindo, cecco_young, giacomina, guidaccio, vieri. Ruler labels "(proposed)" inpainted (template-matched, gold crown dashes redrawn in phase) on costanza (115 cm) and remnant (170 cm). Each zoom-checked at 2x: no ghost or seam. Installed --raw. These folders already had a 2026-12-11 archive (the pre-T-pose originals), which was kept; the immediate predecessors are in fix1211/stage/<f>_turn_preunprop.jpg. finish_t.py statuses 'proposed'→'adopted' and ruler_batch.py flags →False so re-finishes don't bring it back. README has no "proposed height" text. §4 table above still says "(proposed)" as history. |

### ADOPTED (Jared delegated, 11 Dec 2026)
- The proposed heights (§ heights table, including Ruggero 183 cm) are adopted as canon for the bible rulers.
- The Gemma, Lena and Corrado's widow looks (u_ series, LOOK_NOTES) are adopted.
- Berta 155 cm is adopted.
- Mira 6 = 118 cm and Mira 11 = 142 cm are adopted (inside the README ranges).
- The README stays hand-edited. `charts/index_bible.py` must not be run; it would rebuild README.md/coverage.json and wipe the manual edits (Elias 1.763 m, the Corrado scar on the right, etc.).
