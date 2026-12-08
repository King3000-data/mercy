#!/bin/bash
# build_sets2.sh <outroot>: neutral/blink/hud for the AI portraits (source px boxes on the unmirrored image).
# Crops are scaled to Elias's framing: eye spacing = 0.118 of crop width, eye line 0.254 down, eyes centred.
T=C:/Projects/Personal/Games/mercy/godot/assets/portraits/tools
D="C:/Users/Jared King/AppData/Local/hermes/cache/scratch/draw/gen"
O="$1"
L="--floor 0.035 --gamma 0.9 --mirror --nohurt"
py -3.12 $T/canva_set.py "$D/cut_mira.png" "$O/mira" --crop=163,-60,968,946 --hud 380,40,740,400 --eye 513,183,30,12 --eye 618,210,20,14 $L
py -3.12 $T/canva_set.py "$D/cut_tomas.png" "$O/tomas" --crop=272,-45,1013,881 --hud 460,40,820,400 --eye 597,175,19,6 --eye 687,205,15,6 $L
py -3.12 $T/canva_set.py "$D/cut_remnant.png" "$O/remnant" --crop=303,-40,1106,964 --hud 500,100,900,500 --eye 655,247,25,10 --eye 753,278,15,10 $L
py -3.12 $T/canva_set.py "$D/cut_corrado_v2.png" "$O/corrado" --crop=155,-80,900,852 --hud 350,40,710,400 --eye 480,186,17,6 --eye 577,209,12,5 $L
