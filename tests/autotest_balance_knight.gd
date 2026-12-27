extends Node
## Checks the trial balance-scale Knight (specs/balance-knight) in the Training Yard:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=balance_knight --class=barrow_knight
## Add --compare to print how it does against the normal Knight in two made-up fights.
## With --compare, --only=blood,turn runs just those ways to play ("today" is the normal Knight), and
## --set=blood_lifesteal_per_step:0.04 tries another number.
## Add --shots to only save pictures of the spine and the circle (needs a window; keep --fixed-fps 60).

const ClassBot = preload("res://tests/class_bot.gd")
const FIGHT_SECONDS := 180.0
## [seconds between hits, damage, first hit]
const FIGHTS := {
	"small hits": [[1.0, 800.0, 1.0]],
	"big slams": [[2.0, 500.0, 1.0], [15.0, 5000.0, 8.0]],
}

var failures: int = 0
var p: Player
var c: ClassCombat
var t: BalanceKnightCombat
var d: EnemyBase


func _ready() -> void:
	# Nothing is drawn between the pictures. That is several times faster without a graphics card, and
	# works because --fixed-fps keeps the game's clock steady.
	if "--shots" in OS.get_cmdline_user_args():
		RenderingServer.render_loop_enabled = false
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(cond: bool, what: String) -> void:
	print("  ok   " if cond else "  FAIL ", what)
	if not cond:
		failures += 1


