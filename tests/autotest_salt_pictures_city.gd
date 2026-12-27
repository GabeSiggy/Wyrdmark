extends Node
## Pictures of the Salt Court's boss rooms and streets as you see them in play. --out=DIR
##   xvfb-run -a godot --path . --fixed-fps 60 --rendering-driver opengl3 res://scenes/salt_court.tscn -- --autotest=salt_pictures_city --out=/tmp/pics
## Drawing is off while it waits: that needs --fixed-fps, and saves minutes without a graphics card.

const PLACES: Array[Array] = [
	["cove", Vector3(0, 0.1, 160), Vector3(0, 3, 120)],
	["senan", Vector3(127.2, -23.4, -21), Vector3(150, -20, -21)],
	["morrigh", Vector3(-68.6, -32.4, -21), Vector3(-86, -31, -24)],
	["oran", Vector3(-39.5, -13.9, 39.5), Vector3(-60, -10, 60)],
	["brannoc", Vector3(-57, -13.9, 0), Vector3(-83, -12, 0)],
	["nine", Vector3(58, -7.9, 0), Vector3(78, -5, 0)],
	["dahan", Vector3(68, -6.4, -32.4), Vector3(62, -5, -60)],
	["corran", Vector3(0, -3.9, -61.6), Vector3(0, -2, -85)],
]


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var out := "/tmp/pics"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await _frames(40)
	Game.debug_god_mode = true
	var me := Net.local_player()
	for p in PLACES:
		if p[0] == "dahan":
			(get_tree().current_scene.get(&"run") as SaltCourtRun).flood(true)
			await _frames(80)
		me.global_position = p[1]
		me.velocity = Vector3.ZERO
		me.camera_yaw = atan2(p[1].x - p[2].x, p[1].z - p[2].z)
		me.camera_pitch = -0.08
		await _frames(50)
		RenderingServer.render_loop_enabled = true
		await _frames(3)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, p[0]], 0.92)
		RenderingServer.render_loop_enabled = false
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
