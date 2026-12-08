#!/bin/bash
set -eu
cd "$(dirname "$0")"
[ ! -f HOLD ] || exit 4
# Freeze the approved reference for the batch. No age mixing mid-run.
py -3.12 -c "from PIL import Image;im=Image.open('C:/Projects/Personal/Games/mercy/docs/character-bible/elias/model_target_approved.png');im.crop((320,0,700,450)).convert('RGB').save('ref_young_model.jpg',quality=94)"
small() { py -3.12 -c "from PIL import Image;im=Image.open('$1').convert('RGB');im.thumbnail((768,768));im.save('$2',quality=92)"; }
for p in neutral light dark penitent; do
 for t in healthy strained distressed critical; do
  for v in '' _ouch; do
   n="${p}_${t}${v}"
   [ ! -f HOLD ] || exit 4
   [ ! -s "out/$n.png" ] || continue
   refs=(ref_young_model.jpg)
   if [ -n "$v" ]; then a="${p}_${t}"; elif [ "$t" != healthy ]; then a="${p}_healthy"; else a=''; fi
   if [ -n "$a" ]; then small "out/$a.png" "refs_$a.jpg"; refs+=("refs_$a.jpg"); fi
   bash generate.sh "$n" "prompts/$n.txt" "${refs[@]}" || exit $?
  done
 done
done
echo BATCH_DONE
