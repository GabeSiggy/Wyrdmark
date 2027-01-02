class_name ForestBodies
extends RefCounted
## The creatures of Glassmere, as joints with a shape on each: enemies and animals alike. Every kind is
## built once and shared, so a herd costs no more to make than one deer. All of them face -Z.

const DARK := Color("2c211a")
const LEGS: Array[StringName] = [&"fl", &"fr", &"bl", &"br"]
## kind -> Array of {id, parent, at, turn, mesh}
static var _made: Dictionary[StringName, Array] = {}
static var _coat: ShaderMaterial
static var _glass: StandardMaterial3D = _mirror()


## Animals with one smooth skin over their bones, made by tools/glassmere_beasts.py.
const SKINS := "res://assets/models/glassmere/%s.res"
const SKINNED: Array[StringName] = [&"deer", &"stag", &"fawn", &"fox", &"hare", &"owl"]
const FUR := preload("res://assets/models/glassmere/fur.gdshader")
const ANTLERS := {&"stag": 0.62}


## Hangs a creature on `root` with `joint(id, parent, at, turn)` (CharacterModel.joint, or the animals' own).
static func hang(root: Node3D, kind: StringName, joint: Callable) -> Dictionary[StringName, Node3D]:
	if kind in SKINNED:
		return _hang_skin(root, kind, joint)
	if not _made.has(kind):
		_made[kind] = _build(kind)
	var joints: Dictionary[StringName, Node3D] = {}
	for p: Dictionary in _made[kind]:
		var j: Node3D = joint.call(p.id, joints.get(p.parent, root), p.at, p.turn)
		joints[p.id] = j
		if p.mesh != null:
			var shown := MeshInstance3D.new()
			shown.mesh = p.mesh
			if kind == &"reflection":
				shown.material_override = _glass
			j.add_child(shown)
	return joints


static func _build(kind: StringName) -> Array:
	var parts: Array = []
	match kind:
		&"briar_hound": _hound(parts)
		&"stilled": _person(parts, Color("4c4540"), Color("8f867a"), &"")
		&"stilled1": _person(parts, Color("463229"), Color("8a8176"), &"")
		&"stilled2": _person(parts, Color("454d40"), Color("8a8377"), &"")
		&"cinder_folk": _person(parts, Color("2a211d"), Color("1b1512"), &"burnt")
		&"reflection": _person(parts, Color("3d5050"), Color("9fb4b0"), &"glass")
		&"picker": _picker(parts)
		&"kite_crow": _bird(parts, 1.0, Color("1c1a1e"), Color("232026"), Color("b0782f"))
		&"bird": _bird(parts, 0.17, Color("3a2b22"), Color("4a382b"), Color("c98a3a"))
		&"bat": _bat(parts)
		&"fish": _fish(parts)
	return parts


## Dark still water in the shape of someone.
static func _mirror() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6f8a8a")
	m.metallic = 0.92
	m.roughness = 0.14
	m.rim_enabled = true
	m.rim = 0.8
	return m


static func _part(parts: Array, id: StringName, parent: StringName, at: Vector3, s: Sculpt = null, turn: Vector3 = Vector3.ZERO) -> void:
	parts.append({"id": id, "parent": parent, "at": at, "turn": turn, "mesh": s.mesh() if s != null else null})


static func _fur() -> ShaderMaterial:
	if _coat == null:
		_coat = ShaderMaterial.new()
		_coat.shader = FUR
		_coat.set_shader_parameter(&"grain", load(Sculpt.GRAIN))
	return _coat


