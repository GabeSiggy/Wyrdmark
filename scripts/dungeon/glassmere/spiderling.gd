class_name Spiderling
extends EnemyBase
## Comes down a thread while the Widow hangs (specs/glassmere/widow.md WU7). Small, quick and weak.

static var _made: ArrayMesh
var widow: WidowUnderTheLoom
var _bite_in: float = 1.2
var _shell := MeshInstance3D.new()
var _drop: float = 5.0


static func make(p_widow: WidowUnderTheLoom, at: Vector3) -> Spiderling:
	var s := Spiderling.new()
	s.widow = p_widow
	s.display_name = "Spiderling"
	s.max_health = p_widow.f("ling_health") * Game.enemy_health_scale()
	s.body_height = 1.1
	s.body_radius = 0.5
	s.position = at
	return s


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	shape.shape = ball
	shape.position.y = 0.5
	add_child(shape)
	if _made == null:
		var s := Sculpt.new(61)
		s.stuff = Sculpt.Stuff.BARK
		s.floor_dark = 0.0
		WidowModel.small(s)
		_made = s.mesh()
	_shell.mesh = _made
	_shell.position.y = _drop
	add_child(_shell)
	_build_name_label()


func desired_velocity() -> Vector3:
	var who := attack_target()
	if is_dead or _drop > 0.0 or who == null:
		return Vector3.ZERO
	var to := (who.global_position - global_position).slide(Vector3.UP)
	return to.normalized() * widow.f("ling_speed") if to.length() > 1.3 else Vector3.ZERO


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_drop = maxf(0.0, _drop - delta * 5.0)
	_shell.position.y = _drop + absf(sin(Game.time * 14.0)) * 0.05
	var who := attack_target() as Player
	if who == null or _drop > 0.0:
		return
	face_toward(who.global_position)
	_bite_in -= delta
	if _bite_in <= 0.0 and widow._flat(who.global_position, global_position) < 2.0:
		_bite_in = widow.f("ling_gap")
		who.take_damage(widow.dmg(widow.f("ling_damage")), &"nature", "Spiderling")
