extends Node
## Pictures of the admin panel, the start window and the way in, for a person to look at.
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 res://scenes/salt_court.tscn -- --autotest=admin_pictures --start=reef --out=/tmp/pics

func _ready() -> void:
	# Drawing is off while it waits: that needs --fixed-fps, and saves minutes without a graphics card.
	RenderingServer.render_loop_enabled = false
	var out := "/tmp/pics"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var only := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().create_timer(1.0).timeout
	var id := Game.forced_start
	var me := Net.local_player()
	Game.debug_god_mode = true
	if not only.has("--windows") and not only.has("--above"):
		await _shot("%s/%s-arrive.png" % [out, id])
	me.flying = true
	me.global_position = Vector3(30, 30, 205) if id != &"cave" else Vector3(62, 26, 160)
	me.camera_pitch = -0.75
	me.camera_yaw = 0.5 if id != &"cave" else 0.9
	if not only.has("--windows"):
		await _shot("%s/%s-above.png" % [out, id])
	if only.has("--windows"):
		AdminPanel.show_in(get_tree())
		await _shot(out + "/panel.png")
		AdminPanel.show_in(get_tree())
		StartWindow.show_in(get_tree())
		await _shot(out + "/starts.png")
	get_tree().quit()


func _shot(path: String) -> void:
	for i in 50:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