## The bones are the same joints as everyone else's. ForestSkin bends the skin after them.
static func _hang_skin(root: Node3D, kind: StringName, joint: Callable) -> Dictionary[StringName, Node3D]:
	var mesh: ArrayMesh = load(SKINS % kind)
	var joints: Dictionary[StringName, Node3D] = {}
	var skin := ForestSkin.new()
	for b: Dictionary in mesh.get_meta(&"bones"):
		var at := Vector3(b.at[0], b.at[1], b.at[2])
		var j: Node3D = joint.call(StringName(b.id), joints.get(StringName(b.parent), root), at, Vector3.ZERO)
		joints[StringName(b.id)] = j
		skin.joints.append(j)
		skin.add_bone(b.id)
		var k := skin.get_bone_count() - 1
		if b.parent != "":
			skin.set_bone_parent(k, skin.find_bone(b.parent))
		skin.set_bone_rest(k, Transform3D(Basis.IDENTITY, at))
		skin.set_bone_pose_position(k, at)
	root.add_child(skin)
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = _fur()
	skin.add_child(shown)
	shown.skeleton = NodePath("..")
	shown.skin = skin.create_skin_from_rest_transforms()
	# Eyes, and a stag's crown, ride on the head.
	if not _made.has(kind):
		var s := _soft(3)
		var head := Vector3.ZERO
		for b: Dictionary in mesh.get_meta(&"bones"):
			if b.id in ["torso", "neck", "head"]:
				head += Vector3(b.at[0], b.at[1], b.at[2])
		s.stuff = Sculpt.Stuff.WAX
		for e: Array in mesh.get_meta(&"eyes"):
			s.ball(Vector3.ONE * float(mesh.get_meta(&"eye")), Vector3(e[0], e[1], e[2]) - head, Color("0d0807"), 0.0, 2)
			if kind == &"owl":
				s.layer = Sculpt.Layer.GLOW
				s.ball(Vector3.ONE * 0.0085, Vector3(e[0], e[1] + 0.002, e[2] - 0.0145) - head, Color(1.5, 0.8, 0.2), 0.0, 1)
				s.layer = Sculpt.Layer.SOLID
		if ANTLERS.has(kind):
			var c: Array = mesh.get_meta(&"crown")
			for side: float in [-1.0, 1.0]:
				CourtProps.antler(s, Vector3(c[0] + side * 0.04, c[1], c[2] + 0.02) - head, side, ANTLERS[kind])
		_made[kind] = [{"mesh": s.mesh()}]
	var extra := MeshInstance3D.new()
	extra.mesh = _made[kind][0].mesh
	joints[&"head"].add_child(extra)
	return joints


static func _soft(seed_value: int) -> Sculpt:
	var s := Sculpt.new(seed_value)
	s.stuff = Sculpt.Stuff.CLOTH
	s.floor_dark = 0.0
	s.jitter = 0.03
	return s


static func _eyes(s: Sculpt, at: Vector3, r: float, color: Color) -> void:
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3.ONE * r, Vector3(at.x * side, at.y, at.z), color, 0.0, 1)
	s.layer = Sculpt.Layer.SOLID


# ------------------------------------------------------------ four legs

static func _legs(parts: Array, leg: float, wide: float, far: float, thick: float, shin: float, coat: Color, sock: Color) -> void:
	for id in LEGS:
		var side := 1.0 if String(id).ends_with("r") else -1.0
		var back := String(id).begins_with("b")
		var knee := Vector3(0, -leg * 0.46, leg * (0.1 if back else 0.02))
		var s := _soft(5)
		s.stuff = Sculpt.Stuff.BARK
		s.tube([Vector3(0, thick * 0.5, 0), Vector3(0, -leg * 0.18, -leg * (0.06 if back else 0.0)), knee], thick * (1.15 if back else 0.9), shin * 1.5, coat, 9)
		_part(parts, StringName("leg_" + id), &"torso", Vector3(side * wide, 0, far if back else -far), s)
		s = _soft(6)
		s.stuff = Sculpt.Stuff.BARK
		var foot := Vector3(0, -leg * 0.56, -leg * (0.1 if back else 0.02))
		s.ball(Vector3.ONE * shin * 1.55, Vector3.ZERO, coat, 0.0, 1)
		s.tube([Vector3.ZERO, foot * 0.7, foot], shin * 1.25, shin, sock, 7)
		s.tube([foot, foot + Vector3(0, -shin * 1.1, -shin * 1.6)], shin * 1.15, shin * 1.3, Color("1c1512"), 6)
		_part(parts, StringName("shin_" + id), StringName("leg_" + id), knee, s)


