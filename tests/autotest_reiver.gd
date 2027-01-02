extends Node
## Stephen's Reiver, the rough trial class (specs/stephens-reiver), in the Training Yard:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=reiver --four-spells --first-person --class=stephens_reiver [--fury]
## Add --compare to print damage per second, or --out=/tmp/reiver to save pictures (needs a window).

var failures := 0
var p: Player
var c: StephensReiverCombat
var d: EnemyBase


func _ready() -> void:
	if "--out=" in " ".join(OS.get_cmdline_user_args()):
		RenderingServer.render_loop_enabled = false
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func check(cond: bool, what: String) -> void:
	print("  ok   " if cond else "  FAIL ", what)
	if not cond:
		failures += 1


func run() -> void:
	await wait(0.8)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat as StephensReiverCombat
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	d = _named("Lone Dummy")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			await _pictures(arg.trim_prefix("--out="))
			get_tree().quit()
			return
	if "--compare" in OS.get_cmdline_user_args():
		await _compare()
	elif StephensReiverCombat.two_guns():
		await _fury()
	else:
		await _sniper()
	print("REIVER DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _named(label: String) -> EnemyBase:
	for e in p.targeting.alive_enemies():
		if e.display_name == label:
			return e
	return null


## Stands `gap` metres from an enemy and looks at a point this share up its body.
func _aim(e: EnemyBase, gap: float, up: float = 0.5) -> void:
	p.velocity = Vector3.ZERO
	p.external_velocity = Vector3.ZERO
	p.global_position = e.global_position + Vector3(0, 0.05, gap)
	await wait(0.15)
	_look(e, up)
	await wait(0.05)


func _look(e: EnemyBase, up: float = 0.5) -> void:
	var to := e.global_position + Vector3.UP * e.body_height * up - p.camera.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	p.camera_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _button(which: MouseButton, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = which
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * 0.5
	event.global_position = event.position
	Input.parse_input_event(event)


func _cast(id: StringName, target: EnemyBase = null, seconds: float = 0.1) -> void:
	c.cooldowns.reset_all()
	c._execute(c.ability(id), target)
	await wait(seconds)


func _hurt(what: Callable) -> float:
	var total := [0.0]
	var count := func(h: HitInfo, t: EnemyBase) -> void: total[0] += h.amount if t == d else 0.0
	c.dealt_damage.connect(count)
	await what.call()
	c.dealt_damage.disconnect(count)
	return total[0]


func _sniper() -> void:
	check(p.eye_weapon != null and p.eye_weapon.long_gun != null, "SR14 the long gun is in his hands")
	check(p.model.find_child("LongGun", true, false) != null and p.model.find_child("HareMask", true, false) != null, "SR14 and on the body others see")
	# SR1: aim decides.
	await _aim(d, 30.0)
	var body: float = await _hurt(func() -> void:
		c.fire_weapon()
		await wait(0.05))
	check(body > 0.0 and c.row.hits == 1, "SR1 a shot from 30 metres lands")
	await _aim(d, 30.0, 0.88)
	var head: float = await _hurt(func() -> void:
		c.fire_weapon()
		await wait(0.05))
	check(is_equal_approx(head, body * c.rt.weak_multiplier), "SR1 the top of the body is a weak spot")
	p.camera_yaw += 0.06
	await wait(0.05)
	c.fire_weapon()
	check(c.row.hits == 0 and c.crowned == null, "SR3 a near miss hits nothing and the row starts over")
	# SR3, SR4 with the real mouse button.
	await _aim(d, 20.0)
	c.row.fury = 0.0
	_button(MOUSE_BUTTON_LEFT, true)
	await wait(4.6)
	_button(MOUSE_BUTTON_LEFT, false)
	check(c.row.hits >= 5 and c.crowned == d and d.auras.has(&"crowned"), "SR4 five hits in a row crown it")
	check(c.row.fury > 50.0, "SR3 and filled the Fury bar (%d)" % int(c.row.fury))
	check(c.slot_highlighted(c.ability(&"heartseeker")), "SR6 Heartseeker lights up")
	check(c.song.layers >= 3, "SR12 three instruments play")
	# SR6
	await _aim(d, 20.0)
	c.row.fury = 100.0
	var big: float = await _hurt(func() -> void:
		check(c.try_use(0), "SR6 Heartseeker starts")
		await wait(1.0))
	check(c.row.fury < 1.0 and c.crowned == null, "SR6 it takes all the Fury and the Crown")
	await wait(0.4)
	c.row.fury = 100.0
	var plain: float = await _hurt(func() -> void: await _cast(&"heartseeker"))
	check(big > plain * 1.4 and plain > body * 6.0, "SR6 the Crown makes it hit harder (%d, %d without)" % [int(big), int(plain)])
	p.camera_pitch = 0.9
	await wait(0.05)
	c.row.fury = 100.0
	await _cast(&"heartseeker")
	check(c.row.fury > 45.0 and c.row.fury < 55.0, "SR6 hitting nobody keeps half the Fury")
	# SR2
	await _aim(d, 20.0)
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	c.cooldowns.reset_all()
	_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.05)
	_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.1)
	check(not d.is_casting() and c.sight <= 0.0, "SR2 a tap on right click stops a cast")
	_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	check(c.sight >= 1.0 and p.camera.fov < Settings.eye_fov * 0.6 and p.slow_multiplier() < 0.7, "SR2 holding it looks through the stone")
	_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.5)
	check(c.sight <= 0.0 and is_equal_approx(p.camera.fov, Settings.eye_fov), "SR2 and letting go looks up again")
	# SR7
	await _cast(&"trick_rounds")
	check(c.tricks.size() == 3, "SR7 three changed shots")
	c.fire_weapon()
	check(d.auras.has(&"rooted"), "SR7 thorns hold it")
	c.fire_weapon()
	check(d.has_dot(&"bogfire"), "SR7 bogfire burns it")
	d.auras.apply(&"warded", 20.0, 0.5)
	c.fire_weapon()
	check(not d.auras.has(&"warded") and c.tricks.is_empty(), "SR7 cold iron breaks a shield")
	d.start_cast("Test", 5.0, true, func() -> void: pass)
	c.row.fury = 0.0
	await _cast(&"snapped_string", null, 0.05)
	check(not d.is_casting() and c.row.fury > 20.0, "SR7 Snapped String stops a cast and gives Fury")
	c.cooldowns.reset_all()
	c.row.fury = 100.0
	check(not c.try_use(3), "SR7 Last Word waits until it is nearly done")
	var frail := _named("Frail Dummy")
	await _aim(frail, 12.0)
	frail.health = frail.max_health * 0.2
	c.cooldowns.reset_all()
	check(c.try_use(3), "SR7 then it goes off")
	# SR5
	p.global_position = Vector3(0, 0.1, 10)
	p.camera_yaw = 0.0
	await wait(0.4)
	var from := p.global_position
	c.cooldowns.reset_all()
	check(c.try_use(FourSpells.MOVE_SLOT), "SR5 Moth Boots")
	var top := 0.0
	var air := 0.0
	for i in 200:
		await get_tree().physics_frame
		if p.is_on_floor() and i > 5:
			break
		top = maxf(top, p.global_position.y)
		air += 1.0 / 60.0
	check(p.global_position.z - from.z > 5.0 and top > 2.5 and air > 1.2, "SR5 back %.1f m, up %.1f m, %.1f s in the air" % [p.global_position.z - from.z, top, air])
	# SR8 and the rest of his spells.
	await _aim(d, 8.0)
	await _cast(&"stephens_day", null, 0.5)
	check(d.auras.has(&"stunned") and c.haste() > 0.25 and c.song.layers == ReiverSong.ALL, "SR8 Stephen's Day: it dances, he is faster, and the whole song plays")
	d.auras.clear()
	await _cast(&"you_and_me", d)
	check(c.damage_taken_multiplier() > 1.0 and c._class_damage_multiplier(d, &"physical") > 1.2, "SR10 You and Me")
	d.auras.clear()
	c.cast_point = d.global_position + Vector3(3, 0, 0)
	await _cast(&"loud_distraction", null, 1.0)
	check(d.global_position.distance_to(c.cast_point) < 2.2, "SR10 Loud Distraction pulls it over")
	d._pull_remaining = 0.0
	d.global_position = d.spawn_position
	await _shrug()
	c.on_player_died()
	check(c.row.fury == 0.0 and c.row.hits == 0, "SR3 death ends the row")
	# Time without a hit.
	c.row.fury = 50.0
	c.row.quiet = 0.0
	await wait(2.0)
	check(c.row.fury == 50.0, "SR3 Fury waits a moment")
	await wait(2.5)
	check(c.row.fury < 45.0, "SR3 then it drains")


