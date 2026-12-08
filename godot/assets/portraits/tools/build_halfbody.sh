#!/bin/bash
# build_halfbody.sh <outroot>: taller half-body portrait crops (BC ref: chest, arms, hands; head ~0.12 vh in game).
# Source-px boxes on the unmirrored cutouts; heads at the top, the crop runs down past the hands.
T=C:/Projects/Personal/Games/mercy/godot/assets/portraits/tools
D="C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw/gen"
C="C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw/canva"
O="$1"
L="--floor 0.035 --gamma 0.9 --mirror --nohurt --srcfade 0.03,0.04"
py -3.12 $T/canva_set.py "$D/cut_mira.png" "$O/mira" --crop=-55,-106,1185,1444 --hud 380,40,740,400 --eye 513,183,30,12 --eye 618,210,20,14 $L
py -3.12 $T/canva_set.py "$D/cut_tomas.png" "$O/tomas" --crop=37,-88,1178,1338 --hud 460,40,820,400 --eye 597,175,19,6 --eye 687,205,15,6 $L
py -3.12 $T/canva_set.py "$D/cut_remnant.png" "$O/remnant" --crop=-59,-86,1178,1460 --hud 500,100,900,500 --eye 655,247,25,10 --eye 753,278,15,10 $L
py -3.12 $T/canva_set.py "$D/cut_corrado_v2.png" "$O/corrado" --crop=-46,-123,1101,1311 --hud 350,40,710,400 --eye 480,186,17,6 --eye 577,209,12,5 $L
py -3.12 $T/canva_set.py "$D/cut_anselm.png" "$O/anselm" --crop=-40,-60,1160,1440 --hud 528,50,908,430 --eye 663,228,30,13 --eye 771,264,24,12 $L
# Elias (Canva): not mirrored (already faces the right way for the UI flip), keeps hud_hurt
py -3.12 $T/canva_set.py "$C/cut_r5.png" "$O/elias" --crop=-206,-70,2894,3805 --hud 590,200,1690,1300 --eye 1002,697,54,19 --eye 1250,669,52,18 --srcfade 0.03,0.04
