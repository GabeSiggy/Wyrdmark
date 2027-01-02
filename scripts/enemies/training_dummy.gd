class_name TrainingDummy
extends EnemyBase
## A target dummy that never really dies: it refills when emptied and walks back to its post.
## A sparring dummy (hit_back_damage above 0) swings back at a player standing close who has
## hit it recently, so tanks can practise turning damage into Grit.

## Damage per swing; 0 = a plain dummy that never hits back.
var hit_back_damage: float = 0.0
var hit_back_seconds: float = 2.0
var hit_back_range: float = 6.0
## It walks this far to either side of its post.
var patrol := Vector3.ZERO
## It starts a spell now and then that does nothing, so you can practise stopping one.
var mumbles: bool = false
var _next_mumble: float = 2.0
var _swing_timer: float = 2.0
var _last_hit_time: float = -100.0


func _init() -> void:
	display_name = "Training Dummy"
	max_health = 1000000.0
	body_color = Color(0.62, 0.47, 0.3)
	body_height = 2.0
	body_radius = 0.45


func _make_model() -> CharacterModel:
	return DummyModel.new().build(body_color)


func _on_damaged(_hit: HitInfo) -> void:
	_last_hit_time = Game.time


func _process(delta: float) -> void:
	super._process(delta)
	if mumbles and not is_casting():
		_next_mumble -= delta
		if _next_mumble <= 0.0:
			_next_mumble = 4.0
			start_cast("Mumbled Spell", 3.0, true, func() -> void: pass)
	if is_puppet() or hit_back_damage <= 0.0 or Game.time - _last_hit_time > 5.0:
		return
	var p := attack_target()
	if p == null or p.is_dead or p.global_position.distance_to(global_position) > hit_back_range:
		return
	_swing_timer -= delta
	if _swing_timer <= 0.0:
		_swing_timer = hit_back_seconds
		face_toward(p.global_position)
		Fx.cone(get_parent(), global_position, forward(), 60.0, 2.5, Color(1.0, 0.5, 0.3), 0.25)
		p.take_damage(hit_back_damage, &"physical", display_name)


func _die() -> void:
	# Dummies refill instead of dying.
	health = max_health
	Fx.burst(get_parent(), center(), Color(1, 1, 1), 1.0)


func desired_velocity() -> Vector3:
	# Walk slowly back to the post after being pulled around.
	if patrol != Vector3.ZERO:
		var goal := spawn_position + patrol * sin(Game.time * 0.55) - global_position
		goal.y = 0.0
		return goal.limit_length(1.0) * minf(5.0, goal.length() * 3.0)
	var to := spawn_position - global_position
	to.y = 0.0
	if to.length() < 0.2:
		return Vector3.ZERO
	return to.normalized() * minf(1.5, to.length())
