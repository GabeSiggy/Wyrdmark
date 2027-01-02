extends Node
## Real Training Yard. Run with --class=wreck_captain and optional --write-movie.
var failures := 0
var guns := 0
var hands := 0
var c: WreckCaptainCombat

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	print(("ok " if ok else "FAIL ") + what)
	if not ok:
		failures += 1

func cast(id: StringName) -> void:
	check(c.try_use(c.slot_of(id)), "cast " + String(id))

func pause() -> void:
	await get_tree().create_timer(1.75).timeout

func run() -> void:
	await get_tree().create_timer(.8).timeout
	var p := get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat as WreckCaptainCombat
	if c == null:
		get_tree().quit(1)
		return
	p.global_position = Vector3(-22,.1,-7.4)
	p.camera_yaw = 0
	p.camera_pitch = -.15
	c.dealt_damage.connect(func(h: HitInfo, _enemy: EnemyBase):
		if h.ability_id == &"black_broadside":
			guns += 1
		if h.ability_id == &"old_hands":
			hands += 1)
	await pause()
	check(c.damage_taken_multiplier() > 1.0 and not c.try_use(c.slot_of(&"hold_fast")), "WC1 exposed, no free intercept")
	check(not c.try_use(c.slot_of(&"black_broadside")), "WC2 empty guns")
	for i in 3:
		cast(&"press_gang")
		await pause()
	check(c.crew == 3 and c.damage_taken_multiplier() < 1.0 and hands > 0, "WC2 sailors defend and attack")
	for i in 2:
		var pose := p.model.current_pose
		cast(&"powder_run")
		check(p.model.officer!=null and p.model.officer.elapsed<.1,"third-person pistol starts drawing")
		check(p.model.current_pose==pose,"offhand shot keeps the sword pose")
		if "--armory" in OS.get_cmdline_user_args():
			var eye := p.eye_weapon
			check(eye.paired and eye.arm.socket.get_child_count()==1 and eye.free_arm.socket.get_child_count()==1,"paired weapons")
			await get_tree().create_timer(0.08).timeout
			check(eye.kick>0.0,"pistol reacts to Powder Run")
		await pause()
		if "--armory" in OS.get_cmdline_user_args():
			check(p.eye_weapon.kick==0.0,"offhand settles")
	check(c.shot == 4, "WC2 shot built")
	cast(&"all_hands")
	p.camera_pitch = -.48
	await get_tree().create_timer(.45).timeout
	cast(&"black_broadside")
	print("WC3 target ", c.cast_point, " at ", p.global_position)
	p.camera_pitch = -.15
	await pause()
	print("salvo hits ",guns)
	check(c.crew == 2 and c.shot == 0 and not c.armed and guns >= 2, "WC3 two salvos")
	cast(&"hold_fast")
	check(c.crew == 1 and c.damage_taken_multiplier() < .6, "WC3 intercept")
	cast(&"keelbreaker")
	await pause()
	check(c.crew == 0, "WC3 all crew spent")
	cast(&"weigh_anchor")
	if "--cast-gestures" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.12).timeout
		check(p.eye_weapon.gesture.released and p.eye_weapon.gesture.motion == p.eye_weapon.Gesture.Move.DRAW,"reel on release")
	await pause()
	await get_tree().create_timer(.9).timeout
	check(c.damage_taken_multiplier() > 1.0, "WC1 exposed after guard expires")
	if "--film" in OS.get_cmdline_user_args():
		get_tree().quit(failures)
		return
	cast(&"press_gang")
	await pause()
	cast(&"powder_run")
	await pause()
	cast(&"all_hands")
	cast(&"dead_reckoning")
	await pause()
	check(c.crew == 0 and c.shot == 0, "WC3 tracking bomb")
	cast(&"chain_shot")
	cast(&"salt_ration")
	cast(&"batten_down")
	cast(&"slip_the_line")
	check(c.damage_taken_multiplier() < 1.0, "WC1 emergency guard")
	var packet := NetCodec.encode_player({"class_id": c.class_id, "crew": 0})
	check(NetCodec.decode_player(packet).get("crew") == 0, "WC4 expose empty crew")
	c.on_player_died()
	c.reset_for_respawn()
	check(not c.armed and c.crew == 0 and c.shot == 0, "WC5 reset")
	print("Captain failures ", failures)
	get_tree().quit(failures)
