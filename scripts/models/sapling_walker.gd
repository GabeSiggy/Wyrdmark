class_name SaplingWalker
extends Node3D
## How a sapling looks: a knee-high tree on root legs that trots beside the Seer or clings to someone's
## back (specs/four-spells FS14). Every kind has its own shape, so you don't need the colour.
## Also the flowers, the pillar and the Oathtree. Rough stand-ins, sculpted in code.

const EYE := Color(1.0, 0.85, 0.45)

static var _made: Dictionary[StringName, ArrayMesh] = {}

var _kind: StringName
var _mesh := MeshInstance3D.new()
var _hop: float = randf() * TAU
var _age: float = 0.0


func setup(kind: StringName) -> SaplingWalker:
	_kind = kind
	_mesh.mesh = _shape(kind)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	return self


static func _sculpt(id: StringName, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var s := Sculpt.new(hash(id) % 1000)
		s.floor_dark = 0.0
		draw.call(s)
		_made[id] = s.mesh(0.0, 1.3)
	return _made[id]


static func _shape(kind: StringName) -> ArrayMesh:
	return _sculpt(kind, _draw.bind(kind))


static func _draw(s: Sculpt, kind: StringName) -> void:
	var bark: Color = {Saplings.BIRCH: Color(0.8, 0.79, 0.73), Saplings.ROWAN: Color(0.34, 0.24, 0.18),
		Saplings.HAWTHORN: Color(0.17, 0.14, 0.12), Saplings.WILLOW: Color(0.36, 0.33, 0.24)}[kind]
	# Root legs, a stubby trunk and two bright eyes.
	for i in 4:
		var out := Vector3(cos(TAU * (i + 0.5) / 4), 0, sin(TAU * (i + 0.5) / 4))
		s.tube([Vector3(0, 0.17, 0) + out * 0.04, out * 0.13 + Vector3(0, 0.12, 0), out * 0.17], 0.035, 0.014, bark, 6)
	s.tube([Vector3(0, 0.12, 0), Vector3(0.015, 0.3, 0), Vector3(0, 0.5, 0.01)], 0.085, 0.05, bark, 9)
	for side: float in [-1, 1]:
		s.tube([Vector3(side * 0.05, 0.36, 0), Vector3(side * 0.17, 0.42, -0.03), Vector3(side * 0.22, 0.53, -0.04)], 0.022, 0.008, bark, 5)
	match kind:
		Saplings.BIRCH:
			# A tall pale flame of leaves, dark bands on the bark.
			for y: float in [0.24, 0.33, 0.43]:
				s.cyl(0.083 - y * 0.05, 0.083 - y * 0.05, 0.014, Vector3(0.008, y, 0), Color(0.14, 0.13, 0.12), 9)
			for i in 5:
				s.ball(Vector3(0.17 - i * 0.024, 0.13, 0.17 - i * 0.024), Vector3(0.02 * sin(i * 2.1), 0.56 + i * 0.1, 0.02 * cos(i * 2.1)), Color(0.72, 0.74, 0.28).lightened(0.06 * i), 0.18)
		Saplings.ROWAN:
			# A round head full of red berries.
			s.ball(Vector3(0.25, 0.2, 0.25), Vector3(0, 0.66, 0), Color(0.19, 0.33, 0.13), 0.16)
			for i in 16:
				var a := i * 2.4
				var y := 1.0 - (i + 0.5) / 9.0
				var r := sqrt(maxf(0.0, 1.0 - y * y))
				s.ball(Vector3.ONE * 0.034, Vector3(cos(a) * r * 0.25, 0.66 + y * 0.2, sin(a) * r * 0.25), Color(0.72, 0.06, 0.04), 0.0, 0)
		Saplings.HAWTHORN:
			# Bare, black and all spikes.
			s.ball(Vector3(0.15, 0.13, 0.15), Vector3(0, 0.58, 0), Color(0.15, 0.24, 0.1), 0.2)
			for i in 15:
				var a := i * 2.4
				var y := 0.95 - i / 11.0
				var r := sqrt(maxf(0.05, 1.0 - y * y))
				var out := Vector3(cos(a) * r, y, sin(a) * r).normalized()
				s.tube([Vector3(0, 0.58, 0) + out * 0.1, Vector3(0, 0.58, 0) + out * 0.33], 0.026, 0.002, Color(0.26, 0.21, 0.16), 5)
		Saplings.WILLOW:
			# Long strands that hang to its feet.
			s.ball(Vector3(0.18, 0.11, 0.18), Vector3(0, 0.63, 0), Color(0.25, 0.45, 0.36), 0.14)
			for i in 14:
				var out := Vector3(cos(TAU * i / 14), 0, sin(TAU * i / 14))
				# Leave the face free.
				if out.z < -0.75:
					continue
				s.tube([Vector3(0, 0.67, 0) + out * 0.13, Vector3(0, 0.56, 0) + out * 0.25, out * 0.27 + Vector3(0, 0.2 + 0.05 * (i % 3), 0)], 0.03, 0.006, Color(0.32, 0.56, 0.44), 5)
	s.layer = Sculpt.Layer.GLOW
	for side: float in [-1, 1]:
		s.ball(Vector3(0.017, 0.024, 0.012), Vector3(side * 0.033, 0.34, -0.073), EYE)
	s.layer = Sculpt.Layer.SOLID


## Beside you where you can see them, or on the back of whoever it sits on.
func follow(player: Player, s: Saplings.Sapling, place: int, delta: float) -> void:
	_age += delta
	var goal: Vector3
	var face := player.rotation.y
	if is_instance_valid(s.host):
		var tall := 2.0
		var wide := 0.5
		if s.host is EnemyBase:
			tall = (s.host as EnemyBase).body_height
			wide = (s.host as EnemyBase).body_radius
		var round := s.host.rotation.y + PI + place * 1.3
		goal = s.host.global_position + Vector3(0, tall * 0.62, 0) - Vector3(sin(round), 0, cos(round)) * (wide + 0.12)
		face = round + PI
	else:
		var side := -1.0 if place % 2 == 0 else 1.0
		var row := floori(place / 2.0)
		goal = player.global_position + Basis(Vector3.UP, player.rotation.y) * Vector3(side * (2.5 + 0.3 * row), 0, -4.4 + row * 1.5)
	var gap := global_position.distance_to(goal)
	global_position = goal if gap > 20.0 else global_position.lerp(goal, 1.0 - exp(-7.0 * delta))
	rotation.y = lerp_angle(rotation.y, face, minf(1.0, 8.0 * delta))
	_hop += delta * (4.0 + minf(gap, 2.0) * 7.0)
	_mesh.position.y = absf(sin(_hop)) * minf(0.05 + gap * 0.12, 0.25) if s.host == null else 0.0
	_mesh.rotation.z = sin(_hop) * 0.08
	# It fades towards its end by shrinking, and a grafted one is bigger.
	var size := smoothstep(0.0, 0.35, _age) * (1.0 if s.left > 3.0 else 0.6 + 0.4 * s.left / 3.0)
	_mesh.scale = Vector3.ONE * maxf(0.05, size * 1.1 * (1.0 + 0.3 * (s.power - 1.0)))


func leave() -> void:
	var tw := create_tween()
	tw.tween_property(_mesh, "scale", Vector3.ONE * 0.05, 0.2)
	tw.tween_callback(queue_free)


static func _part(shape: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	return m


static func flowers(radius: float) -> Node3D:
	var m := _part(_sculpt(&"flowers", func(s: Sculpt) -> void:
		for i in 46:
			var a := i * 2.4
			var r := radius * sqrt((i + 1.0) / 46.0) * 0.97
			var at := Vector3(cos(a) * r, 0, sin(a) * r)
			var tall := 0.16 + 0.05 * (i % 4)
			s.tube([at, at + Vector3(0.02, tall, 0)], 0.012, 0.008, Color(0.2, 0.38, 0.14), 4)
			var petal: Color = [Color(0.95, 0.62, 0.74), Color(0.96, 0.93, 0.86), Color(0.72, 0.5, 0.86)][i % 3]
			for k in 5:
				s.ball(Vector3(0.045, 0.014, 0.045), at + Vector3(0.02 + cos(TAU * k / 5) * 0.05, tall, sin(TAU * k / 5) * 0.05), petal, 0.0, 0)
			s.ball(Vector3.ONE * 0.022, at + Vector3(0.02, tall + 0.01, 0), Color(0.95, 0.78, 0.2), 0.0, 0)))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## The standing stone, with a body that blocks the way and shots.
static func pillar() -> Node3D:
	var root := Node3D.new()
	root.add_child(_part(_sculpt(&"pillar", func(s: Sculpt) -> void:
		Props.standing_stone(s, Vector3.ZERO, 3.0, 1.3, Color(0.42, 0.44, 0.4)))))
	var body := StaticBody3D.new()
	body.collision_layer = EnemyBase.LAYER_WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var tube := CylinderShape3D.new()
	tube.radius = 0.65
	tube.height = 3.0
	shape.shape = tube
	shape.position.y = 1.5
	body.add_child(shape)
	root.add_child(body)
	return root


## Twice a man's height, all four trees in one.
static func treant() -> Node3D:
	return _part(_sculpt(&"treant", func(s: Sculpt) -> void:
		var bark := Color(0.27, 0.2, 0.14)
		for side: float in [-1, 1]:
			s.tube([Vector3(side * 0.28, 1.25, 0), Vector3(side * 0.42, 0.65, -0.06), Vector3(side * 0.44, 0.0, 0.05)], 0.24, 0.2, bark, 9)
			for k in 3:
				s.tube([Vector3(side * 0.44, 0.1, 0), Vector3(side * 0.44 + (k - 1) * 0.2, 0.03, -0.38)], 0.1, 0.03, bark, 5)
			s.tube([Vector3(side * 0.45, 2.35, 0), Vector3(side * 0.95, 2.1, -0.12), Vector3(side * 1.1, 1.35, -0.35), Vector3(side * 1.02, 0.85, -0.6)], 0.2, 0.11, bark, 8)
			for k in 3:
				s.tube([Vector3(side * 1.02, 0.9, -0.58), Vector3(side * (1.02 + (k - 1) * 0.14), 0.58, -0.78)], 0.045, 0.012, bark, 5)
		s.tube([Vector3(0, 1.1, 0), Vector3(0.05, 1.8, 0.02), Vector3(0, 2.5, -0.05), Vector3(0, 2.95, -0.1)], 0.42, 0.26, bark, 11)
		for i in 9:
			var a := TAU * i / 9.0
			s.ball(Vector3(0.5, 0.36, 0.5), Vector3(cos(a) * 0.62, 3.2 + 0.16 * sin(a * 3.0), sin(a) * 0.55 + 0.12), Color(0.24, 0.4, 0.15).lightened(0.05 * (i % 3)), 0.17)
		s.ball(Vector3(0.6, 0.45, 0.6), Vector3(0, 3.55, 0.05), Color(0.35, 0.47, 0.17), 0.17)
		for side: float in [-1, 1]:
			s.ball(Vector3(0.3, 0.14, 0.28), Vector3(side * 0.5, 2.5, 0.03), Color(0.2, 0.33, 0.12), 0.2)
		s.layer = Sculpt.Layer.GLOW
		for side: float in [-1, 1]:
			s.ball(Vector3(0.05, 0.035, 0.03), Vector3(side * 0.11, 2.75, -0.35), EYE)
		s.layer = Sculpt.Layer.SOLID
		s.ball(Vector3(0.45, 0.32, 0.34), Vector3(0, 1.3, 0), bark, 0.1)
		for i in 12:
			s.ball(Vector3.ONE * 0.05, Vector3(cos(i * 2.4) * 0.95, 3.15 + 0.1 * (i % 5), sin(i * 2.4) * 0.85), Color(0.72, 0.06, 0.04), 0.0, 0)))
