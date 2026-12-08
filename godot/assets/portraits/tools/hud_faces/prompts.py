"""Write prompt files for the Elias HUD face matrix. py -3.12 prompts.py"""
import os
os.makedirs("prompts", exist_ok=True)

ID = ("Elias, the SAME boy as in the first attached reference painting (head-and-shoulders crop of his approved portrait) (keep his exact face, hair and colouring): "
      "a lean 16-year-old Tuscan apprentice mason, clearly a teenager - youthful face, smooth young skin, NO stubble, NO beard, NO moustache, "
      "no wrinkles; dark brown eyes, strong straight dark brows, warm sun-browned skin with light freckles across the nose and cheeks, short thick curly tousled dark brown hair (ears visible), a slim neck and youthful jaw. "
      "Do not age him up.")
FRAME = ("Tight head-and-shoulders bust for a round game HUD medallion: face centred horizontally, head turned slightly toward the viewer's left "
         "in a gentle three-quarter view as in the reference, top of the hair just inside the top edge, eyes at about 40 percent of the image height, "
         "chin at about 70 percent, neck and the top of the shoulders/collar filling the bottom edge. No hands, no weapons in frame.")
STYLE = ("Hand-painted gothic action-game illustration exactly matching the reference's style: confident tapered black ink lines, cel shading in "
         "3-4 hard value bands, warm dusk key light from the viewer's left, a cool cyan rim light along the right edge of hair and shoulder. "
         "Moderate values, no crushed blacks. Plain flat dark muted slate-brown background with nothing in it. Believable Tuscany in the 1295 prologue "
         "with rich warm colour (nothing modern), fully human, no fantasy elements, no demonic features, no glowing eyes, no text, no border, no frame.")

PATH = {
    "light": ("LOOK - grace / merciful path: woad-navy hooded pilgrim cloak with an oatmeal linen hood lining worn around the neck, madder-red "
              "tunic neckline, pewter scallop-shell pilgrim badge pinned on his left breast near the bottom edge; hair washed and a little neater, "
              "face clean, clear steady compassionate eyes; light slightly warmer and brighter than the reference."),
    "neutral": ("LOOK - neutral / struggling path, exactly the reference costume: worn but kept woad-navy hooded pilgrim cloak with oatmeal hood "
                "lining around the neck, madder-red tunic neckline, pewter scallop-shell badge on his left breast near the bottom edge; "
                "guarded, tired eyes."),
    "dark": ("LOOK - fallen / hardened path (still fully human): the same woad-navy cloak and oatmeal hood lining but faded, frayed, torn and "
             "stained with brown mud and dark brown dirt (no red stains, no blood on the cloth); NO pilgrim badge (only loose threads where it was torn off); unwashed greasy hair, "
             "a grimy unwashed face (still beardless), a harder set jaw, cold wary eyes; light a little cooler and dimmer "
             "than the reference with deeper but never black shadows."),
    "penitent": ("LOOK - penitent / redemption path: a plain undyed coarse oatmeal-beige wool penitent's tunic with its hood down around the "
                 "neck, no cloak, no badge; the same dark brown hair cut shorter "
                 "(above the ears, still slightly tousled), beardless, an old healed pale scar across one cheekbone, a small faint grey "
                 "ash cross smudged on the forehead; humble, softened gaze; soft gentle warm light."),
}

CRIT_FACE = {
    "light": "eyes half-lidded yet still resolute, lips parted in a whispered prayer",
    "neutral": "eyes half-lidded but still defiant, jaw set",
    "dark": "eyes half-lidded with cold stubborn defiance, lip curled in a grim bared-teeth grimace",
    "penitent": "eyes half-lidded and lifted slightly upward, lips parted in a whispered prayer, quiet peaceful resolve",
}
HEALTHY_FACE = {
    "light": "calm, alert, kind but determined expression",
    "neutral": "alert, guarded, determined expression like the reference",
    "dark": "cold, hard, alert expression",
    "penitent": "calm, humble, steady expression",
}

def tier_text(path, tier):
    return {
        "healthy": f"CONDITION - healthy: uninjured, composed; {HEALTHY_FACE[path]}.",
        "strained": ("CONDITION - hurt (strained): jaw clenched tight, brows drawn together, a sheen of sweat on the brow and temples, "
                     "a small grazed scrape (no blood) on his left cheekbone, a little dirt, breathing hard through the nose."),
        "distressed": ("CONDITION - badly hurt (distressed): a small non-bloody scrape above the left brow, the "
                       "scrape on the cheekbone, gritted bared teeth, hair ragged and sweat-matted, smudges of dirt, exhausted bloodshot eyes "
                       "with dark circles. Non-bloody, child-friendly depiction, no gore."),
        "critical": ("CONDITION - near collapse (critical): pale greyish exhausted skin, a small non-bloody scrape on the brow and dry chapped lips, "
                     "a bruise on the cheekbone, hair plastered with sweat, head bowed slightly forward, "
                     f"{CRIT_FACE[path]}. Non-bloody, child-friendly depiction, no gore."),
    }[tier]

OUCH = ("EXPRESSION - a non-graphic wince of discomfort and exhaustion: eyes squeezed shut, mouth open slightly, "
        "brows knotted, head tilted slightly to the side. No violence or strike is depicted. Keep exactly the same boy, costume, lighting, background and "
        "framing as the second attached image; only the facial expression changes.")

for p in PATH:
    for t in ["healthy", "strained", "distressed", "critical"]:
        base = f"{ID} {PATH[p]} {tier_text(p, t)} {FRAME} {STYLE}"
        if t != "healthy":
            base += (" The second attached image is this path's healthy version of the same boy: keep the same costume, framing, scale and lighting; "
                     "only add the condition described.")
        open(f"prompts/{p}_{t}.txt", "w").write(base)
        open(f"prompts/{p}_{t}_ouch.txt", "w").write(f"{ID} {PATH[p]} {tier_text(p, t)} {OUCH} {STYLE}")
print(len(os.listdir("prompts")))
