extends Node
## FP1.6 / N9. Each peer changes its own view while the other four stay visible.
var failures := 0
var ready_peers := {}
var start := false
var finished := {}


func check(value: bool, label: String) -> void:
	print("ok " if value else "FAIL ", label)
	if not value:
		failures += 1


@rpc("any_peer", "call_remote", "reliable")
func arrived() -> void:
	if Net.is_host():
		ready_peers[multiplayer.get_remote_sender_id()] = true


@rpc("authority", "call_local", "reliable")
func begin() -> void:
	start = true


@rpc("any_peer", "call_remote", "reliable")
func done() -> void:
	if Net.is_host():
		finished[multiplayer.get_remote_sender_id()] = true


func _ready() -> void:
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL party camera timeout")
		get_tree().quit(2))
	run.call_deferred()


func run() -> void:
	while Net.roster.size() != 5 or Net.local_player() == null or Net._peers_here(Net.visit()).size() != 4:
		await get_tree().process_frame
	if Net.is_host():
		while ready_peers.size() < 4:
			await get_tree().process_frame
		begin.rpc()
	else:
		arrived.rpc_id(1)
	while not start:
		await get_tree().process_frame
	var p := Net.local_player()
	# The host can close the party and unload the Yard before guests print.
	var tested_class := p.class_id
	var initial := "--first-person" in OS.get_cmdline_user_args()
	for i in 3:
		if i > 0:
			for down in [true, false]:
				var key := InputEventKey.new()
				key.keycode = KEY_X
				key.physical_keycode = KEY_X
				key.pressed = down
				Input.parse_input_event(key)
				await get_tree().process_frame
		await get_tree().create_timer(0.4).timeout
		var eye := initial if i != 1 else not initial
		check(p.first_person == eye and p.camera.current and p.model.visible != eye, "local camera")
		if eye:
			check(p.eye_weapon != null and p.eye_weapon.visible and p.eye_weapon.grip.get_child_count() > 0, "equipped " + str(p.class_id))
			if p.class_id == &"barrow_knight":
				check(p.eye_weapon.knight != null and not p.basic._can_rehearse(p), "Knight grip with online timing")
		var count := 0
		for other in Party.members(get_tree()):
			if other is RemotePlayer and other.model.visible and other.camera == null and other.eye_weapon == null:
				count += 1
		check(count == 4, "four remote bodies, no remote viewmodels")
	if Net.is_host():
		while finished.size() < 4:
			await get_tree().process_frame
	else:
		done.rpc_id(1)
		await get_tree().create_timer(1.0).timeout
	print("PARTY CAMERA ",tested_class," failures ",failures)
	get_tree().quit(1 if failures else 0)
