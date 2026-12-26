class_name HitLook
extends RefCounted
## What a hit looks like (combat look spec CL20 to CL25). The owner is choosing between two new looks:
## B, one sharp flash and a trace that fades, and C, where every kind of magic leaves its own mark.
## Pictures: assets/fx/hits/<kind>_flash.png, _trace.png and _piece.png. Sizes: data/tuning/combat_look.tres.
## Once one look has won, delete the others from this file.

enum Style { TODAY, FLASH, OWN_MARKS }

const KINDS: Array[StringName] = [&"lightning", &"water", &"grave", &"healing", &"nature", &"stone", &"weapon"]
const COLORS: Dictionary[StringName, Color] = {
	&"lightning": Color(0.56, 0.6, 1.0),
	&"water": Color(0.12, 0.72, 0.86),
	&"grave": Color(0.35, 0.95, 0.6),
	&"healing": Color(1.0, 0.8, 0.42),
	&"nature": Color(0.5, 0.85, 0.22),
	&"stone": Color(0.86, 0.74, 0.54),
	&"weapon": Color(1.0, 0.86, 0.68),
}
const PETAL := Color(1.0, 0.86, 0.88)
const GRAVE_DUST := Color(0.04, 0.1, 0.075)
const CRACK := Color(0.09, 0.075, 0.06)
const GROUP := &"hit_looks"


static func style() -> Style:
	return Settings.data.hit_look as Style


## The kind of magic a damage school looks like.
static func kind_of(school: StringName) -> StringName:
	match school:
		&"lightning", &"water", &"nature":
			return school
		&"shadow":
			return &"grave"
		&"none":
			return &"healing"
	return &"weapon"


## A hit on every screen. Each player sees it in the look they chose (CL25).
static func show_hit(parent: Node, kind: StringName, at: Vector3, floor_y: float, from: Vector3, big: bool, crit: bool) -> void:
	Net.mirror_fx(&"hit", [kind, at, floor_y, from, big, crit])
	land(parent, kind, at, floor_y, from, big, crit)


## The hit on this screen.
static func land(parent: Node, kind: StringName, at: Vector3, floor_y: float, from: Vector3, big: bool, crit: bool) -> void:
	if style() == Style.TODAY or parent == null or not parent.is_inside_tree() or not COLORS.has(kind):
		return
	var t := ZoneMark.tuning()
	if parent.get_tree().get_node_count_in_group(GROUP) >= t.most_hits:
		return
	var root := Node3D.new()
	root.add_to_group(GROUP)
	parent.add_child(root)
	# In front of the body it hit, so the body doesn't swallow it.
	var cam := parent.get_viewport().get_camera_3d()
	root.global_position = at + ((cam.global_position - at).normalized() * 0.7 if cam != null else Vector3.ZERO)
	var size := (t.big_hit_size if big else t.small_hit_size) * (t.crit_growth if crit else 1.0)
	var ground := Vector3(at.x, floor_y + 0.12, at.z)
	if style() == Style.FLASH:
		_flash(root, kind, size, t)
	else:
		_own_mark(root, kind, size * t.own_mark_growth, ground, from, t)
	root.create_tween().tween_callback(root.queue_free).set_delay(1.7)


# ---------------------------------------------------------------- B: one flash, one trace

static func _flash(root: Node3D, kind: StringName, size: float, t: CombatLookTuning) -> void:
	var tint := COLORS[kind]
	var turn := 0.0 if kind == &"weapon" else randf() * TAU
	var trace := _card(root, "%s_trace" % kind, tint, size * 1.15, turn)
	_grow(trace, 0.9, 1.12, t.trace_seconds)
	_fade(trace, 0.95, t.trace_seconds, Tween.EASE_IN)
	var flash := _card(root, "%s_flash" % kind, tint.lerp(Color.WHITE, 0.6) * 1.6, size * 1.25, turn)
	_grow(flash, 0.75, 1.1, t.flash_seconds)
	_fade(flash, 1.0, t.flash_seconds, Tween.EASE_IN)
	_light(root, tint, size * 1.6, t.flash_seconds * 1.5)


# ---------------------------------------------------------------- C: every magic its own mark