func _shrug() -> void:
	await _cast(&"shrug_it_off")
	var heavy := p.max_health * 0.2
	var light := p.take_damage(p.max_health * 0.01, &"physical", "Test")
	check(light > 0.0 and p.auras.has(&"shrug_it_off"), "SR10 Shrug It Off ignores a small hit")
	var big := p.take_damage(heavy, &"physical", "Test")
	check(big < heavy * 0.3 and not p.auras.has(&"shrug_it_off"), "SR10 and blocks the heavy one")


func _fury() -> void:
	check(p.eye_weapon.long_gun.two and p.model.find_child("SecondGun", true, false) != null, "SR9 two guns")
	check(c.slot_of(&"first_through_the_door") == 0 and c.slot_of(&"ringing_steel") == 1, "SR9 his close spells are on the bar")
	await _aim(d, 2.4)
	c.row.fury = 0.0
	_button(MOUSE_BUTTON_LEFT, true)
	await wait(2.2)
	check(p.basic.beats >= 4 and c.row.fury > 15.0, "SR9 cuts and a blast build Fury (%d)" % int(c.row.fury))
	_button(MOUSE_BUTTON_LEFT, false)
	var before := c.row.fury
	p.take_damage(p.max_health * 0.1, &"physical", "Test")
	check(c.row.fury > before + 5.0, "SR9 so does being hit")
	c.row.add(100.0)
	await wait(0.1)
	check(c.enraged() and c.haste() > 0.2 and p.slow_multiplier() > 1.1, "SR9 full Fury: Enraged")
	var left := p.auras.remaining(&"enraged")
	c.cooldowns.reset_all()
	check(c.try_use(1), "SR9 Ringing Steel")
	check(p.auras.remaining(&"enraged") > left + 1.0, "SR9 spending Fury keeps it going")
	p.health = p.max_health * 0.5
	before = p.health
	c.fire_weapon()
	check(p.health > before, "SR9 rage heals a little per hit")
	p.auras.remove(&"enraged")
	c.row.fury = 0.0
	await _aim(d, 14.0)
	await _cast(&"first_through_the_door", d, 0.6)
	check(p.global_position.distance_to(d.global_position) < 3.5 and c.row.fury > 20.0 and d.auras.has(&"stunned"), "SR9 First Through the Door")
	await _shrug()
	var rack := get_tree().current_scene.get_node("GunRack") as GunRack
	check(rack.current_prompt(p).contains("sniper"), "SR9 the rack offers the long gun")
	rack.interact(p)
	await wait(1.2)
	p = get_tree().get_first_node_in_group(&"player") as Player
	check(not StephensReiverCombat.two_guns() and p.combat.slot_of(&"heartseeker") == 0, "SR9 and gives it back, with its spells")


