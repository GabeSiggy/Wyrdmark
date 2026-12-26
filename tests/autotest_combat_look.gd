extends Node
## Checks zone marks, hold-to-aim, hidden boss warnings and the hit looks (specs/combat-look).
##   godot --headless --path . --fixed-fps 60 res://scenes/training_yard.tscn -- --autotest=combat_look --class=ogham_seer
## With a window it also saves pictures:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 res://scenes/training_yard.tscn -- --autotest=combat_look --out=/tmp/look
## --film saves every frame of the Hit Trial in both new looks instead; --film=1 or --film=2 only that one.

var failures: int = 0
var out: String = ""
var p: Player
var c: ClassCombat
var filming: bool = false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shot(shot_name: String) -> void:
	if out == "" or DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for i in (1 if filming else 3):
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
	# Drawing is slow without a graphics card, so nothing is drawn between pictures. Needs --fixed-fps.
	RenderingServer.render_loop_enabled = filming


func marks(m: ZoneMark.Mode) -> Array[ZoneMark]:
	var found: Array[ZoneMark] = []
	for n in get_tree().current_scene.find_children("*", "ZoneMark", true, false):
		var z := n as ZoneMark
		if z.mode == m and not z.is_queued_for_deletion():
			found.append(z)
	return found


func run() -> void:
	if out != "":
		RenderingServer.render_loop_enabled = false
	await wait(0.8)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	var film := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return a.begins_with("--film"))
	if not film.is_empty():
		await _film(int(film[0].trim_prefix("--film=")))
		get_tree().quit()
		return
	_every_ability_has_a_zone()
	await _zones_show()
	await _hold_to_aim()
	await _hidden_warning()
	await _hit_looks()
	print("COMBAT LOOK DONE, %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _every_ability_has_a_zone() -> void:
	for a: AbilityData in c.pool.values():
		var covers := a.targeting in [AbilityData.Targeting.GROUND, AbilityData.Targeting.AIMED_CONE, AbilityData.Targeting.AIMED_LINE]
		if covers:
			check(c.zone_of(a) != null, "CL2 %s has a zone" % a.display_name)
		check(ResourceLoader.exists("res://assets/fx/ground/sign_%s.png" % c.magic_of(a)), "CL6 %s has a sign (%s)" % [a.display_name, c.magic_of(a)])


## The painted edge is where the ability stops hitting.
func _zones_show() -> void:
	p.global_position = Vector3(0, 0.2, 2)
	c.cooldowns.reset_all()
	await wait(0.2)
	var ids: Dictionary = {&"stormcaller": [&"downpour", &"breaker", &"tidal_surge"], &"barrow_knight": [&"rot_field", &"cairn_slam", &"barrow_cleave"], &"ogham_seer": [&"raise_ogham_stone", &"root_sweep", &"dust_scatter"]}
	p.targeting.ground_override = Vector3(0, 0, -8)
	for id: StringName in ids[c.class_id]:
		var a := c.ability(id)
		if a.is_spender():
			c.slate.carve(c.rune_types[0])
		c.cast_point = Vector3(0, 0, -8)
		c._set_resource(c.resource_max())
		c._execute(a, null)
		await wait(0.1)
		var found := marks(ZoneMark.Mode.LIVE).filter(func(m: ZoneMark) -> bool: return m.ability_id == id)
		check(found.size() == 1, "CL1 %s shows one mark (%d)" % [a.display_name, found.size()])
		if found.size() == 1:
			var z: AbilityZone = found[0].zone
			var data_reach := a.max_range if a.is_aimed() else a.radius
			check(is_equal_approx(z.reach, data_reach), "CL1 its edge is its range (%.1f m)" % z.reach)
			check(z.contains(Vector3(0, 0, -data_reach + 0.05)) and not z.contains(Vector3(0, 0, -data_reach - 0.05)), "CL1 inside and outside agree")
		await shot("zone_%s" % id)
		if a.targeting == AbilityData.Targeting.GROUND:
			await wait(0.8)
			check(not marks(ZoneMark.Mode.LIVE).is_empty(), "CL1 %s keeps its mark while it works" % a.display_name)
			for g in get_tree().current_scene.find_children("*", "GroundZone", true, false):
				(g as GroundZone).end()
		await wait(0.7)
	check(marks(ZoneMark.Mode.LIVE).is_empty(), "CL1 no mark stays behind")
	p.targeting.ground_override = null


func _key(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)


func _hold_to_aim() -> void:
	c.cooldowns.reset_all()
	c.slate.clear()
	c.slate.carve(c.rune_types[0])
	c._set_resource(c.resource_max())
	p.targeting.set_target(p.targeting.alive_enemies()[0])
	var slot := -1
	for i in c.abilities.size():
		var a := c.abilities[i]
		if a != null and AbilityZone.can_aim(a) and c.zone_of(a) != null and a.targeting != AbilityData.Targeting.TARGETED and not a.is_spender():
			slot = i
	check(slot >= 0, "CL4 the starting bar holds something to aim")
	if slot < 0:
		return
	var held := c.abilities[slot]
	var action := ClassCombat.SLOT_ACTIONS[slot]
	_key(action, true)
	await wait(0.15)
	check(c.aim.slot == slot and marks(ZoneMark.Mode.AIM).size() == 1, "CL4 holding the key shows %s's zone" % held.display_name)
	check(c.cooldowns.remaining(held.id) <= 0.0, "CL4 nothing is cast while you hold")
	await shot("aim_%s" % held.id)
	_key(&"clear_target", true)
	_key(&"clear_target", false)
	await wait(0.1)
	check(c.aim.slot < 0 and marks(ZoneMark.Mode.AIM).is_empty(), "CL4 Esc puts it away")
	_key(action, false)
	await wait(0.1)
	check(c.cooldowns.remaining(held.id) <= 0.0, "CL4 and letting go then casts nothing")
	_key(action, true)
	await wait(0.1)
	_key(action, false)
	await wait(0.1)
	check(c.cooldowns.remaining(held.id) > 0.0 or c.casting == held, "CL4 letting go uses it")
	check(marks(ZoneMark.Mode.AIM).is_empty(), "CL4 the aiming mark is gone")
	await wait(1.6)
	c.cooldowns.reset_all()
	Settings.data.hold_to_aim = false
	_key(action, true)
	await wait(0.1)
	check(c.cooldowns.remaining(held.id) > 0.0 or c.casting == held, "CL4 with the setting off, the press uses it")
	_key(action, false)
	Settings.data.hold_to_aim = true
	for i in c.abilities.size():
		var a := c.abilities[i]
		if a != null and a.slot_kind in ["interrupt", "movement"]:
			check(not c.aim.press(i), "CL5 %s never waits for the key" % a.display_name)
	c.aim.cancel()


## CL10 to CL13: nothing on the floor before, cracks after, and the hit is the same.
func _hidden_warning() -> void:
	var results: Array = []
	var here := p.global_position
	var t := Telegraph.cone(get_tree().current_scene, here + Vector3(0, 0, -3), Vector3.BACK, 9.0, 100.0, 0.4, func(tg: Telegraph) -> void: results.append(tg.contains(here)), false)
	check(t.get_child_count() == 0, "CL10 a hidden warning draws nothing")
	check(t.contains(here), "CL10 but it still covers you")
	t.set_kind(Telegraph.Kind.DANGER)
	await wait(0.6)
	check(results == [true], "CL10 and it still lands on time")
	check(marks(ZoneMark.Mode.CRACKED).size() == 1, "CL13 the ground cracks where it hit")
	await shot("cracked")
	var stopped := Telegraph.circle(get_tree().current_scene, here, 3.0, 0.3, Callable(), Color.RED, false)
	stopped.cancel()
	await wait(1.6)
	check(marks(ZoneMark.Mode.CRACKED).is_empty(), "CL13 a stopped attack leaves no cracks, and old ones fade")


func _hit_looks() -> void:
	var trial := get_tree().current_scene.get_node("HitTrial") as HitTrial
	p.global_position = trial.to_global(Vector3(0, 0.2, 1.5))
	p.camera_yaw = trial.rotation.y
	await wait(0.9)
	var parent := p.get_parent()
	check(trial.shown > 0, "CL23 the row plays by itself while you watch")
	# From here the test strikes, so it can count.
	trial.set_process(false)
	for look in SettingsData.HIT_LOOK_NAMES.size():
		Settings.data.hit_look = look
		await wait(1.9)
		for i in HitLook.KINDS.size():
			trial.strike(i)
		await wait(0.03)
		var added := _trial_hits(trial)
		check(added == (0 if look == 0 else HitLook.KINDS.size()), "CL20 %s: %d new hits" % [SettingsData.HIT_LOOK_NAMES[look], added])
		for frame in 5:
			await shot("hits_%d_%d" % [look, frame])
			await wait(0.09)
		await wait(1.8)
		check(_trial_hits(trial) == 0, "CL20 they clean up after themselves")
	for i in 60:
		HitLook.land(parent, &"water", p.center(), 0.0, p.center(), false, false)
	check(get_tree().get_node_count_in_group(HitLook.GROUP) == ZoneMark.tuning().most_hits, "CL24 never more than %d at once" % ZoneMark.tuning().most_hits)
	await wait(1.9)
	var e := p.targeting.alive_enemies()[0]
	await wait(ZoneMark.tuning().hit_seconds_apart)
	for i in 5:
		c.deal_damage(e, 1.0, &"physical", null, "test")
	check(get_tree().get_node_count_in_group(HitLook.GROUP) == 1, "CL24 five blows in one moment show one hit")
	Settings.data.hit_look = 0
	trial.interact(p)
	check(Settings.data.hit_look == 1, "CL23 the interact key changes the look")
	Settings.data.hit_look = 0


## Hits on the trial's figures. A wound on a dummy elsewhere may still tick and show its own.
func _trial_hits(trial: HitTrial) -> int:
	return get_tree().get_nodes_in_group(HitLook.GROUP).filter(func(n: Node) -> bool: return trial.to_global(trial._spot(3)).distance_to((n as Node3D).global_position) < 10.0).size()


## Every frame of the Hit Trial, close up, in B and then C.
func _film(only: int) -> void:
	filming = true
	var trial := get_tree().current_scene.get_node("HitTrial") as HitTrial
	for n in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	p.visible = false
	trial.set_process(false)
	p.global_position = trial.to_global(Vector3(0, 0.2, 2.0))
	var cam := Camera3D.new()
	cam.fov = 42
	add_child(cam)
	cam.current = true
	var frame := 0
	for look: int in ([1, 2] if only == 0 else [only]):
		Settings.data.hit_look = look
		for i in HitLook.KINDS.size():
			var spot := trial.to_global(trial._spot(i))
			cam.global_position = spot + trial.global_basis * Vector3(1.6, 2.1, 6.0)
			cam.look_at(spot + Vector3(0, 0.85, 0))
			RenderingServer.render_loop_enabled = false
			await wait(1.0)
			for k in 24:
				if k == 2:
					trial.strike(i)
				await shot("film_%d_%05d" % [look, frame])
				frame += 1
