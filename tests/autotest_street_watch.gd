extends Node
var bad := 0
func check(ok: bool, label: String) -> void:
	print("  ok   " if ok else "FAIL ",label)
	if not ok: bad += 1

func _ready() -> void:
	begin.call_deferred()

func begin() -> void:
	await get_tree().create_timer(.4).timeout
	var city := get_tree().current_scene
	var p := Net.local_player()
	var lock = city.tide_lock
	var guard = city.watchman
	p.global_position = Vector3(0,-13.8,44)
	p.respawn_point = p.global_position
	p.camera_yaw = PI*.5
	if "--explore-watch" in OS.get_cmdline_user_args():
		Game.announce("Seek the three basins. Read the posts on Ring Street.",Color.GOLD)
		return
	Game.debug_god_mode = true
	if "--armory" in OS.get_cmdline_user_args():
		var eye := p.eye_weapon
		check(p.first_person and eye!=null and eye.visible and eye.gesture!=null,"first-person weapon preview")
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--class="):
				check(p.class_id==StringName(arg.trim_prefix("--class=")),"requested class loaded")
		var id := eye.Relics.selection()
		if id>=0:
			var model := eye.arm.socket.get_child(0) as MeshInstance3D
			check(model.mesh.resource_name==eye.Relics.NAMES[id],"equipped "+model.mesh.resource_name)
			check(eye.relic_light!=null,"lit inlays")
			if "--relic-views" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
				await get_tree().create_timer(0.75).timeout
				await RenderingServer.frame_post_draw
				var file := "res://.godot/street-relic-%d.png" % (id+1)
				check(get_viewport().get_texture().get_image().save_png(file)==OK,"save street view")
				get_tree().quit(1 if bad else 0)
				return
		match p.class_id:
			&"barrow_knight":
				var family: String = eye.Relics.FAMILIES[id%5] if id>=0 else "hammer"
				check(eye.heavy==family and eye.knight.wide and p.basic._can_rehearse(p),"solo two-handed contact")
			&"stormcaller":
				check(eye.storm!=null and eye.free_arm.visible,"ready hand and staff")
			&"ogham_seer":
				check(eye.tracer!=null and eye.free_arm.visible,"crook and throwing hand")
			&"wreck_captain":
				check(eye.paired and eye.tracer!=null,"rapier and pistol")
	check(city.extra_packs >= 9,"added patrol-side packs")
	check(lock.switches.size()==3 and not lock.is_open,"three locks")
	var initial: Vector3 = guard.position
	for i in 3:
		var id = SaltCourtRun.STREET_BOSSES[i]
		check(not city.run.entries.has(id) and not city.run.by_id[id].can_process(),"sealed "+str(id))
	for i in [2,0,0,1,2]:
		p.global_position = lock.switches[i].global_position + Vector3.UP*.2
		p.velocity = Vector3.ZERO
		await get_tree().create_timer(1.65).timeout
		print("TRY ", i, " ", p.global_position," count ",lock.done_count())
		if i == 2 and not lock.switches[0].is_done: check(lock.done_count()==0,"Crown first rejected")
		else: check(lock.done_count()==i+1,"order and duplicate safety")
		if i == 0: check(not lock.is_open,"partial lock")
	check(lock.is_open,"gate opens")
	check(city.run.net_state()["locks"]["three_tides"]==[true,true,true,true],"shared run state")
	for id in SaltCourtRun.STREET_BOSSES:
		check(city.run.entries.has(id) and city.run.by_id[id].can_process(),"unsealed "+str(id))
	print("WARDEN ",initial," to ",guard.position)
	check(guard.position.distance_to(initial)>12.,"warden walks")
	get_tree().quit(1 if bad else 0)
