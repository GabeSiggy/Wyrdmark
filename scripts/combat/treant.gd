class_name Treant
extends Node3D
## The Oathtree (specs/four-spells FS18): five saplings grown into one. It walks beside the Seer,
## heals the friend who is hurt the most, makes the weakest enemy bleed and stops casts.
## Enemies can't target it, like the saplings.

var combat: SaplingsSeerCombat
var ability: AbilityData
var left: float = 14.0
var interrupts: int = 0
var _beat: float = 0.5
var _next_stop: float = 0.0
var _body: Node3D
var _swing: float = 1.0


func _ready() -> void:
	_body = SaplingWalker.treant()
	add_child(_body)
	_body.scale = Vector3.ONE * 0.1
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	left -= delta
	if left <= 0.0 or not is_instance_valid(combat) or combat.player.is_dead:
		set_process(false)
		var tw := create_tween()
		tw.tween_property(_body, "scale", Vector3.ONE * 0.05, 0.4)
		tw.tween_callback(queue_free)
		return
	var t := combat.gt
	var foe := _weakest()
	_walk(foe, delta)
	_next_stop -= delta
	if _next_stop <= 0.0:
		for e in combat.enemies_within(global_position, t.treant_reach):
			if e.is_casting() and e.cast_interruptible and combat.interrupt_target(e):
				_next_stop = t.treant_interrupt_apart
				interrupts += 1
				_swing = 0.0
				Fx.streak(get_parent(), global_position + Vector3(0, 2.5, 0), e.center(), SaplingsSeerCombat.KIND_COLORS[Saplings.WILLOW], 0.12, 0.35)
				break
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = t.treant_beat
	var friend := combat.lowest_health_friend()
	if ClassCombat.unit_health_fraction(friend) < 1.0:
		Fx.streak(get_parent(), global_position + Vector3(0, 2.5, 0), ClassCombat.unit_center(friend), SaplingsSeerCombat.KIND_COLORS[Saplings.BIRCH], 0.07, 0.3)
		combat.heal_unit(friend, t.treant_heal)
	if foe != null:
		_swing = 0.0
		Fx.spikes(get_parent(), foe.global_position, Color(0.25, 0.4, 0.15), foe.body_radius + 0.6, 7, 1.3)
		foe.apply_dot(&"oathtree", combat, ability, t.treant_bleed, 1.0, 4.0, &"nature")
		combat.deal_damage(foe, t.treant_hit, &"nature", ability)


func _weakest() -> EnemyBase:
	var best: EnemyBase = null
	for e in combat.enemies_within(global_position, combat.gt.treant_reach):
		if e.health < e.max_health and (best == null or e.health < best.health):
			best = e
	return best


func _walk(foe: EnemyBase, delta: float) -> void:
	var p := combat.player
	var goal := p.global_position + p.facing() * 2.5 + p.global_basis.x * 2.6
	if foe != null and foe.global_position.distance_to(p.global_position) < 14.0:
		# Beside what it hits, so you can still see and aim at it.
		var line := foe.global_position - p.global_position
		line.y = 0.0
		var side := line.normalized().cross(Vector3.UP)
		goal = foe.global_position + side * (foe.body_radius + 2.2)
	var to := goal - global_position
	var step := to.limit_length(7.0 * delta) if to.length() < 25.0 else to
	global_position += step
	var look := (foe.global_position - global_position) if foe != null else to
	if Vector2(look.x, look.z).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), minf(1.0, 6.0 * delta))
	_swing = move_toward(_swing, 1.0, delta * 2.0)
	var stride := clampf(step.length() / maxf(delta, 0.001) / 7.0, 0.0, 1.0)
	_body.rotation = Vector3(-sin(PI * _swing) * 0.35, 0, sin(Game.time * 7.0) * 0.07 * stride)
	_body.position.y = absf(sin(Game.time * 7.0)) * 0.12 * stride
