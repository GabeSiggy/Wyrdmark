extends Node
## Takes pictures of Oran's and Dahan's fights at their main moments, without a graphics card:
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 res://scenes/salt_court_trial.tscn -- --autotest=salt_pictures --room=oran --out=/tmp/pics

var _out := "/tmp/pics"
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _room() -> BossRoom:
	return get_tree().current_scene.get(&"room")


func _me() -> Player:
	return get_tree().get_first_node_in_group(&"player")


## Waits without drawing, which is much faster here. Needs --fixed-fps 60, or the undrawn frames are too short.
func _wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(seconds).timeout
	RenderingServer.render_loop_enabled = true


func _shot(id: String, from: Vector3 = Vector3.INF, to: Vector3 = Vector3.ZERO) -> void:
	if from != Vector3.INF:
		_cam.look_at_from_position(from, to)
		_cam.make_current()
	else:
		_me().camera.make_current()
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, id])
	print("picture ", id)


func _start(at: Vector3, yaw: float) -> void:
	var b := _room().boss
	_me().global_position = _room().to_global(at)
	_me().camera_yaw = yaw
	b.take_hit(HitInfo.make(1.0, &"physical", &"t", "t", _me()))
	for id: StringName in b.timers:
		b.timers[id] = 9999.0


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	Engine.max_fps = 0
	Game.debug_god_mode = true
	_cam = Camera3D.new()
	_cam.far = 400.0
	get_tree().current_scene.add_child(_cam)
	await _wait(1.0)
	if _room() is OranRoom:
		await _oran()
	else:
		await _dahan()
	get_tree().quit()


func _oran() -> void:
	var o := _room().boss as Oran
	await _shot("oran_yard", Vector3(20, 14, 26), Vector3(0, 4, -8))
	_start(Vector3(0, 0.2, 8), 0.0)
	o._send_collector()
	o._ask_toll()
	await _wait(1.0)
	await _shot("oran_play")
	o._ring_bell()
	await _wait(2.0)
	await _shot("oran_turned")
	o._call_guards()
	await _wait(4.0)
	await _shot("oran_guards", o.global_position + Vector3(6, 4, 8), o.global_position + Vector3(0, 1, 0))
	o.weights = 9
	await _wait(3.0)
	await _shot("oran_scales", Vector3(0, 5, 12), Vector3(0, 8, -21))


func _dahan() -> void:
	var d := _room().boss as Dahan
	await _shot("dahan_roofs", Vector3(42, 26, 38), Vector3(0, -2, 0))
	_start(Vector3(14, 0.2, 14), 0.0)
	d._gate_hook()
	await _wait(1.0)
	await _shot("dahan_hook")
	await _wait(1.5)
	d._leap()
	await _wait(0.6)
	await _shot("dahan_leap")
	await _wait(3.0)
	for id: StringName in d.timers:
		d.timers[id] = 9999.0
	_me().global_position = Vector3(14, 0.2, -8)
	await _wait(8.0)
	await _shot("dahan_sinking", Vector3(34, 9, 24), Vector3(14, -2, 4))
	d.swell_way = Vector3.RIGHT
	d.swell_left = 3.0
	await _wait(2.2)
	await _shot("dahan_swell", Vector3(20, 9, 6), Vector3(12, 0, -12))
	await _shot("dahan_swell_play")
	d.deck = 3
	d.global_position = DahanRoom.DECKS[3]
	_me().global_position = DahanRoom.DECKS[3] + Vector3(7, 0.2, 0)
	_me().camera_yaw = PI / 2.0
	d._shut_it()
	await _wait(1.0)
	await _shot("dahan_wall")
	await _shot("dahan_raft", Vector3(-22, 1, 20), Vector3(-28, -4, 11))
