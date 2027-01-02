class_name BriarWall
extends EnemyBase
## One piece of the thorn walls that grow where the Briar Hart ran (specs/glassmere/briar-hart.md BH2, BH3).
## It blocks the way and the sight. You can aim at it and break it. Fire does it quickly.

const TALL := 3.3
const THICK := 0.9
const SHAPES := 3
static var _made: Dictionary[String, ArrayMesh] = {}

var hart: BriarHart
## Pieces of one run belong together.
var trail: int = 0
var length: float = 4.0
var fire_times: float = 3.0
var dry: bool = false
var _look := MeshInstance3D.new()
var _shape: int = randi() % SHAPES
var _seen_for: float = 0.0
var _prick: float = 0.0


static func make(p_hart: BriarHart, from: Vector3, to: Vector3, p_trail: int) -> BriarWall:
	var b := BriarWall.new()
	b.hart = p_hart
	b.trail = p_trail
	b.length = from.distance_to(to)
	b.display_name = "Briars"
	b.max_health = p_hart.f("wall_health") * Game.enemy_health_scale()
	b.fire_times = p_hart.f("wall_fire")
	b.body_height = TALL
	b.body_radius = b.length * 0.5
	b.position = (from + to) * 0.5
	b.rotation.y = atan2(to.x - from.x, to.z - from.z) + PI * 0.5
	return b


func _build_body() -> void:
	collision_layer = LAYER_WORLD | LAYER_ENEMY
	collision_mask = 0
	solid.assign([get_rid()])
	var box := BoxShape3D.new()
	box.size = Vector3(length + 0.3, TALL, THICK)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = TALL * 0.5
	add_child(shape)
	_look.mesh = thorns(_shape, dry)
	_look.scale = Vector3(length / 4.0, 0.05, 1.0)
	add_child(_look)
	create_tween().tween_property(_look, "scale:y", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_build_name_label()
	_name_label.visible = false


## A tangle of thorn stems, four metres long. Dry ones are pale and in bloom, so you see they won't last.
static func thorns(which: int, dried: bool) -> ArrayMesh:
	var id := "%d%s" % [which, dried]
	if not _made.has(id):
		var s := Sculpt.new(900 + which)
		s.stuff = Sculpt.Stuff.BARK
		s.floor_dark = 0.0
		var stem := Color("7d6a52") if dried else Color("2c211a")
		for k in 15:
			var x := lerpf(-1.95, 1.95, (k + 0.5) / 15.0) + s.rng.randf_range(-0.12, 0.12)
			var lean := s.rng.randf_range(-1.0, 1.0)
			var high := s.rng.randf_range(2.5, 3.5)
			var thick := s.rng.randf_range(0.07, 0.15)
			var line: Array = []
			for i in 7:
				var t := i / 6.0
				line.append(Vector3(x + lean * t + sin(t * 5.0 + k) * 0.18, -0.2 + high * sin(t * 2.1) / sin(1.6), cos(t * 6.0 + k * 1.7) * 0.34))
			s.tube(line, thick, 0.02, s.vary(stem, 0.2), 6)
			for j in 9:
				var from: Vector3 = (line[j * 6 / 9] as Vector3).lerp(line[j * 6 / 9 + 1], 0.5)
				var out := Vector3(s.rng.randf_range(-1, 1), s.rng.randf_range(-0.2, 1), s.rng.randf_range(-1, 1)).normalized()
				s.tube([from, from + out * s.rng.randf_range(0.16, 0.34)], 0.028, 0.002, Color("a5502f") if dried else Color("7a3324"), 4)
		# Two long stems lie along it and hold it together.
		for y: float in [0.5, 1.3, 2.1]:
			s.tube([Vector3(-2.15, y, 0.15), Vector3(-0.7, y + 0.35, -0.2), Vector3(0.7, y - 0.1, 0.22), Vector3(2.15, y + 0.2, -0.1)], 0.13, 0.1, s.vary(stem, 0.2), 7)
		# Brambles fill the gaps: what stops your sight has to look like it does.
		for k in 18:
			s.ball(Vector3(0.52, 0.5, 0.17), Vector3(-1.75 + (k % 6) * 0.7, 0.4 + (k / 6) * 0.85 + 0.15 * sin(k * 2.0), 0.0), s.vary(Color("6f5c48") if dried else Color("231a14"), 0.25), 0.3, 2)
		s.stuff = Sculpt.Stuff.CLOTH
		for k in 70:
			var at := Vector3(s.rng.randf_range(-2.0, 2.0), s.rng.randf_range(0.4, 3.1), s.rng.randf_range(-0.42, 0.42))
			if dried:
				s.ball(Vector3(0.07, 0.04, 0.07), at, Color("f0e6dc"), 0.2, 1)
			else:
				s.ball(Vector3(0.1, 0.012, 0.06), at, s.vary(Color("9a3a1c"), 0.3), 0.0, 0, Vector3(s.rng.randf_range(-60, 60), k * 40.0, 0))
		_made[id] = s.mesh()
	return _made[id]


func dry_out() -> void:
	dry = true
	_look.mesh = thorns(_shape, true)


func can_take_arcs() -> bool:
	return false


## The Hart in front of it comes first when you aim at both.
func can_tab_to() -> bool:
	return hart == null or not hart.is_in_aim()


func incoming_damage_multiplier(hit: HitInfo) -> float:
	return super.incoming_damage_multiplier(hit) * (fire_times if hit.school == &"fire" else 1.0)


func _on_damaged(_hit: HitInfo) -> void:
	_seen_for = 3.0
	_name_label.visible = true


func _physics_process(_delta: float) -> void:
	pass


func knockback(_from: Vector3, _strength: float) -> void:
	pass


func pull_toward(_point: Vector3, _seconds: float) -> void:
	pass


## How far a point is from its flat outline. Below 0 is inside.
func distance_to(point: Vector3) -> float:
	var local := to_local(point)
	return maxf(absf(local.x) - length * 0.5, absf(local.z) - THICK * 0.5)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_seen_for -= delta
	_name_label.visible = _seen_for > 0.0
	_prick -= delta
	for p in Party.alive(get_tree()):
		var gap := distance_to(p.global_position)
		if gap < -0.1:
			# Never trap anyone inside.
			break_up()
			return
		# Hiding behind it is safe. Being thrown into it is not.
		var thrown := Vector2(p.external_velocity.x, p.external_velocity.z).length() > 3.0
		if gap < 0.7 and thrown and _prick <= 0.0 and hart != null and hart.is_engaged:
			_prick = 1.0
			p.take_damage(hart.dmg(hart.f("thorn_damage")), &"nature", "Thorns")


func break_up() -> void:
	if not is_dead:
		_die()


func _die() -> void:
	Fx.spray(get_parent(), global_position + Vector3.UP * 1.4, Color("5a3a26"), 30, 7.0, true, 0.8)
	Fx.sound(get_parent(), "hart_briar_break", global_position, -4.0)
	is_dead = true
	collision_layer = 0
	set_targeted(false)
	set_reticle_hover(false)
	_name_label.visible = false
	dots.clear()
	died.emit(self)
	var tw := create_tween()
	tw.tween_property(_look, "scale:y", 0.03, 0.25)
	tw.tween_callback(queue_free)