static func _own_mark(root: Node3D, kind: StringName, size: float, ground: Vector3, from: Vector3, t: CombatLookTuning) -> void:
	var tint := COLORS[kind]
	var pop := func(share: float) -> void:
		var f := _card(root, "%s_flash" % kind, tint.lerp(Color.WHITE, 0.5) * 1.4, size * share, randf() * TAU)
		_grow(f, 0.6, 1.1, 0.22)
		_fade(f, 1.0, 0.22, Tween.EASE_IN)
	match kind:
		&"lightning":
			pop.call(0.8)
			# The current jumps to the floor and crawls away from the feet.
			for i in 4:
				var crawl := _on_floor(root, "lightning_trace", tint.lerp(Color.WHITE, 0.35) * 1.5, size * (1.0 + 0.32 * i), ground, randf() * TAU)
				crawl.visible = false
				var tw := crawl.create_tween()
				tw.tween_interval(0.05 + 0.13 * i)
				tw.tween_property(crawl, "visible", true, 0.0)
				tw.tween_method(_set_alpha.bind(crawl), 1.0, 0.0, 0.24)
			_pieces(root, kind, tint.lerp(Color.WHITE, 0.4) * 1.5, 9, 0.16, 4.5, -9.0, 0.45)
			_light(root, tint, 3.5, 0.45)
		&"water":
			pop.call(0.65)
			_pieces(root, kind, Color(0.62, 0.92, 0.98), 20, 0.26, 6.0, -16.0, 0.7)
			for i in 2:
				var ripple := _on_floor(root, "water_trace", tint.lerp(Color.WHITE, 0.4), size * 1.7, ground, 0.0)
				_grow(ripple, 0.15, 1.0 + 0.25 * i, t.ground_mark_seconds, 0.12 * i)
				_fade(ripple, 0.95, t.ground_mark_seconds, Tween.EASE_IN, 0.12 * i)
		&"grave":
			pop.call(0.6)
			var rot := _on_floor(root, "grave_trace", tint.darkened(0.35), size * 1.35, ground, randf() * TAU)
			_fade(rot, 0.9, t.ground_mark_seconds, Tween.EASE_IN)
			_spin(rot, -1.4, t.ground_mark_seconds)
			_pieces(root, kind, GRAVE_DUST, 16, 0.24, 1.7, -5.0, 1.0)
			# What the grave takes goes to whoever struck.
			for i in 3:
				var wisp := _card(root, "", tint.lerp(Color.WHITE, 0.3), 0.55 - 0.12 * i, 0.0)
				var start := wisp.global_position
				var bend := start.lerp(from, 0.45) + Vector3(randf_range(-0.8, 0.8), 1.1, randf_range(-0.8, 0.8))
				var tw := wisp.create_tween()
				tw.tween_method(func(k: float) -> void:
					wisp.global_position = start.lerp(bend, k).lerp(bend.lerp(from, k), k)
					_set_alpha(sin(k * PI) * 0.95, wisp), 0.0, 1.0, 0.65).set_delay(0.05 * i)
		&"healing":
			# Never a flash: help should not look like a blow.
			var glow := _card(root, "", Color(tint.lerp(Color.WHITE, 0.25), 0.7), size * 0.95, 0.0)
			_grow(glow, 0.5, 1.1, 0.8)
			_fade(glow, 0.7, 0.8, Tween.EASE_IN)
			for i in 2:
				var bloom := _on_floor(root, "healing_trace", tint.lerp(Color.WHITE, 0.2) * 1.5, size * (1.35 - 0.45 * i), ground, 0.4 * i)
				_grow(bloom, 0.4, 1.1, 1.1)
				_fade(bloom, 1.0, 1.1, Tween.EASE_IN)
				_spin(bloom, 0.7 - 1.4 * i, 1.1)
			var petals := _pieces(root, kind, PETAL * 1.25, 18, 0.3, 1.5, 0.6, 1.25)
			petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			petals.emission_ring_axis = Vector3.UP
			petals.emission_ring_radius = 0.95
			petals.emission_ring_inner_radius = 0.6
			petals.emission_ring_height = 0.8
			petals.explosiveness = 0.8
			petals.spread = 18.0
			petals.global_position = ground + Vector3(0, 0.6, 0)
			_light(root, tint, 1.8, 0.8)
		&"nature":
			pop.call(0.75)
			var thorns := _on_floor(root, "nature_trace", tint.darkened(0.2), size * 1.4, ground, randf() * TAU)
			_grow(thorns, 0.2, 1.0, 0.18)
			_fade(thorns, 1.0, t.ground_mark_seconds, Tween.EASE_IN)
			_pieces(root, kind, tint, 14, 0.3, 4.4, -5.5, 0.95)
		&"stone":
			pop.call(0.6)
			var crack := _on_floor(root, "stone_trace", CRACK, size * 1.35, ground, randf() * TAU)
			_grow(crack, 0.35, 1.0, 0.08)
			_fade(crack, 0.95, t.ground_mark_seconds * 1.3, Tween.EASE_IN)
			_pieces(root, kind, tint, 15, 0.24, 5.0, -15.0, 0.75)
			for i in 3:
				var dust := _card(root, "", Color(tint.darkened(0.15), 0.5), size * 0.75, 0.0)
				dust.position += Vector3(randf_range(-0.5, 0.5), randf_range(-0.7, 0.0), randf_range(-0.5, 0.5))
				_grow(dust, 0.5, 1.5, 0.75)
				_fade(dust, 0.5, 0.75)
		_:
			# A cut across the body, along the swing.
			var cut := _card(root, "weapon_trace", Color(1.6, 1.5, 1.35), size * 1.7, randf_range(-0.5, 0.5))
			_grow(cut, 0.55, 1.15, 0.24)
			_fade(cut, 1.0, 0.24, Tween.EASE_IN)
			pop.call(0.55)
			_pieces(root, kind, Color(1.5, 1.05, 0.5), 15, 0.22, 7.0, -13.0, 0.42)


