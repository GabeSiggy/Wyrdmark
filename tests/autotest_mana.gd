extends Node
## Mana check: plays the simple rotation on one Training Yard dummy for 90s at each gear level
## and prints mana and damage every 15s. Used to tune mana pressure (a full boss fight should
## drain a good rotation close to empty but not out). Run with:
##   godot --headless --path . -- --autotest=mana

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func step(p: Player, target: EnemyBase) -> void:
	var c := p.combat
	p.targeting.set_target(target)
	if c.casting != null:
		return
	var to := target.global_position - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	if c.slate.runes.size() >= 3 and c.try_use(4):
		return
	if c.try_use(3):
		return
	if not target.is_soaked() and c.try_use(0):
		return
	if c.try_use(1):
		return
	c.try_use(2)


func run() -> void:
	await wait(0.5)
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var dummy: EnemyBase = null
	for e in p.targeting.alive_enemies():
		if e is TrainingDummy:
			dummy = e
			break
	var tiers: Array[int] = [0, 4]
	for tier in tiers:
		Game.gear_tier = tier
		Game.gear_changed.emit()
		p.combat.mana = p.combat.tuning.max_mana
		p.global_position = dummy.global_position + Vector3(0, 0.5, 8)
		var start_total := p.combat.meter_total
		var t := 0.0
		var low := p.combat.mana
		var dry := 0.0
		while t < 90.0:
			step(p, dummy)
			await wait(0.1)
			t += 0.1
			low = minf(low, p.combat.mana)
			if p.combat.mana < 12.0:
				dry += 0.1
			if is_equal_approx(fmod(t, 15.0), 0.0) or fmod(t + 0.05, 15.0) < 0.1:
				print("tier %d t=%2.0f mana %3.0f dps %5.0f" % [tier, t, p.combat.mana, (p.combat.meter_total - start_total) / t])
		print("tier %d lowest mana %.0f, seconds near empty %.1f, dps %.0f" % [tier, low, dry, (p.combat.meter_total - start_total) / 90.0])
	get_tree().quit()