static func _thorns(s: Sculpt, from: Vector3, to: Vector3, count: int, size: float, out: Vector3) -> void:
	for i in count:
		var at := from.lerp(to, (i + 0.5) / count)
		var way := (out + Vector3(s.rng.randf_range(-0.8, 0.8), 0, s.rng.randf_range(0.2, 0.9))).normalized()
		s.tube([at, at + way * size * s.rng.randf_range(0.7, 1.4)], size * 0.13, 0.004, Color("7a3324"), 4)


static func _hound(parts: Array) -> void:
	var s := _soft(11)
	s.stuff = Sculpt.Stuff.BARK
	# Three stems wound round each other: you can see through it.
	for k in 4:
		var path: Array = []
		for i in 9:
			var t := i / 8.0
			var a := k * TAU / 4.0 + t * 3.4
			var r := 0.19 * (0.55 + 0.75 * sin(PI * clampf(t * 0.8 + 0.2, 0.0, 1.0)))
			path.append(Vector3(cos(a) * r, sin(a) * r * 1.15 + 0.1 * (1.0 - t), t * 1.35 - 0.68))
		s.tube(path, 0.115, 0.075, s.vary(DARK, 0.2), 8)
	s.ball(Vector3(0.15, 0.17, 0.4), Vector3(0, 0.04, -0.15), Color("1a110d"), 0.15, 2)
	_thorns(s, Vector3(0, 0.25, -0.6), Vector3(0, 0.16, 0.6), 13, 0.24, Vector3.UP)
	_part(parts, &"torso", &"", Vector3(0, 0.86, 0), s)
	s = _soft(12)
	s.stuff = Sculpt.Stuff.BARK
	for k in 3:
		var a := k * TAU / 3.0
		var o := Vector3(cos(a), sin(a), 0) * 0.08
		s.tube([o + Vector3(0, 0, 0.12), o * 1.3 + Vector3(0, 0.12, -0.2), o * 0.5 + Vector3(0, 0.2, -0.42)], 0.1, 0.07, s.vary(DARK, 0.2), 7)
	_thorns(s, Vector3(0, 0.15, 0.0), Vector3(0, 0.32, -0.36), 6, 0.2, Vector3.UP)
	_part(parts, &"neck", &"torso", Vector3(0, 0.1, -0.6), s)
	s = _soft(13)
	s.stuff = Sculpt.Stuff.BARK
	s.ball(Vector3(0.14, 0.13, 0.2), Vector3(0, 0.02, -0.04), DARK, 0.14, 2)
	s.tube([Vector3(0, 0.03, -0.14), Vector3(0, 0.0, -0.34), Vector3(0, -0.02, -0.52)], 0.1, 0.045, DARK, 8)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.09, 0.08, 0.06), Vector3(side * 0.2, 0.24, 0.2), Vector3(side * 0.17, 0.38, 0.34)], 0.055, 0.005, DARK, 5)
		for i in 5:
			var at := Vector3(side * 0.055, -0.05, -0.28 - i * 0.05)
			s.tube([at, at + Vector3(0, -0.07, 0)], 0.013, 0.002, Color("cfc2a4"), 4)
	_eyes(s, Vector3(0.085, 0.07, -0.19), 0.028, Color(3.2, 1.3, 0.3))
	_part(parts, &"head", &"neck", Vector3(0, 0.2, -0.42), s)
	s = _soft(14)
	s.stuff = Sculpt.Stuff.BARK
	s.tube([Vector3.ZERO, Vector3(0.02, -0.14, -0.14), Vector3(0, -0.02, -0.42)], 0.04, 0.035, DARK, 6)
	_part(parts, &"jaw", &"head", Vector3(0, -0.05, -0.06), s)
	s = _soft(15)
	s.stuff = Sculpt.Stuff.BARK
	s.tube([Vector3.ZERO, Vector3(0.04, 0.12, 0.32), Vector3(0, 0.42, 0.62)], 0.06, 0.008, DARK, 6)
	_thorns(s, Vector3(0, 0.05, 0.1), Vector3(0, 0.34, 0.54), 5, 0.13, Vector3.UP)
	_part(parts, &"tail", &"torso", Vector3(0, 0.08, 0.64), s)
	_legs(parts, 0.84, 0.17, 0.5, 0.12, 0.034, DARK, Color("3c2419"))