# ---------------------------------------------------------------- bolts

## A bolt in the chosen look. Fx.lightning() uses it when the look isn't Today.
static func bolt(parent: Node, from: Vector3, to: Vector3, color: Color, thickness: float) -> void:
	var is_lightning := color.is_equal_approx(Fx.LIGHTNING_COLOR)
	var tint := COLORS[&"lightning"] if is_lightning else color
	# Water and other streams swing gently instead of snapping about.
	var wild := 0.13 if is_lightning else 0.03
	var wide := clampf(thickness, 0.05, 0.3)
	if style() == Style.FLASH:
		_ribbon(parent, from, to, tint, wide * 1.5, wild, 0.09, 0.0, true)
		_ribbon(parent, from, to, tint, wide * 0.5, wild * 1.6, 0.42, 0.05, false)
		_ribbon(parent, from, to, tint, wide * 0.4, wild * 1.9, 0.5, 0.05, false)
	else:
		for i in 3:
			_ribbon(parent, from, to, tint, wide * (0.95 - 0.2 * i), wild, 0.1, 0.085 * i, i == 0)


## A flat strip that faces the camera, thick at the hand and thin at the end, forked near what it hits.
static func _ribbon(parent: Node, from: Vector3, to: Vector3, tint: Color, wide: float, wild: float, seconds: float, delay: float, forks: bool) -> void:
	var length := from.distance_to(to)
	var cam := parent.get_viewport().get_camera_3d()
	if length < 0.05 or cam == null:
		return
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var eye := cam.global_position
	var points := _jagged(from, to, maxi(6, int(length * 2.2)), wild * minf(length, 9.0) * 0.36)
	_strip(mesh, points, eye, wide, 0.45, tint)
	if forks:
		for i in 3:
			var at := points[int(points.size() * (0.6 + 0.13 * i))] if points.size() > 5 else points[1]
			var away := Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1)).normalized()
			var tip := at + ((to - from).normalized() * 0.7 + away) * minf(length * 0.16, 1.3)
			_strip(mesh, _jagged(at, tip, 4, 0.22), eye, wide * 0.45, 0.05, tint)
	mesh.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.visible = delay <= 0.0
	parent.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	var tw := mi.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_property(mi, "visible", true, 0.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)


static func _jagged(from: Vector3, to: Vector3, parts: int, wild: float) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	for i in range(1, parts):
		var k := float(i) / parts
		var loose := wild * sin(k * PI)
		out.append(from.lerp(to, k) + Vector3(randf_range(-loose, loose), randf_range(-loose, loose), randf_range(-loose, loose)))
	out.append(to)
	return out


