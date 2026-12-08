class_name EliasFaces
extends RefCounted
## Elias's HUD medallion faces: one painted set per moral look (docs/design/09 §14: light / neutral /
## dark / penitent) x health tier, plus an "ouch" hit frame per tier.
##   res://assets/portraits/elias/hud/young/<path>/<tier>.png and <tier>_ouch.png
## Tiers follow the HP ratio: healthy > 70 %, strained 40-70 %, distressed 15-40 %, critical < 15 %.
## Every lookup falls back gracefully (same path's neighbouring tier -> neutral path -> legacy hud.png),
## so a missing file never shows an empty medallion.

const PATHS := ["light", "neutral", "dark", "penitent"]
const TIERS := ["healthy", "strained", "distressed", "critical"]
const ROOT := "res://assets/portraits/elias/hud/young/%s/%s.png"
## Future main-game adult set uses this layout; the 1295 demo always defaults to young.
const AGE_ROOT := "res://assets/portraits/elias/hud/%s/%s/%s.png"
const LEGACY := "res://assets/portraits/elias/hud.png"
const LEGACY_HURT := "res://assets/portraits/elias/hud_hurt.png"
static var root := ROOT   ## overridable (tests point it at a missing folder to prove the fallback)
const LIGHT_AT := 0.3     ## soul meter above this reads as the light (grace / merciful) look
const DARK_AT := -0.3     ## below this: fallen / hardened (same threshold as Appearance.moral_state)


static func tier_for(ratio: float) -> String:
	if ratio > 0.70:
		return "healthy"
	if ratio >= 0.40:
		return "strained"
	if ratio >= 0.15:
		return "distressed"
	return "critical"


## Moral look from the soul meter (-1..1) and the turned-back (confessed after the dark road) flag.
static func path_for(meter: float, turned_back := false) -> String:
	if turned_back:
		return "penitent"
	if meter < DARK_AT:
		return "dark"
	if meter > LIGHT_AT:
		return "light"
	return "neutral"


## Live look from StoryState; an authored string flag "path" (light/neutral/dark/returning/penitent) wins.
static func current_path() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var ss: Node = tree.root.get_node_or_null("StoryState") if tree else null
	if ss == null or not ss.has_method("meter"):
		return "neutral"
	var forced = ss.flagv("path")
	if typeof(forced) == TYPE_STRING:
		var f := str(forced)
		if f == "returning":
			f = "penitent"
		if f in PATHS:
			return f
	return path_for(ss.meter(), ss.flag("turned_back"))


## Ordered candidate files for a face; first existing one wins.
static func candidates(path: String, tier: String, ouch := false) -> Array:
	if not path in PATHS:
		path = "neutral"
	if not tier in TIERS:
		tier = "healthy"
	var ti := TIERS.find(tier)
	var order: Array = [tier]
	for d in range(1, TIERS.size()):          # nearest tiers, healthier side first
		if ti - d >= 0:
			order.append(TIERS[ti - d])
		if ti + d < TIERS.size():
			order.append(TIERS[ti + d])
	var out: Array = []
	var paths: Array = [path] if path == "neutral" else [path, "neutral"]
	if ouch:
		for p in paths:
			for t in order:
				out.append(root % [p, t + "_ouch"])
		out.append(LEGACY_HURT)
	for p in paths:
		for t in order:
			out.append(root % [p, t])
	out.append(LEGACY)
	return out


static func resolve(path: String, tier: String, ouch := false) -> String:
	for c in candidates(path, tier, ouch):
		if ResourceLoader.exists(c):
			return c
	return ""
