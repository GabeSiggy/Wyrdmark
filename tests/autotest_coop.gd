extends Node
## Online co-op check (spec N26): a host and a friend on one machine, no window.
## Run both at once with tests/coop_test.sh, or by hand:
##   godot --headless --path . -- --autotest=coop --host --name=Host
##   godot --headless --path . -- --autotest=coop --join=127.0.0.1 --name=Friend
## Each copy checks its side and exits 0 if every check passed.

var _failures: int = 0
var _role: String = ""
var _arrived_at: float = 0.0
var _slowest_message: float = 0.0
var _clock_count: int = 0
var _loading_level: bool = false
var _said_too_early: bool = false


func check(cond: bool, what: String) -> void:
	print("  %s [%s] %s" % ["ok  " if cond else "FAIL", _role, what])
	if not cond:
		_failures += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Waits until cond.call() is true or `seconds` pass. Returns whether it came true.
func wait_until(cond: Callable, seconds: float) -> bool:
	var left := seconds
	while left > 0.0:
		if cond.call():
			return true
		await get_tree().process_frame
		left -= get_process_delta_time()
	return cond.call()


func _ready() -> void:
	# N28: the friend plays on a slow PC. Their game stands still while the dungeon loads.
	if not Net.is_host():
		get_tree().node_added.connect(_load_slowly)
	go.call_deferred()


## Host: a reliable message every quarter second, stamped with the time. Both copies run on one machine,
## so they share a clock and the friend can tell how long each one took (N29).
func send_clock() -> void:
	while Net.roster.size() >= 2:
		_clock.rpc(Time.get_unix_time_from_system())
		await wait(0.25)


@rpc("authority", "call_remote", "reliable")
func _clock(sent_at: float) -> void:
	# Messages sent while this copy was still loading are late for a good reason.
	if _arrived_at > 0.0 and sent_at > _arrived_at:
		_slowest_message = maxf(_slowest_message, Time.get_unix_time_from_system() - sent_at)
		_clock_count += 1


func _load_slowly(node: Node) -> void:
	if node.scene_file_path == Game.SALTGRAVE:
		OS.delay_msec(6000)
		_loading_level = true
	elif node is Hud and _loading_level:
		# The level makes its HUD after it has called Net.setup_level: the loading isn't over yet.
		get_tree().node_added.disconnect(_load_slowly)
		_said_too_early = Net.said_arrived
		OS.delay_msec(2500)


## With `--shot=FOLDER` (and a window), saves a screenshot for the docs.
func shot(file_name: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await RenderingServer.frame_post_draw
			var path := arg.trim_prefix("--shot=").path_join(file_name)
			get_viewport().get_texture().get_image().save_png(path)
			print("saved ", path)


func finish() -> void:
	print("[%s] %d failed" % [_role, _failures])
	await wait(0.5)
	await Net.leave_party(false)
	get_tree().quit(1 if _failures > 0 else 0)


func go() -> void:
	# Safety net: never hang a test run.
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("[%s] timed out" % _role)
		get_tree().quit(2))
	await wait(0.3)
	if Net.is_host():
		_role = "host"
		await run_host()
	else:
		_role = "friend"
		await run_friend()
	await finish()


## The same line on every machine means everyone sees the same enemies (coop_test.sh compares them).
func print_packs() -> void:
	var names: Array[String] = []
	for id: int in Net.registry.ids():
		names.append((Net.registry.get_obj(id) as EnemyBase).display_name)
	print("packs: ", hash(names), " (", names.size(), " enemies)")


## N1: a real click on Host and then Space (jump), with the Party window open, must not end the party.
func press_host_and_jump() -> void:
	Net._panel.call(&"toggle")
	await wait(0.2)
	var at: Vector2 = Net._panel._host.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		get_viewport().push_input(click, true)
	for down: bool in [true, false]:
		var space := InputEventKey.new()
		space.keycode = KEY_SPACE
		space.physical_keycode = KEY_SPACE
		space.pressed = down
		get_viewport().push_input(space, true)
	await wait(0.5)
	check(Net.is_host() and Net.roster.size() == 2, "N1 Host and then Space with the Party window open keeps the party together")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc, true)
	check(not Net._panel._window.visible and not Settings.is_menu_open(), "N1 Esc closes the Party window, not opens the menu")


