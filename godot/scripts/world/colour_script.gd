class_name ColourScript
extends RefCounted
## Per-area dusk colour script for the v0.1 slice (Round 2). Each key is the start of an area in
## rail metres; palettes blend over 12 m. Lit faces stay warm gold, shadows deep blue-violet.
## Round 3: key energy down ~15 % (no near-white plaster) and warmer, plum-leaning mid/shadow tones.
const AREAS := [
	# u, sun tint, sun energy, ambient (shadow) colour, sky mid colour
	[0.0,   Color(1.00, 0.70, 0.42), 1.32, Color(0.35, 0.30, 0.40), Color("b98a80")], # gate road: low gold sun
	[38.0,  Color(1.00, 0.72, 0.46), 1.30, Color(0.36, 0.30, 0.39), Color("b08a8e")], # via: honeyed stone
	[92.0,  Color(1.00, 0.66, 0.44), 1.26, Color(0.37, 0.29, 0.39), Color("a87e8c")], # piazza: rose-gold
	[160.0, Color(0.96, 0.58, 0.40), 1.2, Color(0.29, 0.25, 0.39), Color("8f7a98")], # lane: deeper dusk
	[200.0, Color(0.90, 0.52, 0.42), 1.25, Color(0.24, 0.22, 0.37), Color("6f6a92")], # Corrado: blue hour
]
const WALL := [0.0, Color(1.00, 0.72, 0.42), 1.38, Color(0.35, 0.31, 0.42), Color("bf9282")]

static func at(u: float, on_wall := false) -> Dictionary:
	if on_wall:
		return {"sun": WALL[1], "energy": WALL[2], "amb": WALL[3], "sky": WALL[4]}
	var a: Array = AREAS[0]
	var b: Array = AREAS[0]
	var t := 0.0
	for i in AREAS.size():
		if u >= float(AREAS[i][0]):
			a = AREAS[i]
			b = AREAS[mini(i + 1, AREAS.size() - 1)]
			t = clampf((u - (float(b[0]) - 12.0)) / 12.0, 0.0, 1.0) if b != a else 0.0
	return {
		"sun": (a[1] as Color).lerp(b[1], t), "energy": lerpf(a[2], b[2], t),
		"amb": (a[3] as Color).lerp(b[3], t), "sky": (a[4] as Color).lerp(b[4], t),
	}
