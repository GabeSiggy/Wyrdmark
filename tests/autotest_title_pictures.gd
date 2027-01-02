extends Node
## Pictures and film of the title and character screens, with made-up characters and a throwaway save
## folder (title-screen spec). Not a test: it needs a window. In a cloud session:
##   xvfb-run -a godot --path . --rendering-driver vulkan -- --autotest=title_pictures --out=/tmp/pics
## Options: --only=title,flight,near,stormcaller,...,enter,create  guest_<boss>
##   --film (numbered frames of the whole opening; use --fixed-fps 30, or --fixed-fps 24 with --fps=24) --guest=<boss> (the film shows the title with that boss instead)

const FOLDER := "user://title_pictures/"
const CAST: Array[Array] = [["Aoife", "stormcaller", 2, 1], ["Cormac", "barrow_knight", 1, 3], ["Niamh", "ogham_seer", 1, 2], ["Brannan", "wreck_captain", 0, 1], ["Ysolde", "grief_binder", 1, 4]]

var _out: String = "/tmp/title"
var _only: PackedStringArray = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _wants(id: String) -> bool:
	return _only.is_empty() or id in _only


## What the picture costs to draw, main view and the lake's mirror together.
func _cost() -> String:
	return "%d draws, %.2f M triangles, %d MB video memory" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, id], 0.93)
	print("picture ", id, " at ", Time.get_ticks_msec() / 1000.0, " s, ", _cost())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _make_cast() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER + CharacterStore.FOLDER)
	Game.store = CharacterStore.new(FOLDER)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in CAST.size():
		var look := CharacterLook.new()
		look.char_name = CAST[i][0]
		look.start_as(StringName(CAST[i][1]))
		var cfg := ConfigFile.new()
		cfg.set_value("progress", "player_class", CAST[i][1])
		cfg.set_value("character", "look", look.to_save())
		Game.store.write(i + 1, cfg)
	Game.store.account.set_value("account", "last_played", 1)
	Game.store.save_account()


func _run() -> void:
	Settings.data.graphics = Graphics.HIGH
	_make_cast()
	CharacterSelect.title_wanted = true
	get_tree().change_scene_to_file(Game.CHARACTER_SELECT)
	await _frames(3)
	var screen := get_tree().current_scene as CharacterSelect
	var stage := screen._stage
	if "--film" in OS.get_cmdline_user_args():
		await _film(screen)
		get_tree().quit()
		return
	if _wants("title"):
		screen._title._burn.custom_step(20.0)
		for c: Control in [screen._title._line, screen._title._prompt, screen._title._corner]:
			CourtStyle.appear(c, true, 0.01)
		await _frames(7)
		await _shot("title")
	screen._title._burn.custom_step(20.0)
	# --only=guest_senan,... shows one of the bosses behind the mountains, halfway.
	for g in stage.lake.guests.list.guests:
		if "guest_" + String(g.id) in _only:
			stage.lake.guests.bring(g)
			stage.lake.guests.t = 0.5 - g.pause * 0.5 - 0.06
			await _frames(6)
			await _shot("guest_" + String(g.id))
	screen._title.visible = false
	for spot: Array in [["flight", 0.45], ["near", 0.8]]:
		if _wants(spot[0]):
			stage._travel_to(spot[1])
			await _frames(5)
			await _shot(spot[0])
	stage._travel_to(1.0)
	screen._on_arrived()
	for i in CAST.size():
		if _wants(CAST[i][1]):
			screen.pick(i + 1)
			for c: Control in [screen._side, screen._plate]:
				CourtStyle.appear(c, true, 0.01)
			await _frames(8)
			await _shot(CAST[i][1])
	if _wants("enter"):
		stage.lake.tree.set_shader_parameter("wake", 0.85)
		screen._ui.visible = false
		stage._enter = 0.72
		await _frames(5)
		await _shot("enter")
	if _wants("create"):
		Cosmetics.open_creation()
		await _frames(4)
		get_tree().current_scene.set_class(&"ogham_seer")
		get_tree().current_scene.set_char_name("Niamh")
		await _frames(8)
		await _shot("create")
	get_tree().quit()


## The whole opening as numbered frames: title, flight, every hero, and through the door.
func _film(screen: CharacterSelect) -> void:
	var n := 0
	var fps := 30
	# What happens when, in seconds.
	var script: Array[Array] = [[7.0, screen._title.begin], [14.5, screen.pick.bind(2)], [17.5, screen.pick.bind(3)], [20.5, screen.pick.bind(4)], [23.5, screen.pick.bind(5)], [26.5, screen.pick.bind(1)], [30.0, screen.play]]
	var from := 0.0
	var to := 32.0
	for g in screen._stage.lake.guests.list.guests:
		if "--guest=" + String(g.id) in OS.get_cmdline_user_args():
			# Only the quiet title, with this boss passing by from the sixth second.
			script = [[6.0, screen._stage.lake.guests.bring.bind(g)]]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			from = float(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			to = float(arg.trim_prefix("--to="))
		elif arg.begins_with("--fps="):
			fps = int(arg.trim_prefix("--fps="))
	# The sky follows the real clock. Here it follows the film.
	var at: Array[int] = [0]
	RenderingServer.frame_pre_draw.connect(func() -> void: RenderingServer.global_shader_parameter_set(&"scenery_time", 40.0 + at[0] / float(fps)))
	RenderingServer.render_loop_enabled = false
	while n < to * fps:
		while not script.is_empty() and n >= script[0][0] * fps:
			(script.pop_front()[1] as Callable).call()
		await get_tree().process_frame
		n += 1
		if n % 24 == 0:
			print("film frame ", n, " at ", Time.get_ticks_msec() / 1000.0, " s")
		at[0] = n
		if n >= from * fps and n < to * fps:
			if not RenderingServer.render_loop_enabled:
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f_%05d.jpg" % [_out, n], 0.92)