func run() -> void:
	await wait(0.6)
	_find()
	if "--compare" in OS.get_cmdline_user_args():
		await _compare()
	elif "--shots" in OS.get_cmdline_user_args():
		await _pictures()
	else:
		await _rules()
	print("BALANCE DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _find() -> void:
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	t = c as BalanceKnightCombat
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	for e in p.targeting.alive_enemies():
		if d == null or not is_instance_valid(d) or e.spawn_position.distance_to(Vector3(-22, 0, -10)) < 1.0:
			d = e


## Uses the real stone, which reloads the yard.
func _use_stone() -> void:
	(get_tree().current_scene.get_node("BalanceStone") as BalanceStone).interact(p)
	await wait(1.0)
	d = null
	_find()


func _stand_by_dummy() -> void:
	p.global_position = d.global_position + Vector3(0, 0.3, 3)
	p.camera_yaw = 0.0
	p.rotation.y = 0.0
	p.targeting.set_target(d)


func _fresh(step: int) -> void:
	p.auras.clear()
	d.auras.clear()
	d.dots.clear()
	d.health = d.max_health
	p.health = p.max_health * 0.5
	t.cooldowns.reset_all()
	t.grit = 100.0
	t._turn_bonus_until = -1.0
	t.scale.move_to(step)
	_stand_by_dummy()


func press(id: StringName) -> bool:
	t.cooldowns.gcd_remaining = 0.0
	return t.try_use(t.slot_of(id))


func _rules() -> void:
	check(t == null, "BK10 the game starts with the normal Knight")
	var normal_cost := c.ability(&"barrow_verdict").resource_cost
	await _use_stone()
	check(t != null, "BK10 the stone turns the trial on")
	if t == null:
		return
	var bt := t.bt
	check(t.slot_of(&"turn_the_scale") >= 0 and t.slot_of(&"rot_field") < 0, "BK6 Turn the Scale takes Rot Field's button")
	check(t.loadout.bar().has("rot_field"), "BK6 the saved loadout still has Rot Field")
	await wait(0.2)

	_fresh(0)
	t.grit = 0.0
	press(&"marrow_rend")
	check(t.scale.position == -bt.steps_per_vow and is_equal_approx(t.grit, bt.builder_grit), "BK2 Marrow Rend tips toward Grave and gives Grit")
	press(&"barrow_cleave")
	check(t.scale.position == -bt.steps_per_vow, "BK2 Cleave doesn't tip the scale")
	press(&"leeching_strike")
	check(t.scale.position == -bt.steps_per_vow + bt.steps_back_per_vow, "BK2 the other side pulls back faster")

	# What each step does.
	_fresh(-10)
	check(t.shown_steps() == Vector2(10, 0), "BK5 BK12 the spine and the circle show ten steps of Grave")
	check(is_equal_approx(t.damage_taken_multiplier(), 1.0 - 10 * bt.grave_reduction_per_step), "BK3 full Grave soaks damage")
	var before := p.health
	t.heal_unit(p, 1000.0, false, false)
	var grave_heal := p.health - before
	_fresh(0)
	before = p.health
	t.heal_unit(p, 1000.0, false, false)
	check(is_equal_approx(grave_heal, (p.health - before) * (1.0 - 10 * bt.grave_healing_cut_per_step)), "BK3 full Grave weakens your own healing")
	var level_hit := t.deal_damage(d, 1000.0, &"physical", null).amount
	_fresh(10)
	check(is_equal_approx(t.damage_taken_multiplier(), 1.0 + 10 * bt.blood_damage_taken_per_step), "BK3 full Blood takes more damage")
	before = p.health
	var blood_hit := t.deal_damage(d, 1000.0, &"physical", null).amount
	check(p.health > before + blood_hit * 0.25, "BK3 full Blood has lifesteal")
	check(is_equal_approx(level_hit, blood_hit * (1.0 + bt.level_damage_bonus)), "BK3 level hits harder")

	# Spenders.
	_fresh(0)
	t.grit = bt.spender_grit - 1.0
	check(not press(&"barrow_verdict"), "BK4 no spender without the Grit")
	_fresh(-6)
	check(press(&"barrow_verdict") and is_equal_approx(t.grit, 100.0 - bt.spender_grit), "BK4 a spender costs Grit")
	check(t.scale.position == -6, "BK4 a spender doesn't move the scale")
	check(p.auras.has(&"bone_shield") and p.auras.has(&"bone_ward") and not p.auras.has(&"blood_mend"), "BK4 Grave side: shield and ward")
	_fresh(6)
	press(&"barrow_verdict")
	check(p.auras.has(&"blood_mend") and not p.auras.has(&"bone_ward"), "BK4 Blood side: heals")
	_fresh(0)
	press(&"barrow_verdict")
	check(not p.auras.has(&"blood_mend") and not p.auras.has(&"bone_ward"), "BK4 level: neither")
	for id: StringName in [&"barrow_verdict", &"grave_volley", &"bonewhirl", &"headsmans_due"]:
		for step: int in [-6, 0, 6]:
			_fresh(step)
			var full := d.health
			t._execute(t.ability(id), d)
			await wait(1.2)
			check(d.health < full, "BK4 %s hurts at %d" % [id, step])
			t.end_follow_zone(&"bonewhirl")

	# Turning.
	_fresh(0)
	check(not press(&"turn_the_scale"), "BK6 nothing to turn when level")
	_fresh(6)
	check(press(&"turn_the_scale") and t.scale.position == -6, "BK6 it flips to the same step on the other side")
	check(not press(&"turn_the_scale"), "BK6 it has a cooldown")
	press(&"barrow_verdict")
	check(is_equal_approx(t.grit, 100.0 - bt.spender_grit + t.kt.weave_grit_refund), "BK7 the first spender after a turn gets the bonus")
	var grit := t.grit
	press(&"barrow_verdict")
	check(is_equal_approx(t.grit, grit - bt.spender_grit), "BK7 only the first one")

	# The Crown.
	_fresh(6)
	t._execute(t.ability(&"crown_of_the_barrow_king"), null)
	check(is_equal_approx(t.damage_taken_multiplier(), 1.0 - bt.reach * bt.grave_reduction_per_step), "BK8 the Crown soaks like full Grave, without Blood's price")
	press(&"barrow_verdict")
	check(p.auras.has(&"bone_ward") and p.auras.has(&"blood_mend"), "BK8 crowned spenders do everything")

	_fresh(5)
	p.gain_rune(t.rune_types.find(&"grave"))
	check(t.scale.position == 5 - bt.steps_back_per_vow, "BK9 a free Grave vow tips toward Grave")
	_fresh(-2)
	p.gain_rune(t.rune_types.find(&"bone"))
	check(t.scale.position == -2 - bt.steps_per_vow, "BK9 so does a free Bone vow")
	check(t.rune_carved_by(t.pool["cairn_slam"]) == &"grave", "BK2 Cairn Slam tips toward Grave")
	for file: String in t.pool:
		var text: String = (t.pool[file] as AbilityData).tooltip
		check(not text.contains("Swears") and not text.contains("Bone side") and not text.contains("toward Bone"), "BK2 %s doesn't talk about swearing or a Bone side" % file)
	t.reset_for_respawn()
	check(t.scale.position == 0, "BK5 dying puts the scale back to level")
	await _use_stone()
	check(t == null and c is BarrowKnightCombat, "BK10 the stone brings the normal Knight back")
	check(c.ability(&"barrow_verdict").resource_cost == normal_cost, "BK10 the normal Knight's numbers didn't change")
	check(c.slot_of(&"rot_field") >= 0, "BK10 Rot Field is back")


func _pictures() -> void:
	await _use_stone()
	for step: int in [0, 7, 10, -7, -10]:
		_fresh(step)
		# Long enough for the drops to hang and fall.
		for i in 5:
			t.scale.move_to(step)
			t._rune_fade_timer = 0.0
			await wait(0.5)
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await RenderingServer.frame_post_draw
		var path := "user://balance_%d.png" % step
		get_viewport().get_texture().get_image().save_png(path)
		RenderingServer.render_loop_enabled = false
		print("picture ", ProjectSettings.globalize_path(path))


# ---------------------------------------------------------------- comparing with the normal Knight

func _compare() -> void:
	Game.party_size = 3
	var ways: PackedStringArray = ["today", "level", "grave", "blood", "turn"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			ways = arg.trim_prefix("--only=").split(",")
	if "today" in ways:
		for f: String in FIGHTS:
			await _fight(f, "today")
	await _use_stone()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--set="):
			var kv := arg.trim_prefix("--set=").split(":")
			t.bt.set(kv[0], str_to_var(kv[1]))
	for f: String in FIGHTS:
		for how in ways:
			if how != "today":
				await _fight(f, how)


## One 3 minute fight: hits on a timer, and a healer who only steps in below 55%.
func _fight(fight: String, how: String) -> void:
	seed(5)
	p.auras.clear()
	d.auras.clear()
	d.dots.clear()
	d.health = d.max_health
	c.reset_for_respawn()
	_stand_by_dummy()
	p.health = p.max_health
	c.meter_start = -1.0
	c.meter_total = 0.0
	c.meter_heal_total = 0.0
	var start := Game.time
	var next: Array[float] = []
	for h: Array in FIGHTS[fight]:
		next.append(h[2])
	var healer := 0.0
	var low := 1.0
	var spends := [0]
	var count := func(a: AbilityData) -> void:
		if a.is_spender():
			spends[0] += 1
	c.ability_used.connect(count)
	while Game.time - start < FIGHT_SECONDS:
		var at := Game.time - start
		for i in next.size():
			if at >= next[i]:
				var h: Array = FIGHTS[fight][i]
				next[i] += h[0]
				p.take_damage(h[1], &"physical", "Test", false)
				low = minf(low, p.health / p.max_health)
		if p.health < p.max_health * 0.55:
			var was := p.health
			p.health = minf(p.max_health, p.health + p.max_health * 0.25)
			healer += p.health - was
		d.health = d.max_health
		_stand_by_dummy()
		if how == "today":
			_play_today()
		else:
			_play_trial(how, at)
		await get_tree().process_frame
	c.ability_used.disconnect(count)
	print("%-11s %-6s damage %4d/s  self-heal %4d/s  healer %4d/s  lowest %3d%%  spenders %.1f/min" % [fight, how,
		c.meter_total / FIGHT_SECONDS, c.meter_heal_total / FIGHT_SECONDS, healer / FIGHT_SECONDS, low * 100, spends[0] * 60.0 / FIGHT_SECONDS])


func _use(ids: Array) -> void:
	for id in ids:
		if ClassBot.use(c, id):
			return


func _play_today() -> void:
	if c.cooldowns.gcd_remaining > 0.0:
		return
	if (c as BarrowKnightCombat).grit >= 40.0 and p.health < p.max_health * 0.6 and ClassBot.use(c, &"deaths_toll"):
		return
	if c.slate.runes.size() >= 3 and ClassBot.use(c, &"barrow_verdict"):
		return
	_use([&"leeching_strike", &"marrow_rend", &"barrow_cleave"])


func _play_trial(how: String, at: float) -> void:
	var to_slam := 15.0 - fposmod(at - 8.0, 15.0)
	var want := how
	if how == "turn":
		# Settle on Blood, turn to Grave just before a slam, and turn back when the button is ready again.
		if (to_slam < 2.5) != (t.scale.position < 0) and absi(t.scale.position) >= 4:
			ClassBot.use(c, &"turn_the_scale")
		want = "grave" if t.scale.position < 0 else "blood"
	if c.cooldowns.gcd_remaining > 0.0:
		return
	var side: String = String(t.scale.side())
	if (side == how or (how == "turn" and side != "level")) and ClassBot.use(c, &"barrow_verdict"):
		return
	if want == "level":
		_use([&"leeching_strike", &"marrow_rend", &"barrow_cleave"] if t.scale.position <= 0 else [&"marrow_rend", &"barrow_cleave"])
	elif want == "grave":
		_use([&"marrow_rend", &"barrow_cleave"])
	else:
		_use([&"leeching_strike", &"barrow_cleave"])
