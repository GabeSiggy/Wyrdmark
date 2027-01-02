class_name GaleAir
extends Node3D
## How you see the wind on the Vane (specs/glassmere/nessa.md NG2, NG10): leaves that stream across the
## hill, the ring of the calm eye, and the small things of the fight. Looks only.

const LEAVES: Array[Color] = [Color("b8481c"), Color("d08a2e"), Color("8a2c18")]
## Leaves in the air by phase. 0 is after the fight.
const MANY: Array[int] = [12, 160, 260, 420]
static var _ring: ArrayMesh
static var _dart: ArrayMesh
static var _leaf: ArrayMesh

var _streams: Array[CPUParticles3D] = []
var _eye: MeshInstance3D
var _edge: MeshInstance3D
var _now: int = -1


func _ready() -> void:
	for c in LEAVES:
		var p := Fx.particles(c, MANY[1], 2.4, true, 0.17)
		p.mesh = _make_leaf()
		(p.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.direction = Vector3.FORWARD
		p.spread = 7.0
		p.gravity = Vector3.ZERO
		# A box well above the ground too, so you see it while you look up at her.
		p.emission_box_extents = Vector3(20, 3.0, 16)
		p.position = Vector3(0, 3.1, 7)
		add_child(p)
		_streams.append(p)
	# Pale streaks, or nobody sees the wind in a forest that is all leaves.
	var line := Fx.particles(Color(1.0, 0.94, 0.82, 0.75), MANY[1], 1.6, false, 0.1)
	var thread := BoxMesh.new()
	thread.size = Vector3(0.025, 0.025, 2.6)
	line.mesh = thread
	var look := line.material_override as StandardMaterial3D
	look.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	look.albedo_texture = null
	line.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	line.emission_box_extents = Vector3(20, 3.0, 18)
	line.position = Vector3(0, 3.1, 7)
	line.direction = Vector3.FORWARD
	line.spread = 0.0
	line.gravity = Vector3.ZERO
	# The streaks lie along the wind: they turn with this node, not each by itself.
	line.local_coords = true
	add_child(line)
	_streams.append(line)


## One flat, pointed leaf, longer than it is wide.
static func _make_leaf() -> ArrayMesh:
	if _leaf == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Vector3 in [Vector3(0, 0, -0.2), Vector3(0.08, 0.03, 0), Vector3(0, 0, 0.16), Vector3(0, 0, -0.2), Vector3(0, 0, 0.16), Vector3(-0.08, 0.03, 0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		_leaf = st.commit()
	return _leaf


func blow(dir: Vector3, phase: int, _radius: float) -> void:
	rotation.y = atan2(-dir.x, -dir.z)
	for p in _streams:
		p.initial_velocity_min = 5.0 + 2.5 * phase
		p.initial_velocity_max = 8.0 + 4.0 * phase
		if phase != _now:
			p.amount = MANY[phase]
	_now = phase


func open_eye(radius: float) -> void:
	_eye = MeshInstance3D.new()
	_eye.mesh = _make_ring(radius)
	_eye.top_level = true
	add_child(_eye)
	_edge = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - 0.12
	t.outer_radius = radius + 0.06
	t.rings = 64
	t.ring_segments = 5
	_edge.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffe2a8")
	_edge.material_override = m
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.top_level = true
	add_child(_edge)


func move_eye(at: Vector3) -> void:
	if _eye != null:
		_eye.global_position = at
		_edge.global_position = at + Vector3.UP * 0.1


func close_eye() -> void:
	for n: Node in [_eye, _edge]:
		if is_instance_valid(n):
			n.queue_free()
	_eye = null
	_edge = null


func _process(delta: float) -> void:
	if _eye != null:
		_eye.rotation.y += delta * 2.2


## Leaves that race round the calm place.
static func _make_ring(radius: float) -> ArrayMesh:
	if _ring == null:
		var s := Sculpt.new(71)
		s.stuff = Sculpt.Stuff.CLOTH
		s.floor_dark = 0.0
		for k in 760:
			var a := s.rng.randf() * TAU
			var high := pow(s.rng.randf(), 1.5) * 4.2
			var out := radius + 0.15 + s.rng.randf_range(0.0, 0.9) + high * 0.3
			var along := Vector3(-sin(a), s.rng.randf_range(-0.35, 0.35), cos(a)).normalized()
			NessaModel._leaf(s, Vector3(cos(a) * out, 0.1 + high, sin(a) * out), Vector3(cos(a), 0.3, sin(a)).normalized(), along, s.rng.randf_range(0.22, 0.5), s.vary(LEAVES[k % 3], 0.3))
		_ring = s.mesh()
	return _ring


## A hooked claw of horn with a red thread.
static func dart() -> Node3D:
	if _dart == null:
		var s := Sculpt.new(72)
		s.floor_dark = 0.0
		s.stuff = Sculpt.Stuff.BONE
		s.tube([Vector3(0, 0.0, 0.25), Vector3(0, 0.07, 0.0), Vector3(0, 0.0, -0.3)], 0.065, 0.006, Color("d9c9a0"), 7)
		s.stuff = Sculpt.Stuff.CLOTH
		for k in 3:
			s.tube([Vector3(0, 0, 0.22), Vector3((k - 1) * 0.07, 0.03, 0.45), Vector3((k - 1) * 0.12, 0, 0.75)], 0.022, 0.005, Color("b8281c"), 4)
		s.layer = Sculpt.Layer.GLOW
		s.ball(Vector3(0.03, 0.03, 0.12), Vector3(0, 0.05, 0.0), Color(2.6, 1.3, 0.35), 0.0, 1)
		_dart = s.mesh()
	var n := MeshInstance3D.new()
	n.mesh = _dart
	n.scale = Vector3.ONE * 1.5
	return n


## A standing stone: what the players hide behind. Round, so it is as good from every side.
static func stone(parent: Node, at: Vector3, radius: float, tall: float, which: int) -> void:
	var s := Sculpt.new(80 + which)
	s.stuff = Sculpt.Stuff.ROCK
	s.pen = Transform3D(Basis(Vector3.UP, which * 1.9), at)
	var gray := Color("77716a")
	for k in 3:
		var a := k * TAU / 3.0
		var foot := Vector3(cos(a), 0, sin(a)) * radius * 0.42
		var high: float = tall + [0.5, 0.05, 0.25][k]
		s.lathe([Vector2(radius * 0.62, -0.4), Vector2(radius * 0.6, high * 0.4), Vector2(radius * 0.5, high * 0.8), Vector2(radius * 0.2, high), Vector2(0.0, high + 0.05)], foot, s.vary(gray, 0.15), 9, Vector3(0, k * 40.0, 2.0 - k * 2.0))
	for k in 11:
		var a := k * TAU / 11.0
		s.ball(Vector3(0.36, 0.25, 0.3), Vector3(cos(a), 0, sin(a)) * radius * 1.02 + Vector3.UP * 0.04, s.vary(gray.darkened(0.15), 0.2), 0.25, 1, Vector3(0, k * 47.0, 0))
	# Spirals the falconers cut, and a perch ring for the birds.
	s.stuff = Sculpt.Stuff.STONE
	for turn in 2:
		var way := Vector3(sin(turn * PI), 0, cos(turn * PI))
		var line: Array = []
		for i in 22:
			var t := i / 21.0
			line.append(way * radius * 0.97 + way.cross(Vector3.UP) * cos(t * 13.0) * t * 0.42 + Vector3.UP * (1.55 + sin(t * 13.0) * t * 0.42))
		s.tube(line, 0.028, 0.028, Color("c9bfa4"), 4)
	s.pen = Transform3D.IDENTITY
	s.commit(parent)
