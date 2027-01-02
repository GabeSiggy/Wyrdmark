class_name AppleTree
extends Node3D
## One of the eight trees of the Last Orchard, every apple stopped half-way down (orchardist.md LO5).

const TREES := preload("res://assets/hawmoor_trees/wood.res")
const RED := Color("b3261c")
static var _looks: Array[ArrayMesh] = []
static var _fallen: ArrayMesh
static var _marked: ArrayMesh

## Where its branch hangs as a roof, and whether it does.
var roof: Vector3
var covers: bool = false
var branch: OrchardTarget
var trunk: StaticBody3D
var _roof: Node3D


static func make(parent: Node, at: Vector3, middle: Vector3, which: int) -> AppleTree:
	var t := AppleTree.new()
	parent.add_child(t)
	t.global_position = at
	t.roof = at + (middle - at).slide(Vector3.UP).normalized() * 2.9
	while _looks.size() < 3:
		_looks.append(_grow(_looks.size()))
	var m := MeshInstance3D.new()
	m.mesh = _looks[which % 3]
	m.rotation.y = which * 1.7
	t.add_child(m)
	t.trunk = Scenery.block_round(t, 0.35, 4.0, Vector3.ZERO)
	return t


static func _grow(which: int) -> ArrayMesh:
	var s := Sculpt.new(120 + which)
	s.crown_contrast = true
	s.tree(TREES, Vector3.DOWN * 0.2, 6.4 + which * 0.4, Color("2c211a"), [Color("a8551e"), Color("b97324"), Color("8f3f1c")][which], 1.5)
	s.stuff = Sculpt.Stuff.CLOTH
	s.floor_dark = 0.0
	for k in 20:
		var a := k * 2.4
		var out := 0.9 + 2.0 * s.rng.randf()
		s.ball(Vector3(0.1, 0.095, 0.1), Vector3(cos(a) * out, s.rng.randf_range(0.5, 3.4), sin(a) * out), s.vary(RED.darkened(0.25), 0.2), 0.0, 1)
	return s.mesh()


## Its lowest branch, tied with red thread: the one to cut.
func mark(keeper: LastOrchardist) -> OrchardTarget:
	if _marked == null:
		var s := Sculpt.new(131)
		_bough(s, Vector3(0, 2.0, 0))
		s.stuff = Sculpt.Stuff.CLOTH
		for k in 5:
			var x := (k - 2) * 0.35
			s.tube([Vector3(x, 1.95, 0), Vector3(x + 0.06, 1.55, 0.08), Vector3(x, 1.2, 0.02)], 0.03, 0.012, Color("d32a1e"), 5)
		s.layer = Sculpt.Layer.GLOW
		for k in 4:
			s.ball(Vector3.ONE * 0.07, Vector3((k - 1.5) * 0.42, 1.5 + 0.12 * (k % 2), 0.1), Color(3.0, 1.5, 0.4), 0.0, 1)
		_marked = s.mesh()
	var shown := MeshInstance3D.new()
	shown.mesh = _marked
	shown.rotation.y = atan2((roof - global_position).x, (roof - global_position).z)
	branch = OrchardTarget.make(keeper, "Marked Branch", keeper.f("branch_health"), global_position.lerp(roof, 0.45), shown)
	get_parent().add_child(branch)
	branch.cut.connect(_lean.bind(keeper))
	return branch


static func _bough(s: Sculpt, at: Vector3) -> void:
	s.stuff = Sculpt.Stuff.BARK
	s.floor_dark = 0.0
	s.tube([at + Vector3(-1.5, -0.1, 0), at + Vector3(0, 0.15, 0.05), at + Vector3(1.5, 0.0, -0.05)], 0.11, 0.04, Color("3a2b21"), 7)
	for k in 12:
		var x := lerpf(-1.4, 1.4, k / 11.0)
		var tip := at + Vector3(x + 0.2, 0.25 * sin(k * 1.7), 0.75 * (1.0 if k % 2 else -1.0))
		s.tube([at + Vector3(x, 0.05, 0), tip], 0.035, 0.01, Color("3a2b21"), 5)
		s.stuff = Sculpt.Stuff.CLOTH
		for j in 6:
			NessaModel._leaf(s, tip.lerp(at + Vector3(x, 0, 0), j / 8.0), Vector3.UP, Vector3(cos(j + k), -0.2, sin(j * 2.0 + k)).normalized(), 0.34, s.vary([Color("a8551e"), Color("c9852c"), Color("8f3f1c")][j % 3], 0.25))
		s.stuff = Sculpt.Stuff.BARK


## Cut, it falls and stops over your head, like everything here.
func _lean(keeper: LastOrchardist) -> void:
	covers = true
	branch = null
	if _fallen == null:
		var s := Sculpt.new(132)
		for k in 3:
			s.pen = Transform3D(Basis(Vector3.UP, k * PI / 3.0).scaled(Vector3(2.0, 1.0, 1.8)), Vector3(0, 2.9 + 0.12 * k, 0))
			_bough(s, Vector3.ZERO)
		s.pen = Transform3D.IDENTITY
		_fallen = s.mesh()
	_roof = Node3D.new()
	get_parent().add_child(_roof)
	_roof.global_position = roof
	var m := MeshInstance3D.new()
	m.mesh = _fallen
	_roof.add_child(m)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.outer_radius = keeper.f("roof_radius")
	t.inner_radius = t.outer_radius - 0.12
	t.rings = 48
	t.ring_segments = 5
	ring.mesh = t
	ring.position.y = 0.1
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color("b9f08a")
	ring.material_override = look
	_roof.add_child(ring)
	m.position.y = 2.0
	m.create_tween().tween_property(m, "position:y", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func shelters(at: Vector3, radius: float) -> bool:
	return covers and Vector2(at.x - roof.x, at.z - roof.z).length() < radius


func clear() -> void:
	covers = false
	if is_instance_valid(branch):
		branch.wither()
	branch = null
	if is_instance_valid(_roof):
		Fx.spray(get_parent(), roof + Vector3.UP * 2.6, Color("8d4a1e"), 24, 6.0, true, 0.8)
		_roof.queue_free()
	_roof = null


## All its apples come down at once.
func drop() -> void:
	var p := Fx.particles(RED, 26, 0.9, true, 0.16)
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.19
	ball.radial_segments = 8
	ball.rings = 4
	p.mesh = ball
	p.one_shot = true
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.5, 0.6, 4.5)
	p.direction = Vector3.DOWN
	p.spread = 8.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -16, 0)
	p.position = Vector3.UP * 5.0
	p.emitting = true
	add_child(p)
	p.create_tween().tween_callback(p.queue_free).set_delay(1.4)