# ------------------------------------------------------------ people, more or less

static func _person(parts: Array, robe: Color, skin: Color, odd: StringName) -> void:
	var s := _soft(21)
	var stone := odd == &""
	s.stuff = Sculpt.Stuff.BARK if odd == &"burnt" else Sculpt.Stuff.STONE if stone else s.stuff
	# A skirt with folds: tubes of cloth round a cone, longer on one side, so the hem is ragged.
	s.lathe([Vector2(0.27, 0.16), Vector2(0.25, 0.45), Vector2(0.19, 0.9), Vector2(0.17, 1.0)], Vector3(0, -0.98, 0), robe.darkened(0.25), 14)
	for i in 15:
		var a := TAU * i / 15.0
		var out := Vector3(cos(a), 0, sin(a) * 0.85)
		var hem := s.rng.randf_range(-0.97, -0.8)
		s.tube([out * 0.17 + Vector3(0, 0.02, 0), out * 0.23 + Vector3(0, -0.45, 0), out * s.rng.randf_range(0.3, 0.37) + Vector3(0, hem, 0.05)], 0.055, 0.05, s.vary(robe, 0.16), 6)
	_part(parts, &"hips", &"", Vector3(0, 0.98, 0), s)
	s = _soft(22)
	s.stuff = Sculpt.Stuff.BARK if odd == &"burnt" else Sculpt.Stuff.STONE if stone else s.stuff
	s.pen = Transform3D(Basis.from_scale(Vector3(1.15, 1.0, 0.8)), Vector3.ZERO)
	s.lathe([Vector2(0.17, 0), Vector2(0.16, 0.16), Vector2(0.21, 0.36), Vector2(0.2, 0.46), Vector2(0.09, 0.55), Vector2(0.075, 0.6)], Vector3.ZERO, robe, 14)
	s.pen = Transform3D.IDENTITY
	if stone:
		# A shawl across the shoulders, and leaves that settled on them long ago.
		s.tube([Vector3(-0.26, 0.4, 0.02), Vector3(-0.1, 0.5, -0.12), Vector3(0.14, 0.34, -0.17), Vector3(0.2, 0.05, -0.15)], 0.075, 0.05, Color("7a4a30"), 8)
		s.tube([Vector3(0.26, 0.4, 0.02), Vector3(0, 0.46, 0.14), Vector3(-0.26, 0.4, 0.02)], 0.08, 0.075, Color("7a4a30"), 8)
		for i in 9:
			s.ball(Vector3(0.055, 0.008, 0.035), Vector3(s.rng.randf_range(-0.24, 0.24), s.rng.randf_range(0.46, 0.52), s.rng.randf_range(-0.1, 0.12)), Color("b5602a"), 0.0, 1, Vector3(s.rng.randf_range(-25, 25), i * 50.0, 0))
	elif odd == &"burnt":
		s.layer = Sculpt.Layer.GLOW
		for i in 26:
			var a := i * 2.4
			var at := Vector3(cos(a) * 0.215, 0.03 + i * 0.016, sin(a) * 0.15)
			var along := Vector3(-sin(a), 0, cos(a)) * s.rng.randf_range(-0.05, 0.05)
			s.tube([at, at + along + Vector3(0, 0.05, 0), at - along * 0.4 + Vector3(0, 0.1, 0)], 0.007, 0.002, Color(1.9, 0.42, 0.06), 4)
		s.layer = Sculpt.Layer.SOLID
	_part(parts, &"torso", &"hips", Vector3.ZERO, s)
	s = _soft(23)
	if odd == &"burnt":
		s.stuff = Sculpt.Stuff.BARK
	else:
		s.stuff = Sculpt.Stuff.STONE if stone else Sculpt.Stuff.WAX
	s.ball(Vector3(0.095, 0.125, 0.11), Vector3(0, 0.1, 0), skin, 0.03, 2)
	s.tube([Vector3(0, -0.06, 0.02), Vector3(0, 0.05, 0.0)], 0.055, 0.05, skin, 8)
	s.ball(Vector3(0.016, 0.03, 0.03), Vector3(0, 0.095, -0.108), skin.darkened(0.08), 0.0, 1)
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.024, 0.017, 0.016), Vector3(side * 0.04, 0.122, -0.094), Color("14100e"), 0.0, 1)
	s.ball(Vector3(0.03, 0.022 if stone else 0.008, 0.014), Vector3(0, 0.03, -0.096), Color("14100e"), 0.0, 1)
	if odd == &"burnt":
		_eyes(s, Vector3(0.04, 0.122, -0.108), 0.011, Color(4.0, 1.5, 0.3))
	elif stone:
		s.ball(Vector3(0.125, 0.135, 0.13), Vector3(0, 0.135, 0.035), robe.darkened(0.1), 0.05, 2)
		s.tube([Vector3(0, 0.24, 0.1), Vector3(0, 0.05, 0.17), Vector3(0, -0.12, 0.12)], 0.1, 0.1, robe.darkened(0.1), 9)
	else:
		for i in 9:
			var a := TAU * i / 9.0
			s.tube([Vector3(cos(a) * 0.09, 0.19, sin(a) * 0.1), Vector3(cos(a) * 0.15, 0.3 + 0.07 * sin(i * 2.3), sin(a) * 0.15)], 0.016, 0.002, Color("2c211a"), 4)
	_part(parts, &"head", &"torso", Vector3(0, 0.6, 0), s)
	for id: String in ["l", "r"]:
		var side := 1.0 if id == "r" else -1.0
		s = _soft(24)
		s.stuff = Sculpt.Stuff.BARK if odd == &"burnt" else Sculpt.Stuff.STONE if stone else s.stuff
		s.tube([Vector3.ZERO, Vector3(side * 0.05, -0.16, 0.01), Vector3(side * 0.03, -0.31, 0)], 0.075, 0.058, robe, 9)
		_part(parts, StringName("arm_" + id), &"torso", Vector3(side * 0.21, 0.42, 0), s, Vector3(12, 0, side * 6))
		s = _soft(25)
		s.stuff = Sculpt.Stuff.BARK if odd == &"burnt" else Sculpt.Stuff.STONE if stone else s.stuff
		s.tube([Vector3.ZERO, Vector3(0, -0.15, -0.02), Vector3(0, -0.24, -0.03)], 0.06, 0.065 if stone else 0.04, robe, 9)
		s.stuff = Sculpt.Stuff.STONE if stone else s.stuff
		s.ball(Vector3(0.032, 0.045, 0.02), Vector3(0, -0.29, -0.03), skin, 0.0, 1)
		for f in 4:
			var x := (f - 1.5) * 0.016
			s.tube([Vector3(x, -0.32, -0.03), Vector3(x * 1.5, -0.375, -0.045), Vector3(x * 1.6, -0.42, -0.07)], 0.009, 0.005, skin, 5)
		_part(parts, StringName("hand_" + id), StringName("arm_" + id), Vector3(side * 0.03, -0.31, 0), s, Vector3(28, 0, 0))