## A bot that never misses, so this is the most he can do on a target that stands still.
func _compare() -> void:
	var total := [0.0]
	c.dealt_damage.connect(func(h: HitInfo, _t: EnemyBase) -> void: total[0] += h.amount)
	var fury := StephensReiverCombat.two_guns()
	await _aim(d, 2.4 if fury else 20.0)
	_button(MOUSE_BUTTON_LEFT, true)
	var until := Game.time + 40.0
	while Game.time < until:
		for i in 3:
			var a := c.abilities[i]
			if a.slot_kind == "guard" or a.slot_kind == "interrupt" or c.casting != null or not c.cooldowns.is_ready(a.id, a.on_gcd):
				continue
			if a.id == &"heartseeker" and (c.crowned == null or c.row.fury < 70.0):
				continue
			if c.can_afford(a) and c.try_use(i):
				break
		await wait(0.1)
	_button(MOUSE_BUTTON_LEFT, false)
	print("COMPARE %s: %d damage a second" % ["fury" if fury else "sniper", int(total[0] / 40.0)])


func _shoot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var fury := StephensReiverCombat.two_guns()
	var pack := _named("Training Dummy")
	await _aim(pack, 5.0 if fury else 15.0, 0.8)
	await wait(0.5)
	c.row.fury = 72.0
	c.row.hits = 3
	if fury:
		c._rage_on(6.0)
		await _shoot(out + "/fury.png")
		c.fire_weapon()
		await wait(0.1)
		await _shoot(out + "/fury_cut.png")
		return
	await _cast(&"trick_rounds")
	await _shoot(out + "/hip.png")
	c._give_crown(pack)
	c.row.hits = 5
	c.fire_weapon()
	await get_tree().process_frame
	await _shoot(out + "/shot.png")
	_button(MOUSE_BUTTON_RIGHT, true)
	await wait(0.6)
	await _shoot(out + "/stone.png")
	_button(MOUSE_BUTTON_RIGHT, false)
	await wait(0.5)
	await _cast(&"stephens_day", null, 1.0)
	Settings.first_person = false
	p.camera_pitch = -0.2
	p.zoom = 7.0
	await wait(1.0)
	await _shoot(out + "/day.png")
	p.zoom = 2.5
	p.camera_yaw += 2.6
	await wait(1.0)
	await _shoot(out + "/body.png")
