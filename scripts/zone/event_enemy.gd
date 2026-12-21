class_name EventEnemy
extends Enemy
## A trash enemy spawned by a dynamic event. Same as any Enemy, plus: when it has no player to
## fight, it walks to the event's structure (the Shieling) and hits that instead (zone spec Z11).
## Pull it off with a hit or by walking close, like any enemy.

var objective: EventStructure = null


static func make(d: EnemyData) -> EventEnemy:
	var e := EventEnemy.new()
	e.data = d
	e.display_name = d.display_name
	e.max_health = d.max_health * Game.enemy_health_scale()
	e.body_color = d.body_color
	e.body_height = d.body_height
	e.body_radius = d.body_radius
	return e


func _goes_for_objective() -> bool:
	return not in_combat and not is_dead and objective != null and objective.health > 0.0


func desired_velocity() -> Vector3:
	if not _goes_for_objective():
		return super.desired_velocity()
	var to := objective.global_position - global_position
	to.y = 0.0
	if to.length() > data.attack_range + 2.0:
		return to.normalized() * data.move_speed
	return Vector3.ZERO


func _process(delta: float) -> void:
	super._process(delta)
	if not _goes_for_objective():
		return
	face_toward(objective.global_position)
	var to := objective.global_position - global_position
	to.y = 0.0
	if to.length() <= data.attack_range + 2.5:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_attack_timer = data.attack_interval
			objective.take_damage(dmg(data.attack_damage))
