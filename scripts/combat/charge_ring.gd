class_name ChargeRing
extends Node3D
## A Stormcaller's charges, circling above an enemy or around the player (specs/four-spells FS7).
## Water is a round drop and lightning a spiky star, so you can tell them apart without the colour.

const TURN := 1.1
## Like the health bar, they grow with distance, so a far enemy still shows its charges.
const FULL_SIZE_UNTIL := 10.0

static var _looks: Dictionary = {}

var _height: float
var _radius: float
var _size: float = 1.0
var _beads: Array[MeshInstance3D] = []
var _shown := Vector2i(-1, -1)


func setup(height: float, radius: float, size: float = 1.0) -> void:
	_height = height
	_radius = radius
	_size = size


## (water, lightning) drawn now, for tests.
func shown() -> Vector2i:
	return _shown


func show_charges(c: StormCharges) -> void:
	var now := Vector2i(c.water, c.lightning)
	if now == _shown:
		return
	_shown = now
	while _beads.size() < c.total():
		var bead := MeshInstance3D.new()
		bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bead)
		_beads.append(bead)
	for i in _beads.size():
		_beads[i].visible = i < c.total()
		_beads[i].mesh = _look(StormCharges.WATER if i < c.water else StormCharges.LIGHTNING)


func _process(_delta: float) -> void:
	var n := _shown.x + _shown.y
	visible = n > 0
	if n == 0:
		return
	var cam := get_viewport().get_camera_3d()
	var far := 1.0 if cam == null else clampf(cam.global_position.distance_to(global_position) / FULL_SIZE_UNTIL, 1.0, 3.5)
	# The enemy may face any way or be squashed. The ring always stands level.
	global_basis = Basis.IDENTITY
	for i in n:
		var around := Game.time * TURN + TAU * i / n
		var bob := sin(Game.time * 3.0 + i * 1.9) * 0.05
		_beads[i].position = Vector3(cos(around) * _radius, _height + bob + sin(around) * 0.12, sin(around) * _radius)
		_beads[i].scale = Vector3.ONE * far * _size
		if i >= _shown.x:
			_beads[i].rotation = Vector3(Game.time * 5.0 + i, Game.time * 7.0, 0.0)
		else:
			_beads[i].rotation = Vector3.ZERO


static func _look(kind: StringName) -> Mesh:
	if not _looks.has(kind):
		_looks[kind] = _drop() if kind == StormCharges.WATER else _star()
	return _looks[kind]


static func _glow(color: Color, power: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = power
	m.roughness = 0.1
	return m


## A drop: round below and pointed above.
static func _drop() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 8
	const SIDES := 12
	for row in ROWS + 1:
		var t := float(row) / ROWS
		var wide := 0.12 * sin(PI * t) * (1.0 - 0.45 * (1.0 - t))
		var y := lerpf(0.24, -0.12, t)
		for s in SIDES + 1:
			var a := TAU * s / SIDES
			st.set_normal(Vector3(cos(a), (0.5 - t) * 0.8, sin(a)).normalized())
			st.add_vertex(Vector3(cos(a) * wide, y, sin(a) * wide))
	for row in ROWS:
		for s in SIDES:
			var at := row * (SIDES + 1) + s
			for i: int in [at, at + 1, at + SIDES + 1, at + 1, at + SIDES + 2, at + SIDES + 1]:
				st.add_index(i)
	st.set_material(_glow(Color(0.1, 0.45, 1.0), 1.2))
	return st.commit()


## A crackling star: eight thin spikes out of a small core.
static func _star() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: Vector3 in [Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(1, 1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]:
		var out := d.normalized()
		var side := out.cross(Vector3.UP).normalized() * 0.045
		var up := out.cross(side).normalized() * 0.045
		var tip := out * (0.2 if d.x * d.y * d.z > 0.0 else 0.13)
		var base: Array[Vector3] = [side, up, -side, -up]
		for i in 4:
			for v: Vector3 in [base[i], base[(i + 1) % 4], tip, base[(i + 1) % 4], base[i], tip]:
				st.set_normal(out)
				st.add_vertex(v)
	st.set_material(_glow(Color(1.0, 0.78, 0.2), 1.1))
	return st.commit()
