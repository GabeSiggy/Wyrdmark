class_name CompassMath
extends RefCounted
## Where things go on the compass strip (town-compass spec TC1 to TC4). No scene nodes, so it is
## unit tested. North is -Z, east is +X. Angles are in degrees, clockwise from north.


static func heading(dir: Vector3) -> float:
	return rad_to_deg(atan2(dir.x, -dir.z))


## How far `to` lies to the right (+) or left (-) of where you look, from -180 to 180.
static func offset(look: float, from: Vector3, to: Vector3) -> float:
	return turn(look, heading(to - from))


static func turn(look: float, bearing: float) -> float:
	return wrapf(bearing - look, -180.0, 180.0)


## 1 in the middle of the strip, down to 0 at its ends. `fade` is the outer share that fades.
static func alpha(degrees: float, half_view: float, fade: float) -> float:
	return clampf((1.0 - absf(degrees) / half_view) / maxf(fade, 0.001), 0.0, 1.0)


## Whether a marker shows from this far: groups show far away, their members close by (TC4).
static func in_range(distance: float, from_metres: float, to_metres: float) -> bool:
	return distance >= from_metres and (to_metres <= 0.0 or distance < to_metres)


## For icons sorted nearest first: true for each one that a nearer icon covers. `gap` is the
## space an icon needs, in pixels.
static func covered(xs: Array[float], gap: float) -> Array[bool]:
	var out: Array[bool] = []
	for i in xs.size():
		var hidden := false
		for j in i:
			if not out[j] and absf(xs[i] - xs[j]) < gap:
				hidden = true
		out.append(hidden)
	return out
