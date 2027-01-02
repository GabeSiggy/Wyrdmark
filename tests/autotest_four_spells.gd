extends Node
## The four-spell trial (specs/four-spells) in the Training Yard:
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=four_spells --class=stormcaller --four-spells
## Add --compare to print damage per second of this bar. Run it again without --four-spells to
## get the twelve-key bar, played by the same bot, to hold it against.
## Add --out=/tmp/four to save a picture of the bar and the ability screen (needs a window).

var failures := 0
var p: Player
var c: ClassCombat
var d: EnemyBase


func _ready() -> void:
	# Nothing is drawn while waiting for the pictures; that needs --fixed-fps to keep the clock steady.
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
	_find()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			await _pictures(arg.trim_prefix("--out="))
			get_tree().quit()
			return
	if "--compare" in OS.get_cmdline_user_args():
		await _compare()
	else:
		await _rules()
	print("FOUR SPELLS DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _find() -> void:
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	d = null
	for e in p.targeting.alive_enemies():
		if e.spawn_position.distance_to(Vector3(-22, 0, -10)) < 1.0:
			d = e


func _stand(gap: float) -> void:
	p.global_position = d.global_position + Vector3(0, 0.1, gap)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.15
	p.rotation.y = 0.0
	await wait(0.6)


func _hold(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = get_viewport().get_visible_rect().size * 0.5
	event.global_position = event.position
	Input.parse_input_event(event)


func _rules() -> void:
	check(FourSpells.on, "the trial is on")
	var filled: Array[int] = []
	for i in Loadout.SLOT_COUNT:
		if c.abilities[i] != null:
			filled.append(i)
	check(filled == FourSpells.OPEN, "FS2 %s starts with four spells and a movement ability" % c.class_title)
	check(c.abilities[FourSpells.MOVE_SLOT].slot_kind == "movement", "FS2 Shift moves you")
	check(c.slot_of_kind(&"interrupt") >= 0, "FS6 the first build can stop a cast")
	var hud := get_tree().current_scene.find_children("*", "Hud", true, false)[0] as Hud
	var shown := 0
	for s in hud._slots:
		shown += 1 if (s["panel"] as Control).visible else 0
	check(shown == 5, "FS2 the bar shows five keys")
	var spell := hud._slots[0]["panel"] as Control
	var move := hud._slots[FourSpells.MOVE_SLOT]["panel"] as Control
	check(is_equal_approx(move.position.y + move.size.y, spell.position.y + spell.size.y), "FS2 the movement key stands beside the spells")

	# FS4: three weapon hits build something, with no spell used.
	await _stand(2.4 if c.class_id in [&"barrow_knight", &"wreck_captain"] else 6.0)
	check(p.targeting.aimed_enemy() == d, "the reticle is on the dummy")
	_hold(true)
	await wait(2.6)
	_hold(false)
	check(p.basic.beats >= 3, "three weapon hits landed")
	match c.class_id:
		&"wreck_captain":
			check(c.resource_value() >= 1.0 and (c as WreckCaptainCombat).crew == 1, "FS4 the third cut loads Shot and calls a sailor")
		&"grief_binder":
			check(d.auras.has((c as GriefBinderCombat).malice), "FS4 the third thread curses")
		_:
			check(c.slate.runes.size() == 1, "FS4 the third hit swears a vow")

	# FS5: what you press comes back sooner.
	var a := c.abilities[FourSpells.MOVE_SLOT]
	if a.id != &"deathless_charge":
		c.cooldowns.reset_all()
		check(c.try_use(FourSpells.MOVE_SLOT), "the movement ability works")
		check(is_equal_approx(c.cooldowns.total(a.id), a.cooldown * FourSpells.tuning().cooldown_scale), "FS5 shorter cooldown")
	await wait(1.0)

	# FS1: the stone goes back to the normal bar, with nothing lost, and into the trial again.
	var stone := get_tree().current_scene.get_node("FourSpellsStone") as FourSpellsStone
	stone.interact(p)
	await wait(1.2)
	_find()
	check(not FourSpells.on and c.loadout.slots == c.class_data.default_loadout, "FS1 the stone brings the normal bar back")
	(get_tree().current_scene.get_node("FourSpellsStone") as FourSpellsStone).interact(p)
	await wait(1.2)
	_find()
	check(FourSpells.on and c.loadout.slots == FourSpells.starter(c.class_id).slots, "FS1 and back into the trial")


## The same bot for both bars: hold the weapon down and press whatever hurts and is ready,
## spenders only with a full Tally. Nobody hits back, so this measures damage only.
func _compare() -> void:
	var total := [0.0]
	c.dealt_damage.connect(func(h: HitInfo, _t: EnemyBase) -> void: total[0] += h.amount)
	await _stand(2.4 if c.class_id in [&"barrow_knight", &"wreck_captain"] else 6.0)
	_hold(true)
	var presses := 0
	var seconds := 40.0
	var until := Game.time + seconds
	while Game.time < until:
		for i in Loadout.SLOT_COUNT:
			var a := c.abilities[i]
			if a == null or a.slot_kind in ["movement", "guard", "interrupt", "role"]:
				continue
			if a.is_spender() and c.slate.runes.size() < RuneSlate.SIZE and not c.rune_types.is_empty():
				continue
			if c.casting != null or not c.cooldowns.is_ready(a.id, a.on_gcd) or not c.can_afford(a):
				continue
			if c.try_use(i):
				presses += 1
				break
		await wait(0.1)
	_hold(false)
	print("COMPARE %s %s: %d damage a second, %d presses in %d s, resource left %d" % [c.class_id,
		"four" if FourSpells.on else "twelve", int(total[0] / seconds), presses, int(seconds), int(c.resource_value())])


func _pictures(out: String) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	await _stand(6.0)
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/bar.png")
	var hud := get_tree().current_scene.find_children("*", "Hud", true, false)[0] as Hud
	hud.loadout_screen.toggle()
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/screen.png")
	hud.loadout_screen.toggle()