## A stilt-walker with a long hook, 3.5 m with the hat.
static func _picker(parts: Array) -> void:
	_part(parts, &"hips", &"", Vector3(0, 1.95, 0))
	var s := _soft(31)
	s.lathe([Vector2(0.33, -0.12), Vector2(0.28, 0.1), Vector2(0.2, 0.5), Vector2(0.27, 0.92), Vector2(0.11, 1.08)], Vector3.ZERO, Color("6a5a3a"), 14)
	for i in 12:
		var a := TAU * i / 12.0
		s.tube([Vector3(cos(a) * 0.27, 0.12, sin(a) * 0.27), Vector3(cos(a) * 0.34, -0.14, sin(a) * 0.34), Vector3(cos(a) * 0.36, -0.36 - 0.1 * sin(i * 2.0), sin(a) * 0.36)], 0.06, 0.035, s.vary(Color("5b4c31"), 0.18), 5)
	# A basket on its back, with apples that never roll out.
	s.stuff = Sculpt.Stuff.HAY
	s.lathe([Vector2(0.17, 0), Vector2(0.25, 0.3), Vector2(0.27, 0.52)], Vector3(0, 0.42, 0.34), Color("8a6c38"), 12)
	s.stuff = Sculpt.Stuff.WAX
	for i in 8:
		s.ball(Vector3.ONE * 0.075, Vector3(cos(i * 2.4) * 0.14, 0.95 + (i % 3) * 0.04, 0.34 + sin(i * 2.4) * 0.14), Color("8e2a1c"), 0.0, 1)
	_part(parts, &"torso", &"hips", Vector3.ZERO, s)
	s = _soft(32)
	s.ball(Vector3(0.15, 0.2, 0.16), Vector3(0, 0.12, 0), Color("57482f"), 0.05, 2)
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3(0.03, 0.03, 0.02), Vector3(side * 0.055, 0.15, -0.145), Color("0f0b08"), 0.0, 1)
	s.stuff = Sculpt.Stuff.HAY
	s.lathe([Vector2(0.52, 0), Vector2(0.44, 0.07), Vector2(0.17, 0.12), Vector2(0.13, 0.27), Vector2(0.02, 0.3)], Vector3(0, 0.22, 0), Color("8a6c38"), 18)
	s.ball(Vector3(0.5, 0.02, 0.5), Vector3(0, 0.215, 0), Color("57431f"), 0.0, 2)
	_part(parts, &"head", &"torso", Vector3(0, 1.08, -0.02), s)
	for id: String in ["l", "r"]:
		var side := 1.0 if id == "r" else -1.0
		s = _soft(33)
		s.stuff = Sculpt.Stuff.BARK
		s.tube([Vector3.ZERO, Vector3(side * 0.06, -1.0, 0.02), Vector3(side * 0.12, -1.95, 0)], 0.06, 0.042, Color("4b372a"), 7)
		s.stuff = Sculpt.Stuff.ROPE
		for k in 3:
			s.tube([Vector3(side * 0.02 - 0.08, -0.35 - k * 0.07, 0), Vector3(side * 0.02, -0.35 - k * 0.07, -0.08), Vector3(side * 0.02 + 0.08, -0.35 - k * 0.07, 0)], 0.02, 0.02, Color("a98a58"), 5)
		_part(parts, StringName("leg_" + id), &"hips", Vector3(side * 0.18, 0, 0), s, Vector3(0, 0, side * 5))
		s = _soft(34)
		s.tube([Vector3.ZERO, Vector3(side * 0.16, -0.3, -0.08), Vector3(side * 0.1, -0.52, -0.3), Vector3(0, -0.56, -0.56)], 0.085, 0.045, Color("57482f"), 8)
		if id == "r":
			s.stuff = Sculpt.Stuff.WOOD
			s.tube([Vector3(0, -1.7, -0.4), Vector3(0, -0.5, -0.58), Vector3(0, 1.1, -0.72)], 0.032, 0.026, Color("5b4430"), 7)
			s.stuff = Sculpt.Stuff.IRON
			s.tube([Vector3(0, 1.05, -0.72), Vector3(0, 1.45, -0.8), Vector3(0, 1.55, -1.12), Vector3(0, 1.28, -1.36), Vector3(0, 1.08, -1.3)], 0.036, 0.008, Color("3b3a3c"), 7)
		_part(parts, StringName("arm_" + id), &"torso", Vector3(side * 0.26, 0.9, 0), s)


