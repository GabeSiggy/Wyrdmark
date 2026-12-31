extends RefCounted
## Street Watch trial only. These are unoccupied plazas of the seed 29
## tenement plan (courts 1, 3 and 7). Build just after the houses.
const SEALS := [
	Vector3(-112, -14, 56),
	Vector3(-70, -14, -112),
	Vector3(70, -14, -84),
]
const STANDARDS := [Color("316662"), Color("803938"), Color("514973")]
const TRIM := Color("c79c63")

# The existing six-member formation extends 3.2 m along X and -3/+2 m
# along Z, before jitter. Reserve 12 by 10 m across each intersection.
const PACKS := [
	Vector2(-70, 25), Vector2(-98, 39), Vector2(-116, 87),
	Vector2(-70, -25), Vector2(-88, -39), Vector2(-88, -115),
	Vector2(60, -34), Vector2(70, -53), Vector2(40, -58), Vector2(49, -115),
]


static func build(level) -> void:
	var kit: LayoutKit = level.kit
	# A low stretch of ruined arcade just beyond the patrol's path.
	# Players can slip behind either end, or cut in towards the well.
	for post: Vector2 in [Vector2(32, 2), Vector2(103, 1), Vector2(156, 1), Vector2(198, 0), Vector2(255, 0), Vector2(306, 2), Vector2(345, 2)]:
		var angle := post.x
		var foot := LayoutKit.on_ring(Vector3.ZERO, 46, -angle, -14)
		var side := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(angle))
		_screen(kit, foot, side, 5.4, 3.6, STANDARDS[int(post.y)])
	# Break up the open street beneath the eastern roofs. The breaks in
	# successive rows alternate. Both the fast zigzag and flanks stay open.
	for line: Vector3 in [Vector3(47, -43, 11), Vector3(74, -43, 20),
			Vector3(55, -53, 16), Vector3(81, -53, 7),
			Vector3(44, -64, 12), Vector3(69, -64, 18)]:
		_screen(kit, Vector3(line.x, -14, line.y), Vector3.RIGHT, line.z, 3.3, STANDARDS[2])
	# Different orientations preserve the two principal alley mouths of
	# each square. Staggered crosswalls leave the centre free for the seal.
	for i in SEALS.size():
		var center: Vector3 = SEALS[i]
		var span: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT][i]
		var across := span.cross(Vector3.UP)
		for sign_: float in [-1, 1]:
			var foot := center + sign_ * (across * 5.5 + span * 2.5)
			_screen(kit, foot, span, 10, 3.9 if sign_ > 0 else 3.2, STANDARDS[i])
			Props.hanging(kit.s, foot + Vector3.UP * 3.0 + across * sign_ * .52, 2.1, 9, 1.4, LayoutKit.WEED)
	for p: Vector2 in PACKS:
		level._pack(Vector3(p.x, -14, p.y))


## Collision and the dressed stone are emitted together, before the
## campaign's WalkMap bake. Both sides carry the district colours.
static func _screen(kit: LayoutKit, foot: Vector3, along: Vector3, width: float, height: float, cloth: Color) -> void:
	var half := along * width * 0.5
	kit.wall(foot - half, foot + half, height, 1.0)
	var normal := along.cross(Vector3.UP)
	var turn := -rad_to_deg(atan2(along.z, along.x))
	for side: float in [-1, 1]:
		var at := foot + normal * side * .66 + Vector3.UP * (height - .18)
		Props.banner(kit.s, at, turn if side > 0 else turn + 180.0, 1.3, 2.1, cloth, TRIM)
