extends Node

func expect(ok: bool, reason: String) -> bool:
	if ok: return true
	push_error("Widow trial failed: "+reason)
	get_tree().quit(2)
	return false

func snap(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		for j in 5: await get_tree().process_frame
		return
	for j in 5: await RenderingServer.frame_post_draw
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--widow-out="):
			get_viewport().get_texture().get_image().save_jpg(arg.trim_prefix("--widow-out=")+tag+".jpg",.94)

func interact() -> void:
	var key := InputEventAction.new()
	key.action = "interact"
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await get_tree().process_frame

func run(w) -> void:
	if "--widow-film" in OS.get_cmdline_user_args():
		await demo(w)
		return
	var p: Player = w.player
	var site: int = w.chosen
	print("Widow trial, cottage ",site)
	# Walk through every doorway using the player controller, including the two decoys.
	for cottage in w.SITES:
		p.position = cottage+Vector3(0,.12,9)
		for frame in 28:
			Input.action_press("move_forward")
			await get_tree().physics_frame
			await get_tree().physics_frame
		Input.action_release("move_forward")
		if not expect(p.position.z < cottage.z+4.25,"doorway blocked"): return
	p.position = Vector3(0,.2,13)
	await snap("start")
	p.position = w.SITES[(site+1)%3]+Vector3(0,.1,2)
	await interact()
	if not expect(not w.opened,"inactive cottage"): return
	p.position = w.SITES[site]+Vector3(0,.1,8)
	await snap("clue")
	p.position = w.SITES[site]+Vector3(0,.1,2)
	await interact()
	if not expect(w.opened and not w.inside,"shuttle"): return
	await get_tree().create_timer(.9).timeout
	await interact()
	await snap("den")
	if not expect(w.inside and w.phase == w.Phase.READY,"cellar"): return
	p.position = w.DEN+Vector3(0,.1,10)
	await interact()
	if not expect(not w.inside,"optional exit"): return
	p.position = w.SITES[site]+Vector3(0,.1,2)
	await interact()
	await interact()
	if not expect(w.phase == w.Phase.HUNT,"last thread"): return
	p.targeting.set_target(w.boss)
	w.basic()
	if not expect(w.boss.health<w.HEALTH,"basic attack"): return
	var hp: float = w.boss.health
	var cast := p.combat.try_use(0)
	print("First ability ",cast)
	await get_tree().create_timer(1.8).timeout
	print("Ability damage ",hp-w.boss.health)
	if Game.player_class==&"stormcaller" and not expect(cast and w.boss.health < hp,"class attack"): return
	await snap("fight")
	w.telegraph(false)
	await snap("line")
	w.anchors[0].take_hit(HitInfo.make(1,&"physical"))
	if not expect(w.phase == w.Phase.STUN,"trip cut"): return
	w.telegraph(true)
	await snap("freeze")
	var clock: float = w.leaves.clock
	hp = p.health
	p.position.x += 4.
	await get_tree().create_timer(3.45).timeout
	if not expect(p.health==hp and w.leaves.clock > clock and w.phase == w.Phase.HUNT,"freeze dodge and thaw"): return
	w.telegraph(false)
	w.remaining = .1
	await get_tree().create_timer(1.).timeout
	if not expect(p.health < hp,"charge hit"): return
	w.suspend()
	await snap("high")
	w.anchors[0].take_hit(HitInfo.make(1,&"fire"))
	if not expect(w.anchors.size()==1 and w.smoke_time>0,"fire tradeoff"): return
	p.take_damage(100000.,&"physical","Check reset")
	await get_tree().create_timer(2.4).timeout
	if not expect(w.phase==w.Phase.READY and w.chosen==site and w.anchors.is_empty() and w.boss.health==w.HEALTH,"wipe recovery"): return
	await interact()
	w.boss.take_hit(HitInfo.make(w.HEALTH*.51,&"physical"))
	w.remaining = .01
	await get_tree().create_timer(.15).timeout
	if not expect(w.phase==w.Phase.HIGH and w.anchors.size()==2,"health trigger"): return
	w.boss.take_hit(HitInfo.make(50000.,&"physical"))
	if not expect(not w.boss.is_dead,"rafters safe"): return
	for anchor in w.anchors.duplicate(): anchor.take_hit(HitInfo.make(950,&"physical"))
	if not expect(w.phase == w.Phase.STUN,"both anchors"): return
	w.boss.take_hit(HitInfo.make(50000.,&"physical"))
	await snap("win")
	if not expect(w.phase==w.Phase.WON,"victory"): return
	p.position = w.DEN+Vector3(0,.1,2)
	await interact()
	if not expect(w.prize==null,"clasp"): return
	p.position = w.DEN+Vector3(0,.1,10)
	await interact()
	if not expect(not w.inside,"return to grove"): return
	print("PASS: Widow discovery, retreat, combat, anchors, wipe, victory, clasp and exit")
	if "--widow-roundtrip" in OS.get_cmdline_user_args():
		get_tree().set_meta("widow_return",true)
		var key := InputEventKey.new()
		key.keycode = KEY_F12
		key.pressed = true
		w._input(key)
	else:
		get_tree().quit()

func demo(w) -> void:
	var dest := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--widow-out="): dest = arg.trim_prefix("--widow-out=")
	if dest.is_empty(): get_tree().quit(30); return
	var p: Player = w.player
	p.position = w.SITES[w.chosen]+Vector3(0,.12,9)
	for i in 528:
		if i>=12 and i<40: Input.action_press("move_forward")
		if i==40: Input.action_release("move_forward")
		if i in [46,80,127]: await interact()
		if i==135:
			if not expect(w.phase == w.Phase.HUNT,"film approach"): return
			p.targeting.set_target(w.boss)
		if i in [137,185,263,310,365,421,475]: p.combat.try_use(0)
		if i==197: Input.action_press("move_right")
		if i==211: Input.action_release("move_right")
		if i==264: Input.action_press("move_left")
		if i==278: Input.action_release("move_left")
		if i==414: w.boss.take_hit(HitInfo.make(w.HEALTH*.52,&"physical"))
		if i==484 and w.anchors.size()==2: w.anchors[0].take_hit(HitInfo.make(999.,&"fire"))
		if i==510 and w.anchors.size()==1: w.anchors[0].take_hit(HitInfo.make(999.,&"physical"))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dest+"demo%03d.jpg"%i,.94)
	print("DEMO ",w.phase," health ",w.boss.health)
	get_tree().quit()
