extends "res://tests/autotest_action.gd"
## Exercise the full held-mouse chain without a bot target or simulated hit.
func run() -> void:
	await wait(0.8)
	p = Net.local_player()
	p.global_position = Vector3(-22, 0.1, 0)
	p.camera_yaw = 0
	p.camera_pitch = -0.15
	var storm := p.combat as StormcallerCombat
	var original: AbilityData = storm.pool["lightning_bolt"]
	var old_tuning := storm.tuning
	storm.enable_street_trial(preload("res://data/tuning/street_tempo.tres"))
	await wait(1.2)
	var dummy := p.targeting.aimed_enemy()
	check(original.cast_time == 2.0 and old_tuning.base_gcd == 1.5, "Control resources stay intact")
	check(storm.pool["lightning_bolt"].cast_time < 1.0 and storm.gcd_length() < 1.0, "Short cast and recovery")
	check(dummy != null and not dummy.is_soaked(), "Start on a dry target")
	hold(true)
	await wait(0.95)
	check(p.basic.beats == 2 and storm.static_stacks == 0 and not dummy.is_soaked(), "Two hits do not prime")
	await wait(0.6)
	check(p.basic.beats == 3 and storm.static_stacks == 1 and dummy.is_soaked(), "Third hit Soaks and charges")
	await wait(3.7)
	hold(false)
	check(p.basic.beats == 9 and storm.static_full(), "Three completed sequences prepare Overload")
	check(storm.try_use(storm.slot_of(&"lightning_bolt")), "Release charged Bolt")
	check(storm.casting == null and storm.static_stacks == 0, "Instant Bolt spends charge")
	print("SPARK failures ", failed)
	get_tree().quit(1 if failed else 0)
