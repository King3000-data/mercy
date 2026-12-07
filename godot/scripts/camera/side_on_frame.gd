extends RefCounted
## A horizontal path tangent determines azimuth, never elevation. Metres.
static func solve(rail: Rail, u: float, y: float, lateral: float) -> Dictionary:
	var focus := rail.pos(u, lateral, y + 2.15)
	return {"focus": focus, "eye": focus + rail.side(u) * 11.0 + Vector3.UP * 0.45, "fov": 38.0}
