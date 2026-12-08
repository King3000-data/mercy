#!/bin/bash
# build_halfbody.sh <outroot>: taller half-body portrait crops (BC ref: chest, arms, hands; head ~0.12 vh in game).
# Source-px boxes on the unmirrored cutouts; heads at the top, the crop runs down past the hands.
T=C:/Projects/Personal/Games/mercy/godot/assets/portraits/tools
D="C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw/gen"
C="C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw/canva"
O="$1"
L="--floor 0.035 --gamma 0.9 --mirror --nohurt --srcfade 0.03,0.04"
# DEMO (1295 prologue): Mira at about 6 (source/mira_6_gpt.png; cut: cutout.py --median 5 --robust 25).
# Framing matched to the other busts: crop width ~9.5x and HUD ~3.55x the eye distance, eye line ~20% from the top.
py -3.12 $T/canva_set.py "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/busts/cut_mira6.png" "$O/mira" --crop=45,-8,1105,1317 --hud 355,72,795,512 --eye 515,242,32,12 --eye 635,273,25,12 $L
py -3.12 $T/canva_set.py "$D/cut_tomas.png" "$O/tomas" --crop=37,-88,1178,1338 --hud 460,40,820,400 --eye 597,175,19,6 --eye 687,205,15,6 $L
py -3.12 $T/canva_set.py "$D/cut_remnant.png" "$O/remnant" --crop=-59,-86,1178,1460 --hud 500,100,900,500 --eye 655,247,25,10 --eye 753,278,15,10 $L
py -3.12 $T/canva_set.py "$D/cut_corrado_v2.png" "$O/corrado" --crop=-46,-123,1101,1311 --hud 350,40,710,400 --eye 480,186,17,6 --eye 577,209,12,5 $L
py -3.12 $T/canva_set.py "$D/cut_anselm.png" "$O/anselm" --crop=-40,-60,1160,1440 --hud 528,50,908,430 --eye 663,228,30,13 --eye 771,264,24,12 $L
# Nuccio at 10 (gate scene, 1295): source/nuccio_10_gpt.png (bible job a2_nuccio_young_portrait; cut: cutout.py --median 5 --robust 25).
py -3.12 $T/canva_set.py "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/busts/cut_nuccio10.png" "$O/nuccio" --crop=30,-30,1090,1295 --hud 410,40,850,480 --eye 573,220,27,10 --eye 690,240,27,10 $L
# Elias at canonical age 16 (source/elias_16_gpt.png, matches docs/character-bible/elias/model_target_approved.png;
# cut: cutout.py --ink 10 --robust 25 --thr 4). Mirrored like the _gpt set; keeps hud_hurt (player).
py -3.12 $T/canva_set.py "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/busts/cut_elias16_t4.png" "$O/elias" --crop=170,-40,1050,1060 --hud 450,50,770,370 --eye 570,185,25,10 --eye 660,182,17,10 --floor 0.035 --gamma 0.9 --mirror --srcfade 0.03,0.04
# LATER (main game, Lent 1300) variants, not used by the demo: Elias about 21 (bearded) and Mira about 11.
# Sources: source/elias_21_gpt.png, source/mira_11_gpt.png (cuts in scratch/charts/busts). Elias keeps hud_hurt (player).
py -3.12 $T/canva_set.py "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/busts/cut_elias21.png" "$O/elias_adult" --crop=152,-67,1082,1095 --hud 443,19,791,367 --eye 575,155,22,9 --eye 659,175,22,8 --floor 0.035 --gamma 0.9 --mirror --srcfade 0.03,0.04
py -3.12 $T/canva_set.py "C:/Users/Jared King/AppData/Local/hermes/cache/scratch/charts/busts/cut_mira11.png" "$O/mira_11" --crop=76,-35,1026,1152 --hud 331,17,771,457 --eye 503,190,25,11 --eye 600,215,22,11 $L
