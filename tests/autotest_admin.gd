extends Node
## The admin panel (specs/admin-panel): every button is pressed for real, and all seven bosses of the
## Salt Court are killed, brought back and fought again.
##   godot --headless --fixed-fps 60 --path . res://scenes/salt_court.tscn -- --autotest=admin --part=1/3

var run: SaltCourtRun
var me: Player
var panel: AdminPanel
var bad: int = 0


func _ready() -> void:
	await _wait(0.6)
	run = get_tree().current_scene.get(&"run") as SaltCourtRun
	me = Net.local_player()
	_key(KEY_F1)
	await _wait(0.1)
	panel = _find_panel()
	_check(panel != null, "F1 opens the panel")
	var bosses: Array[StringName] = SaltCourtRun.ORDER.duplicate()
	if OS.get_cmdline_user_args().has("--part=1/3"):
		await _switches()
		await _flight()
		await _killing()
		bosses = [&"senan"]
	elif OS.get_cmdline_user_args().has("--part=2/3"):
		bosses = [&"morrigh", &"oran", &"brannoc"]
	elif OS.get_cmdline_user_args().has("--part=3/3"):
		# Dahan brings the sea in, the Nine need it out again.
		bosses = [&"dahan", &"nine", &"hrafnkel"]
	for id in bosses:
		await _boss(id)
	if OS.get_cmdline_user_args().has("--part=1/3"):
		await _press(Game.class_title(&"stormcaller") if Game.player_class != &"stormcaller" else Game.class_title(&"barrow_knight"))
		await _wait(1.5)
		_check(Net.current_scene_path() == Game.SALT_COURT and Net.local_player().class_id == Game.player_class, "you are a %s now, in the same place" % Game.player_class)
		_key(KEY_F1)
		await _wait(0.1)
	# Beating the last boss opens the results screen as well (results-screen spec RS1).
	var hud := get_tree().get_first_node_in_group(&"hud") as Hud
	if hud != null:
		hud.results_screen.close()
	_key(KEY_F1)
	await _wait(0.1)
	_check(_find_panel() == null and GameWindow.open_count == 0, "F1 closes the panel")
	print("%d failed" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func _switches() -> void:
	await _press("God mode")
	_check(Game.debug_god_mode, "god mode on")
	await _press("No cooldowns")
	_check(Game.debug_no_cooldowns, "no cooldowns on")
	await _press("No cooldowns")
	_check(not Game.debug_no_cooldowns, "and off")
	await _press("Every hit kills")
	_check(Game.debug_one_shot, "every hit kills")
	await _press("x5")
	_check(Game.debug_damage_multiplier == 5.0 and not Game.debug_one_shot, "damage x5")
	await _press("Normal")
	_check(Game.debug_damage_multiplier == 1.0, "damage normal")
	await _press("Purple")
	var purple := me.max_health
	await _press("White")
	_check(me.max_health < purple, "gear changes your health (%.0f, %.0f)" % [purple, me.max_health])
	await _press("Best in slot")
	me.health = 10.0
	await _press("Heal me")
	_check(me.health == me.max_health, "healed")


func _flight() -> void:
	var from := me.global_position
	await _press("Free fly")
	await _press("Speed x3")
	me.camera_yaw = 0.0
	me.camera_pitch = 0.0
	Input.action_press(&"jump")
	await _wait(1.0)
	Input.action_release(&"jump")
	_check(me.global_position.y > from.y + 30.0, "jump flies up (%.0f m)" % (me.global_position.y - from.y))
	var up := me.global_position
	await _wait(0.5)
	_check(me.global_position.is_equal_approx(up), "and you hang still")
	Input.action_press(&"move_forward")
	await _wait(0.5)
	Input.action_release(&"move_forward")
	_check(me.global_position.z < up.z - 15.0, "forward goes where you look")
	var b := run.by_id[&"senan"]
	me.global_position = b.arena_center + Vector3(0, 1, 0)
	await _wait(1.0)
	_check(not b.is_engaged, "a boss doesn't notice you flying")
	me.global_position = from
	await _press("Free fly")
	await _wait(1.0)
	_check(me.is_on_floor() and me.global_position.distance_to(from) < 1.0, "and you land again")


func _killing() -> void:
	var pack: Pack = null
	for s in run.sections:
		for p: Pack in s["packs"]:
			if pack == null and p.members().size() > 1:
				pack = p
	var e := pack.members()[0]
	me.global_position = e.global_position + Vector3(0, 0.5, 1)
	await _wait(0.2)
	me.targeting.set_target(e)
	await _press("My target")
	_check(e.is_dead and not pack.members()[1].is_dead, "only the target died")
	await _press("Everything near me")
	_check(pack.is_cleared, "the rest of the pack died")
	await _wait(6.0)
	await _press("Bring back enemies near me")
	_check(not pack.is_cleared and pack.members().all(func(m: EnemyBase) -> bool: return not m.is_dead and m.visible and m.health == m.max_health), "the pack is back")
	await _wait(1.0)
	_check(pack.is_engaged(), "and fights")
	await _press("Everything near me")


func _boss(id: StringName) -> void:
	var b := run.by_id[id]
	await _press("Go to", b)
	await _wait(2.5 if id == &"dahan" else 0.6)
	_check(me.global_position.distance_to(run.entries[id]) < 2.5, "%s: go to" % id)
	_check(run.flooded == (id == &"dahan"), "%s: the sea is where it should be" % id)
	await _press("Kill", b)
	_check(b.is_dead, "%s: killed" % id)
	# Once at once, while the body still falls, and once after it is gone.
	for wait: float in [0.2, 9.0]:
		await _wait(wait)
		await _press("Reset", b)
		_check(not b.is_dead and b.visible and b.health == b.max_health and not b.is_engaged, "%s: back after %.1fs" % [id, wait])
		me.global_position = b.arena_center.lerp(run.entries[id], 0.5) + Vector3(0, 0.3, 0)
		await _wait(9.0)
		_check(b.is_engaged and b.can_process() and b.visible, "%s: fights again (%s)" % [id, b.status_text()])
		_check(b.model == null or b.model.get(&"_fallen") != true, "%s: on its feet" % id)
		b.health = b.max_health * 0.5
		await _press("Reset", b)
		# You are still in the room, so the fight starts over at once.
		_check(b.health == b.max_health and (not b.is_engaged or b.fight_time() < 0.5), "%s: a reset in the middle of a fight starts it over" % id)
		await _press("Go to", b)
		await _press("Kill", b)
		_check(b.is_dead, "%s: killed again" % id)


func _press(text: String, boss: BossBase = null) -> void:
	var where: Node = panel if boss == null else panel._boss_lines[boss].get_parent()
	var b := where.find_child(text.validate_node_name(), true, false) as Button
	if b == null or b.disabled:
		_check(false, "there is a button %s" % text)
		return
	b.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame


func _find_panel() -> AdminPanel:
	for n in get_tree().current_scene.find_children("*", "PanelContainer", true, false):
		if n is AdminPanel and (n as AdminPanel).visible:
			return n
	return null


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(good: bool, what: String) -> void:
	print("%s %s" % ["ok  " if good else "FAIL", what])
	bad += 0 if good else 1
