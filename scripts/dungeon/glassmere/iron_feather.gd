class_name IronFeather
extends EnemyBase
## The iron feather on top of the Vane (specs/glassmere/nessa.md NG2, NG3). Its tip points where the wind
## blows to. Hit it and it turns a quarter, and the wind follows. Nothing can break it.

const HIGH := 3.1
const IRON := Color("4a474a")
static var _blade: ArrayMesh
static var _post: ArrayMesh

var nessa: NessaOfTheGale
var _turner := Node3D.new()
var _shine: OmniLight3D
var _glow := StandardMaterial3D.new()
var _shown: MeshInstance3D
var _yaw: float = 0.0
var _swing: float = 3.0
## A shot takes a moment to arrive, and by then you may look elsewhere.
const FORGIVES := 1.2
var _aimed_at: float = -99.0


static func make(p_nessa: NessaOfTheGale, at: Vector3) -> IronFeather:
	var b := IronFeather.new()
	b.nessa = p_nessa
	b.display_name = "The Iron Feather"
	b.max_health = 1000.0
	b.body_height = 3.6
	b.body_radius = 0.7
	b.position = at
	return b


func _build_body() -> void:
	collision_layer = LAYER_WORLD | LAYER_ENEMY
	collision_mask = 0
	solid.assign([get_rid()])
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = 0.3
	post.height = 3.6
	shape.shape = post
	shape.position.y = 1.8
	add_child(shape)
	var stand := MeshInstance3D.new()
	stand.mesh = _make_post()
	add_child(stand)
	_turner.position.y = HIGH
	add_child(_turner)
	_shown = MeshInstance3D.new()
	_shown.mesh = _make_blade()
	_turner.add_child(_shown)
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.albedo_color = Color(1.0, 0.7, 0.25, 0.0)
	_shown.material_overlay = _glow
	_shine = OmniLight3D.new()
	_shine.light_color = Color("ffb860")
	_shine.light_energy = 0.0
	_shine.omni_range = 9.0
	_turner.add_child(_shine)
	_build_name_label()
	_name_label.visible = false


static func _make_post() -> ArrayMesh:
	if _post == null:
		var s := Sculpt.new(61)
		s.stuff = Sculpt.Stuff.IRON
		s.tube([Vector3.DOWN * 0.4, Vector3.UP * 1.6, Vector3.UP * 3.3], 0.2, 0.1, IRON, 10)
		for y: float in [0.5, 1.6, 2.7]:
			s.cyl(0.25, 0.25, 0.12, Vector3.UP * y, IRON.lightened(0.1), 10)
		s.stuff = Sculpt.Stuff.ROCK
		for k in 9:
			var a := k * TAU / 9.0
			s.ball(Vector3(0.34, 0.26, 0.3), Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), s.vary(Color("6f6a62"), 0.2), 0.2, 1, Vector3(0, k * 50.0, 0))
		_post = s.mesh()
	return _post


## One long feather, five metres, tip towards -Z. Never a wheel with arms.
static func _make_blade() -> ArrayMesh:
	if _blade == null:
		var s := Sculpt.new(62)
		s.stuff = Sculpt.Stuff.IRON
		s.floor_dark = 0.0
		var spine := func(t: float) -> Vector3: return Vector3(0.1 * sin(t * 3.0), 0.16 * sin(t * PI), lerpf(1.7, -3.3, t))
		var line: Array = []
		for i in 13:
			line.append(spine.call(i / 12.0))
		s.tube(line, 0.085, 0.02, IRON.lightened(0.15), 8)
		for k in 46:
			var t := lerpf(0.2, 0.99, k / 45.0)
			var wide := 0.62 * pow(sin(clampf((t - 0.12) / 0.9, 0.0, 1.0) * PI), 0.55)
			for side: float in [-1.0, 1.0]:
				# A split in the vane, as in any feather that has been outdoors.
				if side > 0.0 and k in [17, 18, 31]:
					continue
				var root: Vector3 = spine.call(t)
				var tip := root + Vector3(side * wide, 0.05, -0.5)
				s.tube([root, root.lerp(tip, 0.5) + Vector3(side * 0.05, 0.02, 0), tip], 0.05, 0.012, s.vary(Color("6b5a44") if k % 3 else IRON, 0.18), 5)
		_blade = s.mesh()
	return _blade


## Turns towards a wind direction in this many seconds.
func point(dir: Vector3, seconds: float) -> void:
	_yaw = atan2(-dir.x, -dir.z)
	_swing = absf(angle_difference(_turner.rotation.y, _yaw)) / maxf(seconds, 0.05)
	if seconds <= 0.0:
		_turner.rotation.y = _yaw
	else:
		Fx.sound(get_parent(), "nessa_feather", global_position + Vector3.UP * HIGH, -2.0)


func _process(delta: float) -> void:
	super._process(delta)
	var me := get_tree().get_first_node_in_group(&"player") as Player
	if me != null and me.targeting.reticle_target == self:
		_aimed_at = Game.time
	_turner.rotation.y = rotate_toward(_turner.rotation.y, _yaw, _swing * delta)
	_shown.rotation.z = sin(Game.time * 5.0) * 0.05
	var ready := nessa != null and nessa.is_engaged and nessa.feather_ready()
	var now := 0.0
	if ready:
		now = 1.0 if nessa.would_fall() else 0.22
	var a := move_toward(_glow.albedo_color.a, now * (0.75 + 0.25 * sin(Game.time * 14.0) if now == 1.0 else 1.0), delta * 5.0)
	_glow.albedo_color.a = a
	_shine.light_energy = a * 5.0


func can_take_arcs() -> bool:
	return false


## She comes first when you aim at both.
func can_tab_to() -> bool:
	return nessa != null and nessa.is_engaged and not nessa.is_in_aim()


func take_hit(hit: HitInfo) -> void:
	# Only a hit you meant: a wide swing or a falling star that grazes it doesn't count.
	var who := hit.source as Player
	if nessa == null or not nessa.is_engaged or who == null or hit.amount <= 0.0:
		return
	if who.targeting.resolve_enemy() == self or Game.time - _aimed_at < FORGIVES:
		nessa.feather_hit(who)


func apply_soaked(_seconds: float) -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


func shows_health() -> bool:
	return false