func run_host() -> void:
	check(await wait_until(func() -> bool: return Net.roster.size() >= 2, 20.0), "N2 a friend joined")
	await press_host_and_jump()
	check(Game.party_size == 2, "N3 party size is 2 on the host")
	await wait(1.0)
	Game.go_to_dungeon(0)
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 10.0), "N8 host loaded the dungeon")
	print_packs()
	var friend_peer := 0
	for id: int in Net.roster:
		if id != 1:
			friend_peer = id
	var rp_ready := func() -> bool:
		var rp := Net.remote_player(friend_peer)
		return rp != null and rp._has_state
	check(await wait_until(rp_ready, 15.0), "N9 the friend's character appears and moves on the host")
	send_clock()
	var rp := Net.remote_player(friend_peer)
	# R24.1: the friend wears Stamina and Might. Their own game does the sums, and the host sees the result.
	check(await wait_until(func() -> bool: return rp.max_health > rp.tuning.max_health * 1.2, 15.0), "R24.1 the host sees the friend's health from worn gear (%d)" % rp.max_health)
	check(rp.gear.points.is_empty(), "R24.1 the host adds no gear of its own to the friend")
	# N17: the friend's character makes the motion of the ability they used.
	check(await wait_until(func() -> bool: return rp.model.current_pose == &"slam", 15.0), "N17 the friend's strike shows on the host")
	# N12: the friend hits enemy 1; the real enemy loses health here.
	var e := Net.registry.get_obj(1) as EnemyBase
	check(e != null and not e.is_puppet(), "N11 the host owns the real enemy 1")
	check(await wait_until(func() -> bool: return e != null and e.health < e.max_health, 15.0), "N12 a friend's hit lands on the host's enemy")
	refill_host()
	await wait(1.0)
	# SP41: the host's Bonewhirl and Hanging Storm show on the friend's screen.
	Net.mirror_zone_look(&"bonewhirl", &"whirl", Net.local_player(), 6.0, Fx.GRAVE_COLOR, 6.0)
	Net.mirror_zone_look(&"hanging_storm", &"cloud", e, 6.0, Fx.WATER_COLOR, 6.0)
	# N14: a red warning under the friend hits them on their machine.
	var scene := get_tree().current_scene
	Telegraph.circle(scene, rp.global_position, 3.0, 0.6, func(t: Telegraph) -> void:
		for m in Party.in_telegraph(get_tree(), t):
			m.take_damage(2000.0, &"physical", "Coop test warning"))
	await wait(2.5)
	refill_host()
	# N16: a heal on the friend lands on their machine.
	Net.local_player().combat.heal_unit(rp, 3000.0, true, false)
	await wait(3.0)
	refill_host()
	# N18, N22: a boss engages and dies; the friend sees the wall and rolls their own loot.
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	var boss := run.bosses[0]
	# No trash wandering in, so the deaths counted below are only the ones the test causes.
	for s in run.sections:
		for pk: Pack in s["packs"]:
			pk.skip()
	boss.engage()
	await wait(2.0)
	refill_host()
	boss.health = 1.0
	Net.local_player().combat.deal_damage(boss, 5000.0, &"lightning", null, "Coop test finisher")
	check(boss.is_dead, "N22 the boss died on the host")
	await wait(3.0)
	refill_host()
	# N20: everyone dies, the fight resets and everyone stands up at the checkpoint.
	# Brannoc's blows reach friends too (N14), so make sure nobody is still down from the fight.
	check(await wait_until(func() -> bool: return not rp.is_dead, 10.0), "N20 the friend is up before the wipe")
	var deaths_before := run.deaths
	rp.take_damage(999999.0, &"physical", "Coop test doom")
	await wait(1.0)
	Net.local_player().take_damage(999999.0, &"physical", "Coop test doom")
	check(await wait_until(func() -> bool: return rp.is_dead and Net.local_player().is_dead, 5.0), "N20 both players are dead on the host")
	check(await wait_until(func() -> bool: return not rp.is_dead and not Net.local_player().is_dead, 10.0), "N20 after a wipe everyone stands up")
	check(run.deaths == deaths_before + 2, "N23 the run counts both deaths (%d)" % (run.deaths - deaths_before))
	await wait_until(func() -> bool: return Net.roster.size() < 2, 30.0)