# ------------------------------------------------------------ wings and fins

static func _feather(s: Sculpt, root: Vector3, tip: Vector3, wide: float, color: Color) -> void:
	var along := tip - root
	var side := along.cross(Vector3.UP).normalized() * wide
	var mid := root.lerp(tip, 0.6) + Vector3.UP * wide * 0.25
	for flip: bool in [false, true]:
		var c: Array[Vector3] = [root, mid - side, tip, mid + side]
		if flip:
			c.reverse()
		s.tri(c[0], c[1], c[2], color)
		s.tri(c[0], c[2], c[3], color)


static func _bird(parts: Array, k: float, body: Color, wing: Color, beak: Color) -> void:
	var s := _soft(41)
	s.ball(Vector3(0.17, 0.16, 0.38) * k, Vector3.ZERO, body, 0.04, 2)
	for i in 5:
		_feather(s, Vector3((i - 2) * 0.03, 0.0, 0.28) * k, Vector3((i - 2) * 0.13, 0.02, 0.86 - absf(i - 2.0) * 0.05) * k, 0.06 * k, s.vary(wing, 0.15))
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.07, -0.1, 0.05) * k, Vector3(side * 0.08, -0.3, 0.02) * k, Vector3(side * 0.08, -0.31, -0.1) * k], 0.016 * k, 0.01 * k, beak.darkened(0.4), 4)
	_part(parts, &"torso", &"", Vector3(0, 0.34 * k, 0), s)
	s = _soft(42)
	s.ball(Vector3(0.115, 0.115, 0.14) * k, Vector3(0, 0.05, -0.06) * k, body, 0.03, 2)
	s.tube([Vector3(0, 0.04, -0.17) * k, Vector3(0, 0.03, -0.29) * k, Vector3(0, -0.03, -0.38) * k], 0.048 * k, 0.006 * k, beak, 6)
	_eyes(s, Vector3(0.085, 0.08, -0.12) * k, 0.018 * k, Color(1.6, 0.9, 0.3) if k > 0.5 else Color("0c0908"))
	_part(parts, &"head", &"torso", Vector3(0, 0.1, -0.32) * k, s)
	for id: String in ["l", "r"]:
		var side := 1.0 if id == "r" else -1.0
		s = _soft(43)
		s.tube([Vector3.ZERO, Vector3(side * 0.34, 0.04, -0.09) * k, Vector3(side * 0.66, 0.02, 0.0) * k], 0.055 * k, 0.025 * k, body, 6)
		for i in 7:
			_feather(s, Vector3(side * (0.06 + i * 0.1), 0.01, -0.02) * k, Vector3(side * (0.1 + i * 0.12), -0.01, 0.46 - i * 0.012) * k, 0.065 * k, s.vary(wing, 0.16))
		_part(parts, StringName("wing_" + id), &"torso", Vector3(side * 0.12, 0.08, -0.12) * k, s)
		s = _soft(44)
		for i in 6:
			_feather(s, Vector3(side * i * 0.03, 0, 0.0) * k, Vector3(side * (0.18 + i * 0.13), 0.01, 0.5 - i * 0.1) * k, 0.055 * k, s.vary(wing.darkened(0.15), 0.16))
		_part(parts, StringName("tip_" + id), StringName("wing_" + id), Vector3(side * 0.66, 0.02, 0.0) * k, s)


