class_name RunRecorder
extends Node
## Counts your own player's numbers during a dungeon run (results-screen spec RS7). Every machine
## counts only its own player and shares the result when the run ends (RS8).

## Longer steps than this in one frame are a teleport (a checkpoint, a skip), not walking.
const STEP_LIMIT := 3.0

var stats := RunStats.new()
var player: Player
var _last_at: Vector3


func follow(p: Player) -> void:
	player = p
	_last_at = p.global_position
	p.jumped.connect(func() -> void: _count(&"jumps"))
	p.died.connect(func() -> void: _count(&"deaths"))
	p.damaged.connect(func(amount: float) -> void:
		if is_processing():
			stats.took(amount, player.max_health))
	p.combat.dealt_damage.connect(func(hit: HitInfo, _target: EnemyBase) -> void:
		if is_processing():
			stats.hit(hit.amount, hit.ability_name))
	p.combat.healed.connect(func(amount: float) -> void: _count(&"healing", amount))
	p.combat.interrupted.connect(func() -> void: _count(&"interrupts"))


## The run is over: nothing after this counts.
func finish() -> RunStats:
	set_process(false)
	return stats


func _count(key: StringName, amount: float = 1.0) -> void:
	if is_processing():
		stats.add(key, amount)


func _process(delta: float) -> void:
	if player == null:
		return
	var at := player.global_position
	var step := Vector2(at.x - _last_at.x, at.z - _last_at.z).length()
	_last_at = at
	if player.is_dead:
		return
	if step < STEP_LIMIT:
		stats.add(&"metres", step)
	if player.water_seconds > 0.0:
		stats.add(&"wet_seconds", delta)
	if player.auras.has(&"resting"):
		stats.add(&"rest_seconds", delta)