func run_friend() -> void:
	check(await wait_until(func() -> bool: return Net.is_client() and Net.roster.size() >= 2, 20.0), "N2 joined the host")
	check(Game.party_size == 2, "N3 party size is 2 on the friend")
	check(await wait_until(func() -> bool: return Net.current_scene_path() == Game.SALTGRAVE and Net.local_player() != null, 20.0), "N8 the friend followed the host into the dungeon")
	_arrived_at = Time.get_unix_time_from_system()
	print_packs()
	var p := Net.local_player()
	for slot in Game.progression.slots:
		Game.equipment.wear({"kind": "gear", "name": "Test", "rarity": "Cyan", "slot": slot, "item_level": 115, "rolls": {"Stamina": 125.0, "Might": 125.0}})
	Game.gear_tier = Game.WORN_GEAR
	Game.gear_changed.emit()
	var run := get_tree().get_first_node_in_group(&"dungeon_run") as DungeonRun
	var bag_before := Game.bag.used()
	var loot_before := run.run_loot.size()
	check(await wait_until(func() -> bool: return Net.remote_player(1) != null and Net.remote_player(1)._has_state, 15.0), "N9 the host's character appears on the friend's screen")
	await wait(1.0)
	await shot("coop_friend_view.png")
	var e := Net.registry.get_obj(1) as EnemyBase
	check(e != null and e.is_puppet(), "N11 enemy 1 is a copy on the friend")
	if e == null:
		return
	var strike := AbilityData.new()
	strike.targeting = AbilityData.Targeting.GROUND
	p.model.use_ability(strike)
	var before := e.max_health
	check(p.gear.stat("Stamina") >= 1000.0 and p.gear.power_bonus() > 0.15, "R24.1 the friend's worn gear counts on their machine")
	p.combat.deal_damage(e, 1000.0, &"lightning", null, "Coop test bolt")
	# The host's snapshot must confirm the hit (copy health comes from the host).
	await wait(1.5)
	check(e.health < before, "N11 N12 the host's snapshot shows the friend's hit")
	check(await wait_until(func() -> bool: return e.in_combat, 5.0), "N11 the enemy copy shows it is in combat")
	var look := func(id: String) -> ZoneLook: return get_tree().current_scene.get_node_or_null("ZoneLook_1_" + id) as ZoneLook
	check(await wait_until(func() -> bool: return look.call("bonewhirl") != null, 5.0), "SP41 the host's Bonewhirl shows on the friend's screen")
	check(look.call("bonewhirl") != null and look.call("bonewhirl").follow == Net.remote_player(1), "SP41 it follows the host's character")
	check(look.call("hanging_storm") != null and look.call("hanging_storm").follow == e, "SP41 the storm cloud hangs over the same enemy")
	var hits: Array[float] = []
	p.damaged.connect(func(amount: float) -> void: hits.append(amount))
	check(await wait_until(func() -> bool: return hits.any(func(a: float) -> bool: return a >= 1000.0), 10.0), "N14 the host's warning hit the friend on their machine")
	var last := [p.health]
	var healed := [false]
	var watch := func() -> bool:
		if p.health - last[0] >= 1000.0:
			healed[0] = true
		last[0] = p.health
		return healed[0]
	check(await wait_until(watch, 10.0), "N16 the host's heal landed on the friend")
	Net._panel.call(&"toggle")
	await wait(0.3)
	await shot("coop_party_panel.png")
	Net._panel.call(&"toggle")
	var boss := run.bosses[0]
	check(await wait_until(func() -> bool: return boss.is_engaged, 6.0), "N18 the boss engages on the friend's screen too")
	check(await wait_until(func() -> bool: return boss.is_dead, 8.0), "N22 the boss dies on the friend's screen")
	await wait(0.5)
	check(run.run_loot.size() > loot_before, "N22 the friend rolled their own loot after the kill (bag %d -> %d)" % [bag_before, Game.bag.used()])
	check(await wait_until(func() -> bool: return p.is_dead, 10.0), "N20 the friend dies to the host's hit")
	check(await wait_until(func() -> bool: return not p.is_dead, 10.0), "N20 the friend stands up after the wipe")
	await wait(1.5)
	check(_loading_level and not _said_too_early, "N29 the friend says \"I have loaded\" only when the level is finished")
	check(_clock_count > 20 and _slowest_message < 1.0, "N29 after a slow loading screen no message is late (slowest %.2fs of %d)" % [_slowest_message, _clock_count])
	check(run.deaths >= 2, "N23 the friend's tracker shows the party's deaths (%d)" % run.deaths)


## The host stands next to a random pack the whole time. Without this, a strong pack sometimes
## killed them before the death count (N23) even started.
func refill_host() -> void:
	var p := Net.local_player()
	check(not p.is_dead, "the pack hasn't killed the host early")
	p.health = p.max_health