static func _bat(parts: Array) -> void:
	var s := _soft(61)
	s.ball(Vector3(0.03, 0.03, 0.055), Vector3.ZERO, Color("241a17"), 0.0, 1)
	for side: float in [-1.0, 1.0]:
		s.tube([Vector3(side * 0.015, 0.02, -0.045), Vector3(side * 0.022, 0.06, -0.045)], 0.012, 0.002, Color("241a17"), 4)
	_part(parts, &"torso", &"", Vector3.ZERO, s)
	for id: String in ["l", "r"]:
		var side := 1.0 if id == "r" else -1.0
		s = _soft(62)
		for i in 3:
			_feather(s, Vector3(0, 0, -0.01), Vector3(side * (0.24 - i * 0.05), 0, 0.0 + i * 0.065), 0.035, Color("2c201c"))
		_part(parts, StringName("wing_" + id), &"torso", Vector3(side * 0.02, 0.01, 0), s)


static func _fish(parts: Array) -> void:
	var s := _soft(71)
	s.stuff = Sculpt.Stuff.WAX
	s.pen = Transform3D(Basis.from_scale(Vector3(0.55, 1.0, 1.0)), Vector3.ZERO)
	s.lathe([Vector2(0.004, 0), Vector2(0.045, 0.06), Vector2(0.066, 0.16), Vector2(0.05, 0.28), Vector2(0.018, 0.38)], Vector3(0, 0, -0.2), Color("8a7a52"), 10, Vector3(90, 0, 0))
	s.pen = Transform3D.IDENTITY
	_feather(s, Vector3(0, 0.05, -0.05), Vector3(0, 0.12, 0.08), 0.03, Color("a5522a"))
	_part(parts, &"torso", &"", Vector3.ZERO, s)
	s = _soft(72)
	s.stuff = Sculpt.Stuff.WAX
	for up: float in [-1.0, 1.0]:
		for flip: bool in [false, true]:
			var c: Array[Vector3] = [Vector3.ZERO, Vector3(0, up * 0.075, 0.12), Vector3(0, up * 0.01, 0.07)]
			if flip:
				c.reverse()
			s.tri(c[0], c[1], c[2], Color("a5522a"))
	_part(parts, &"tail", &"torso", Vector3(0, 0, 0.17), s)


