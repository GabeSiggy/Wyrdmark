extends Node

func run(w) -> void:
	var initial: String = w.revision()
	var saved := FileAccess.get_sha256(w.autosave)
	var camera: Transform3D = w.cam.transform
	for id in [&"wreck_captain", &"grief_binder"]:
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_F7 if id == &"wreck_captain" else KEY_F8
		Input.parse_input_event(key)
		await get_tree().create_timer(1.0).timeout
		var p: Player = w.practice.player
		var ok: bool = p.class_id == id and p.combat.class_id == id and p.is_on_floor() and p.camera.current
		var slot := &"press_gang" if id == &"wreck_captain" else &"kindly_hex"
		ok = ok and p.combat.try_use(p.combat.slot_of(slot))
		await get_tree().create_timer(.5).timeout
		if id == &"wreck_captain":
			ok = ok and (p.combat as WreckCaptainCombat).crew == 1
		else:
			ok = ok and (p.combat as GriefBinderCombat).linked(p)
		key = InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_F9
		Input.parse_input_event(key)
		await get_tree().create_timer(.3).timeout
		if not ok or w.practice != null or not w.cam.current or camera != w.cam.transform or w.revision() != initial or FileAccess.get_sha256(w.autosave) != saved or get_tree().get_first_node_in_group(&"player") != null:
			printerr("FAIL Forge combat ", id, " cast/ground ", ok)
			get_tree().quit(1)
			return
		print("PASS Forge combat ", id, " and draft integrity")
	get_tree().quit()
