extends Node
## Pictures of the Salt Court's layout from fixed places, for the layout plan and for ChatGPT. --out=DIR
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 res://scenes/salt_court.tscn -- --autotest=salt_views --start=cave --out=/tmp/views
## --only=market,alley draws just those. Drawing is off while it waits, which needs --fixed-fps.

## Name, where the eye is, what it looks at.
const VIEWS: Array[Array] = [
	["air", Vector3(150, 190, 250), Vector3(0, -20, 0)],
	["gate", Vector3(0, 4.2, 163), Vector3(0, 2, 60)],
	["market", Vector3(3, -4, 126), Vector3(0, 0, 40)],
	["alley", Vector3(-98, -12.2, 77), Vector3(-98, -10, 40)],
	["court", Vector3(-104, -10.5, 77), Vector3(-92, -10, 60)],
	["wall_street", Vector3(-104, -12, 104), Vector3(-146, -4, 30)],
	["shipyard", Vector3(-86, -10.5, 6), Vector3(-150, -14, -2)],
	["shipyard_dock", Vector3(-134, -12.2, 16), Vector3(-150, -13, -6)],
	["shipyard_back", Vector3(-139, -12.2, -14), Vector3(-90, -12, 6)],
	["shipyard_wall", Vector3(-150, 6, 36), Vector3(-114, -14, -4)],
	["ring_street", Vector3(30, -12, 30), Vector3(0, -2, -40)],
	["bell_walk", Vector3(0, -1.5, -134), Vector3(10, 8, -80)],
	["singers_bridge", Vector3(146, -5, 2), Vector3(80, -3, 0)],
	["wall", Vector3(150, 6, -66), Vector3(40, 0, -170)],
	["cistern", Vector3(-6, -20.6, 86), Vector3(-34, -28, 62)],
	["cistern_floor", Vector3(-40, -30, 84), Vector3(-10, -25, 58)],
	["larder", Vector3(-66, -29.5, -14), Vector3(-88, -25, -32)],
	["tunnel", Vector3(47, -0.4, 159.5), Vector3(86, -14, 150)],
	["roofs", Vector3(-20, -3, 82), Vector3(-44, -6, 14)],
]


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var out := "/tmp/views"
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	await _frames(40)
	Game.debug_god_mode = true
	(get_tree().current_scene.get(&"hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = 75.0
	get_tree().current_scene.add_child(cam)
	for v in VIEWS:
		if not only.is_empty() and not v[0] in only:
			continue
		cam.look_at_from_position(v[1], v[2])
		cam.make_current()
		await _frames(20)
		RenderingServer.render_loop_enabled = true
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, v[0]], 0.92)
		print("%s: %d thousand triangles, %d draws" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		RenderingServer.render_loop_enabled = false
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
