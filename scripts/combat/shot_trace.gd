class_name ShotTrace
extends RefCounted
## What a straight shot hits (specs/stephens-reiver SR1). No help with aiming beyond a hand's width:
## this is the one class where landing the shot is the game. Pure maths, unit tested.


class Hit:
	extends RefCounted
	var index: int
	var at: Vector3
	var depth: float
	## It went through the head, or the top part of anything without one.
	var weak: bool


## Bodies as standing capsules: feet, height and radius in parallel lists. Nearest first.
static func all(origin: Vector3, dir: Vector3, reach: float, feet: PackedVector3Array, heights: PackedFloat32Array, radii: PackedFloat32Array, slack: float, weak_from: float) -> Array[Hit]:
	var out: Array[Hit] = []
	var end := origin + dir * reach
	for i in feet.size():
		var r := minf(radii[i], heights[i] * 0.5)
		var near := Geometry3D.get_closest_points_between_segments(origin, end, feet[i] + Vector3.UP * r, feet[i] + Vector3.UP * (heights[i] - r))
		if near[0].distance_to(near[1]) > r + slack:
			continue
		var h := Hit.new()
		h.index = i
		h.at = near[0]
		h.depth = (near[0] - origin).dot(dir)
		h.weak = near[0].y - feet[i].y >= heights[i] * weak_from
		out.append(h)
	out.sort_custom(func(a: Hit, b: Hit) -> bool: return a.depth < b.depth)
	return out
