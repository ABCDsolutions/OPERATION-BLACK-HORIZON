class_name Compass
extends RefCounted
## World convention: north is -Z, east is +X. Headings are degrees clockwise
## from north in [0, 360).

const CARDINALS := ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]


static func heading_from_forward(forward: Vector3) -> float:
	if Vector2(forward.x, forward.z).length_squared() < 0.000001:
		return 0.0
	return fposmod(rad_to_deg(atan2(forward.x, -forward.z)), 360.0)


static func heading_of(node: Node3D) -> float:
	return heading_from_forward(-node.global_transform.basis.z)


static func cardinal(heading: float) -> String:
	var idx := int(round(fposmod(heading, 360.0) / 45.0)) % 8
	return CARDINALS[idx]


## Bearing from [param from] to [param to], for objective markers (M6).
static func bearing(from: Vector3, to: Vector3) -> float:
	return heading_from_forward(to - from)