static func _strip(mesh: ImmediateMesh, pts: PackedVector3Array, eye: Vector3, wide: float, thin: float, tint: Color) -> void:
	var n := pts.size()
	# A wide soft glow, then a white core.
	for layer: Array in [[4.5, Color(tint, 0.0), Color(tint, 0.42)], [1.0, Color(tint, 0.9), Color(1.5, 1.5, 1.6, 1.0)]]:
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		for i in n:
			var along := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side := along.cross((eye - pts[i]).normalized()).normalized() * wide * float(layer[0]) * 0.5 * lerpf(1.0, thin, float(i) / (n - 1))
			left.append(pts[i] - side)
			right.append(pts[i] + side)
		for i in n - 1:
			for half: Array in [[left[i], left[i + 1]], [right[i], right[i + 1]]]:
				for v: Array in [[half[0], layer[1]], [pts[i], layer[2]], [half[1], layer[1]], [half[1], layer[1]], [pts[i], layer[2]], [pts[i + 1], layer[2]]]:
					mesh.surface_set_color(v[1])
					mesh.surface_add_vertex(v[0])


# ---------------------------------------------------------------- pieces both looks use

static func _picture(picture: String) -> Texture2D:
	return Fx.glow_dot() if picture == "" else load("res://assets/fx/hits/%s.png" % picture)


static func _paint(picture: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = tint
	m.albedo_texture = _picture(picture)
	return m


## A picture that faces the camera.
static func _card(root: Node3D, picture: String, tint: Color, size: float, turn: float) -> MeshInstance3D:
	var mi := _quad(root, picture, tint, size)
	var cam := root.get_viewport().get_camera_3d()
	if cam != null:
		mi.global_basis = cam.global_basis.rotated(cam.global_basis.z.normalized(), turn)
	return mi


## A picture lying on the ground, under the red warnings.
static func _on_floor(root: Node3D, picture: String, tint: Color, size: float, at: Vector3, turn: float) -> MeshInstance3D:
	var mi := _quad(root, picture, tint, size)
	(mi.material_override as StandardMaterial3D).render_priority = 1
	mi.global_position = at
	mi.global_basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI * 0.5)
	return mi


static func _quad(root: Node3D, picture: String, tint: Color, size: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	mi.mesh = q
	mi.material_override = _paint(picture, tint)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func _set_alpha(a: float, mi: MeshInstance3D) -> void:
	(mi.material_override as StandardMaterial3D).albedo_color.a = a


static func _fade(mi: MeshInstance3D, from: float, seconds: float, ease_kind: Tween.EaseType = Tween.EASE_OUT, delay: float = 0.0) -> void:
	_set_alpha(from if delay <= 0.0 else 0.0, mi)
	mi.create_tween().tween_method(_set_alpha.bind(mi), from, 0.0, seconds).set_ease(ease_kind).set_trans(Tween.TRANS_QUAD).set_delay(delay)


static func _grow(mi: MeshInstance3D, from: float, to: float, seconds: float, delay: float = 0.0) -> void:
	# On the mesh's own size, because the node's basis already holds its turn.
	var q := mi.mesh as QuadMesh
	var full := q.size
	q.size = full * from
	mi.create_tween().tween_property(q, "size", full * to, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_delay(delay)


static func _spin(mi: MeshInstance3D, turn: float, seconds: float) -> void:
	mi.create_tween().tween_property(mi, "rotation:y", mi.rotation.y + turn, seconds)


static func _pieces(root: Node3D, kind: StringName, tint: Color, amount: int, size: float, speed: float, gravity: float, seconds: float) -> CPUParticles3D:
	var p := Fx.particles(Color.WHITE, amount, seconds, false, size)
	var m := _paint("%s_piece" % kind, Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	p.material_override = m
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	fade.colors = PackedColorArray([tint, tint, Color(tint, 0.0)])
	p.color_ramp = fade
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	if kind != &"water":
		p.angular_velocity_min = -260.0
		p.angular_velocity_max = 260.0
	p.emitting = true
	root.add_child(p)
	return p


## A short light on what is around the hit. Shares the limit with Fx.flash().
static func _light(root: Node3D, tint: Color, strength: float, seconds: float) -> void:
	if root.get_tree().get_node_count_in_group(&"fx_flash") >= 4:
		return
	var l := OmniLight3D.new()
	l.add_to_group(&"fx_flash")
	l.light_color = tint
	l.light_energy = strength
	l.omni_range = 6.0
	l.shadow_enabled = false
	root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, seconds)
	tw.tween_callback(l.queue_free)
