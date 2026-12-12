# Elias 16 — Meshy multi-view inputs (11 Dec 2026)

- `front_tpose.png`, `side_tpose.png`, `back_tpose.png` — 1024x1024, same pose (true T-pose, palms down), same scale (5.177 px/cm; crown→sole = 176.3 cm / 5'9"), same ground line. Source: `mercy-workfiles/charts/fix1211/out/e6_elias16_meshyviews.png` (ChatGPT image generation), cropped in code by `fix1211/views.py`; neighbours removed with an inpainted background plate.
- `views.json` — source bbox and scale for each view.
- Measurements: `docs/character-bible/elias_young/measurements.jpg`. Turnaround with ruler: `docs/character-bible/elias_young/turnaround.jpg`.
- Known limits: drawn arm span is ~0.87 x height (anatomical target 1.0); in the side view the trowel and pouch read at his front hip. Fix those in modelling, not in the image.
