class_name ReiverKit
extends RefCounted
## Grey stand-ins for Stephen's Reiver until there is real art (specs/stephens-reiver SR14): the long
## gun with its blade and the stone you look through, a hare mask, and the Crown.
## The gun lies along -Z with the grip upright in the hand, like the Captain's pistol.

const IRON := Color(0.13, 0.16, 0.19, 2 + Sculpt.Stuff.IRON)
const STEEL := Color(0.5, 0.56, 0.62, 2 + Sculpt.Stuff.IRON)
const WOOD := Color(0.16, 0.09, 0.055, 2 + Sculpt.Stuff.WOOD)
const BRASS := Color(0.5, 0.36, 0.17, 2 + Sculpt.Stuff.BRONZE)
const BONE := Color(0.62, 0.6, 0.54, 2 + Sculpt.Stuff.BONE)
const CLOTH := Color(0.1, 0.13, 0.1, 2 + Sculpt.Stuff.CLOTH)
const BLUE := Color(0.3, 0.6, 1.0)
const GUN_LENGTH := 1.15
const SHORT := 0.6

static var _made: Dictionary[String, ArrayMesh] = {}


static func _sculpt(id: String, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var s := Sculpt.new(1226)
		s.floor_dark = 0.0
		s.worn_edges = false
		draw.call(s)
		_made[id] = s.mesh(0.1, 1.4)
	return _made[id]


static func gun(short: bool) -> ArrayMesh:
	return _sculpt("twin" if short else "long", _draw_gun.bind(SHORT if short else GUN_LENGTH, short))


static func _draw_gun(s: Sculpt, long: float, short: bool) -> void:
	s.cyl(0.019, 0.022, 0.16, Vector3(0, -0.09, 0), WOOD, 12)
	var top := 0.105
	# The stock against the shoulder, and the wood under the barrel.
	if short:
		s.ball(Vector3(0.028, 0.03, 0.034), Vector3(0, -0.1, 0.01), BRASS)
	else:
		s.tube([Vector3(0, 0.07, 0.0), Vector3(0, 0.045, 0.14), Vector3(0, 0.01, 0.36)], 0.027, 0.045, WOOD, 10)
		s.box(Vector3(0.05, 0.13, 0.025), Vector3(0, 0.0, 0.37), BRASS)
	s.tube([Vector3(0, 0.078, 0.02), Vector3(0, 0.082, -long * 0.62)], 0.027, 0.02, WOOD, 10)
	s.tube([Vector3(0, top, 0.05), Vector3(0, top, -long)], 0.021, 0.0155, IRON, 12)
	for z: float in [0.03, -long * 0.3, -long * 0.6, -long + 0.01]:
		s.cyl(0.026, 0.026, 0.014, Vector3(0, top, z), BRASS, 14, Vector3(-90, 0, 0))
	# The breech and the hammer over it.
	s.ball(Vector3(0.024, 0.024, 0.03), Vector3(0, top, 0.05), BRASS, 0.0, 2)
	s.tube([Vector3(0.022, top - 0.01, 0.01), Vector3(0.026, top + 0.045, 0.04), Vector3(0.02, top + 0.05, 0.0)], 0.009, 0.006, STEEL, 7)
	s.tube([Vector3(0, 0.06, -0.09), Vector3(0, 0.005, -0.08), Vector3(0, 0.012, -0.02)], 0.005, 0.005, BRASS, 6)
	# The blade under the muzzle.
	var tip := -long - (0.2 if short else 0.3)
	for side: float in [-1, 1]:
		s.tri(Vector3(side * 0.007, top - 0.03, -long + 0.14), Vector3(side * 0.005, top - 0.095, -long + 0.05), Vector3(0, top - 0.04, tip), STEEL)
		s.tri(Vector3(0, top - 0.04, tip), Vector3(side * 0.005, top - 0.095, -long + 0.05), Vector3(side * 0.007, top - 0.03, -long + 0.14), STEEL)
	if short:
		return
	# The holed stone to look through, on two brass legs, with a blue gleam at its rim.
	s.tube([Vector3(0, top, -0.02), Vector3(0, top + 0.03, -0.02)], 0.009, 0.007, BRASS, 6)
	_ring(s, Vector3(0, top + 0.07, -0.02), 0.037, 0.0125, BONE)
	s.layer = Sculpt.Layer.GLOW
	_ring(s, Vector3(0, top + 0.07, -0.02), 0.025, 0.0022, BLUE)
	s.layer = Sculpt.Layer.SOLID


static func _ring(s: Sculpt, center: Vector3, radius: float, wire: float, tint: Color) -> void:
	var points := []
	for j in 21:
		points.append(center + Vector3.UP.rotated(Vector3.BACK, TAU * j / 20) * radius)
	s.tube(points, wire, wire, tint, 6)


static func mask() -> ArrayMesh:
	return _sculpt("mask", func(s: Sculpt) -> void:
		s.ball(Vector3(0.155, 0.19, 0.165), Vector3(0, 0.03, 0.02), CLOTH)
		s.ball(Vector3(0.1, 0.13, 0.075), Vector3(0, -0.005, -0.115), BONE)
		s.ball(Vector3(0.05, 0.045, 0.06), Vector3(0, -0.055, -0.175), BONE)
		for side: float in [-1, 1]:
			s.tube([Vector3(side * 0.05, 0.13, -0.05), Vector3(side * 0.085, 0.3, -0.02), Vector3(side * 0.12, 0.46, 0.07)], 0.032, 0.01, BONE, 7)
			s.layer = Sculpt.Layer.GLOW
			s.ball(Vector3(0.02, 0.011, 0.01), Vector3(side * 0.047, 0.02, -0.178), BLUE)
			s.layer = Sculpt.Layer.SOLID)


## Puts his things on the body everyone sees.
static func dress(rig: Skeleton3D, short: bool) -> void:
	_fit(rig, "head", "HareMask", mask())
	var held := _fit(rig, "weapon", "LongGun", gun(short))
	# On the body the weapon bone points along the blade.
	held.rotation_degrees.x = 90.0
	if short:
		_fit(rig, "hand_l", "SecondGun", gun(true)).rotation_degrees.x = 90.0


static func _fit(rig: Skeleton3D, bone: String, id: String, shape: Mesh) -> MeshInstance3D:
	var socket := BoneAttachment3D.new()
	socket.name = id + "Socket"
	rig.add_child(socket)
	socket.bone_name = bone
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = shape
	socket.add_child(part)
	return part


## The blue crown that hangs over an enemy. It grows with distance, so you can find it.
static func crown(foe: EnemyBase) -> Node3D:
	var c := Crown.new()
	c.mesh = _sculpt("crown", func(s: Sculpt) -> void:
		s.layer = Sculpt.Layer.GLOW
		var band := []
		for j in 25:
			band.append(Vector3(cos(TAU * j / 24), 0, sin(TAU * j / 24)) * 0.3)
		s.tube(band, 0.03, 0.03, BLUE, 6)
		for j in 7:
			var out := Vector3(cos(TAU * j / 7), 0, sin(TAU * j / 7)) * 0.3
			s.tube([out, out * 1.12 + Vector3.UP * (0.3 if j % 2 == 0 else 0.2)], 0.035, 0.004, BLUE, 5))
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.height = foe.body_height + 1.0
	foe.add_child(c)
	return c


class Crown:
	extends MeshInstance3D
	var height: float = 3.0

	func _process(_delta: float) -> void:
		var cam := get_viewport().get_camera_3d()
		var far := 1.0 if cam == null else clampf(cam.global_position.distance_to(global_position) / 10.0, 1.0, 3.5)
		global_basis = Basis(Vector3.UP, Game.time * 1.4).scaled(Vector3.ONE * far)
		position = Vector3(0, height + sin(Game.time * 2.5) * 0.06, 0)