# ------------------------------------------------------------ how they move

## Legs for a walk, a trot or a gallop. `turns` counts steps, `hard` is 0 standing to 1 at a full run.
static func stride(joints: Dictionary, turns: float, hard: float, gallop: bool) -> void:
	for id in LEGS:
		var leg: Node3D = joints.get(StringName("leg_" + id))
		if leg == null:
			return
		var back := String(id).begins_with("b")
		var right := String(id).ends_with("r")
		# A trot moves opposite corners together. A gallop throws the front pair, then the back pair.
		var lag := ((0.5 if back else 0.0) + (0.1 if right else 0.0)) if gallop else (0.5 if back != right else 0.0)
		var a := (turns + lag) * TAU
		leg.rotation.x = sin(a) * (0.25 + 0.45 * hard) * minf(1.0, hard * 4.0)
		var shin: Node3D = joints[StringName("shin_" + id)]
		shin.rotation.x = (0.6 if back else -1.0) * maxf(0.0, cos(a)) * (0.35 + 0.85 * hard) * minf(1.0, hard * 4.0)


## Wings: `beat` counts beats, `wide` is 0 folded to 1 spread.
static func flap(joints: Dictionary, beat: float, wide: float, deep: float = 0.75) -> void:
	for side: float in [-1.0, 1.0]:
		var id := "r" if side > 0.0 else "l"
		var wing: Node3D = joints.get(StringName("wing_" + id))
		if wing == null:
			return
		var up := sin(beat * TAU) * deep * wide
		wing.rotation = Vector3(0, -side * 1.25 * (1.0 - wide), side * (up + 0.1) * wide - side * 0.5 * (1.0 - wide))
		var tip: Node3D = joints.get(StringName("tip_" + id))
		if tip != null:
			tip.rotation = Vector3(0, -side * 1.5 * (1.0 - wide), side * sin(beat * TAU - 0.9) * deep * 0.6 * wide)
