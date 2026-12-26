extends Node
## Measures what a level costs to draw and run, standing where a player stands (environment-art E25).
##   xvfb-run -a godot --path . --rendering-driver vulkan res://scenes/runewick.tscn -- --autotest=perf
## The spots are in tests/perf_spots.json. Options: --out=DIR (also save a picture of every spot),
## --only=name1,name2, --quality=0 (Low), 1 or 2, and --compare, which also measures every spot without one thing at a time: the
## sun's shadow, lamp shadows, people, scenery, extra scenery.
## Triangles, draw calls and memory are the same on every computer. The milliseconds are not: compare
## them only with other runs on the same machine.

## Frames to let the light, fog and loading settle, and then to measure.
const SETTLE := 3
const FRAMES := 1
const PARTS: Array[String] = ["sun", "lamps", "people", "scenery", "extra"]
const FakeFriend = preload("res://tests/fake_friend.gd")

var _out: String = ""
var _only: PackedStringArray = []
var _compare: bool = false
var _quality: int = Graphics.HIGH
var _started: int = Time.get_ticks_msec()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--quality="):
			_quality = int(arg.trim_prefix("--quality="))
		elif arg == "--compare":
			_compare = true
	Game.debug_god_mode = true
	_go.call_deferred()


func _go() -> void:
	while get_tree().get_first_node_in_group(&"player") == null:
		await get_tree().process_frame
	print("ready after %.1f s, %d nodes" % [(Time.get_ticks_msec() - _started) / 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	Settings.data.graphics = _quality
	Settings.apply()
	var level := get_tree().current_scene
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/perf_spots.json"))
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("%-16s %9s %9s %6s %6s %7s %7s %7s" % ["spot", "seen tri", "shade tri", "draws", "shade", "cpu ms", "gpu ms", "MB"])
	for s: Dictionary in all.get(level.scene_file_path.get_file().get_basename(), []):
		if not _only.is_empty() and not String(s["name"]) in _only:
			continue
		await _measure(level, view, s)
	get_tree().quit(0)


func _measure(level: Node, view: RID, s: Dictionary) -> void:
	var at := Vector3(s["at"][0], s["at"][1], s["at"][2])
	var look := Vector3(s["look"][0], s["look"][1], s["look"][2])
	var me := get_tree().get_first_node_in_group(&"player") as Player
	me.global_position = at
	me.camera_yaw = atan2(at.x - look.x, at.z - look.z)
	me.camera_pitch = float(s.get("pitch", -0.2))
	var friends: Array[Node] = []
	for i in int(s.get("friends", 0)):
		var f := FakeFriend.new()
		f.class_id = ClassData.IDS[(i + 1) % ClassData.IDS.size()]
		f.peer_id = 20 + i
		level.add_child(f)
		f.go_to(at.lerp(look, 0.35) + Vector3((i - 1.5) * 2.4, 0, absf(i - 1.5)))
		friends.append(f)
	await _row(view, s["name"])
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, s["name"]], 0.93)
	if _compare:
		for part in PARTS:
			var gone := _leave_out(level, part)
			await _row(view, "  no " + part)
			for n in gone:
				n.set(gone[n], true)
	for f in friends:
		f.queue_free()


## Measures what is on screen now and prints one line.
func _row(view: RID, title: String) -> void:
	for i in SETTLE:
		await get_tree().process_frame
	var cpu := 0.0
	var gpu := 0.0
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(view)
	var info := func(kind: RenderingServer.ViewportRenderInfoType, what: RenderingServer.ViewportRenderInfo) -> int:
		return RenderingServer.viewport_get_render_info(view, kind, what)
	print("%-16s %9d %9d %6d %6d %7.2f %7.0f %7d" % [title,
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		cpu / FRAMES, gpu / FRAMES, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


## Switches one part of the picture off. Returns {what was switched off: its property}, to undo it.
func _leave_out(level: Node, part: String) -> Dictionary[Node, StringName]:
	var gone: Dictionary[Node, StringName] = {}
	match part:
		"sun", "lamps":
			for l: Light3D in level.find_children("*", "Light3D", true, false):
				if l.shadow_enabled and (l is DirectionalLight3D) == (part == "sun"):
					gone[l] = &"shadow_enabled"
		"scenery":
			gone[level.get_node("Scenery")] = &"visible"
		"extra":
			for n in get_tree().get_nodes_in_group(&"scenery_extra"):
				gone[n] = &"visible"
		"people":
			for n in level.find_children("*", "Skeleton3D", true, false):
				gone[n] = &"visible"
	for n in gone:
		n.set(gone[n], false)
	return gone
