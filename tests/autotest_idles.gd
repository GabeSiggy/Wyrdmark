extends Node3D
## A plain studio for looking at how the classes stand. Saves pictures and quits.
##   godot --path . res://tests/empty_room.tscn -- --autotest=idles --class=stormcaller --out=/tmp/idle --at=0,1,2 --views=30,120
## Run Godot with --fixed-fps 30, or the timing is off. Every picture shows all views side by side.
## --fps=30 --seconds=8 saves every frame. --fidget=sword_fidget_1 plays one little gesture
## (or 2:sword_fidget_1,8:sword_fidget_2 at those seconds), --alone lets them come by themselves, and --foe=60 puts something to look at 60 degrees to the left.
## --film smooths the edges over time (cheap), --fine does it in every picture (slow).
## --act=swing_a starts an attack, --run=1 runs for a second and stops, --weapon= and --outfit= change the look.

var _args: Dictionary[String, String] = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if _args.has("check"):
		await _check()
		return
	_light()
	var id := StringName(_args.get("class", "barrow_knight"))
	seed(int(_args.get("seed", "3")))
	var body := CharacterBody3D.new()
	add_child(body)
	var look := Cosmetics.model_look(id, Game.base_class_look(id)).duplicate()
	if id == &"stormcaller":
		look.merge({"beard": 2, "hair_style": 2, "hair_color": Color(0.78, 0.82, 0.9)}, true)
	elif id == &"ogham_seer":
		look.merge({"beard": 1, "hair_style": 2, "hair_color": Color(0.24, 0.17, 0.12)}, true)
	for slot: String in ["weapon", "outfit", "head"]:
		if _args.has(slot):
			look[slot] = StringName(_args[slot])
	var m := ClassModel.new()
	m.build(id, look)
	m.host = body
	body.add_child(m)
	var foe := Node3D.new()
	add_child(foe)
	if _args.has("foe"):  # something to look at, this many degrees to the left
		var away := deg_to_rad(float(_args["foe"]))
		m.watching = foe
		foe.position = Vector3(-sin(away) * 5.0, 0, -cos(away) * 5.0)
	var film := _args.has("fps")
	var times := _numbers(_args.get("at", "0"))
	var every := int(30.0 / float(_args.get("fps", "30")))
	var last: int = int(float(_args.get("seconds", "0")) * 30.0) if film else int(float(times.max()) * 30.0)
	var start := int(float(_args.get("from", "0")) * 30.0)
	# When each gesture comes, in pictures: "sword_fidget_1" at once, or "2:sword_fidget_1,8:sword_fidget_2".
	var gestures: Dictionary[int, StringName] = {}
	for g: String in String(_args.get("fidget", "")).split(",", false):
		var at := g.split(":")
		gestures[int(float(at[0]) * 30.0) if at.size() > 1 else start] = StringName("stand/" + at[-1])
	if _args.has("old"):  # the plain idle inside the model, to compare with
		(m._idle.get_node(&"stand") as AnimationNodeAnimation).animation = m._clip("idle")
		m.head_look.active = false
	var size := Vector2(DisplayServer.window_get_size())
	var views := _numbers(_args.get("views", "30"))
	var eyes: Array[SubViewport] = []
	for v in views:
		eyes.append(_eye(v, Vector2i(int(size.x), int(size.y))))
	get_viewport().disable_3d = true
	var out: String = _args.get("out", "/tmp/idle")
	DirAccess.make_dir_recursive_absolute(out)
	# Always the same take, from the start of the idle.
	var idle: Animation = m.player.get_animation(StringName("stand/" + m._clip("idle")))
	m.tree.advance(idle.length - float(m.tree.get("parameters/run/idle/stand/current_position")))
	for f in last + start + 1:
		if not _args.has("alone"):
			m._fidget_in = 99.0
		if f == start and _args.has("act"):
			m.play_action(StringName(_args["act"]))
		if _args.has("run"):  # runs on the spot for this many seconds, then stops
			body.velocity = Vector3(0, 0, -4.3) if f - start < int(float(_args["run"]) * 30.0) else Vector3.ZERO
		if gestures.has(f):
			m.fidget(gestures[f])
		var wanted: bool = f >= start and ((f - start) % every == 0 if film else times.any(func(t: float) -> bool: return int(t * 30.0) == f - start))
		for e in eyes:
			e.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
		await get_tree().process_frame
		if wanted:
			await RenderingServer.frame_post_draw
			var sheet := Image.create(int(size.x) * eyes.size(), int(size.y), false, Image.FORMAT_RGB8)
			for i in eyes.size():
				var shot := eyes[i].get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(int(size.x) * i, 0))
			sheet.save_jpg("%s/%05d.jpg" % [out, f - start], 0.92)
	get_tree().quit(0)


## Without pictures: `godot --headless --fixed-fps 30 --path . res://tests/empty_room.tscn -- --autotest=idles --check`
func _check() -> void:
	var bad := 0
	for id in ClassData.IDS:
		var m := ClassModel.new()
		m.build(id, Cosmetics.model_look(id, Game.base_class_look(id)))
		add_child(m)
		m._fidget_in = 999.0
		var own: Animation = m.player.get_animation(StringName("stand/" + m._clip("idle")))
		var floats := m.can_overload()
		var seen: Dictionary[String, AABB] = {}
		for f in int(own.length * 30.0):
			await get_tree().process_frame
			if f < 5:
				continue
			var spots: Dictionary[String, Vector3] = {"chest": _bone(m, "chest").origin}
			if not floats:
				# The ball of each foot, and the end of a staff that stands on the ground.
				for n: String in ["l", "r"]:
					spots["foot_" + n] = _bone(m, "foot_" + n) * Vector3(0, 0.33 if id == &"ogham_seer" else 0.17, 0)
			if id == &"ogham_seer":
				spots["staff"] = _bone(m, "weapon") * Vector3(0, -0.935, 0)
			for k in spots:
				seen[k] = seen[k].expand(spots[k]) if seen.has(k) else AABB(spots[k], Vector3.ZERO)
		for k in seen:
			var far := seen[k].size.length()
			var ok := far > 0.02 if k == "chest" else far < 0.012
			print("%s V46 %s %s moves %.1f cm while standing" % ["PASS" if ok else "FAIL", id, k, far * 100.0])
			bad += 0 if ok else 1
		var foe := Node3D.new()
		add_child(foe)
		foe.position = Vector3(-4, 0, -4)
		# Godot takes the head's turn back after each picture, so look while it is there.
		var now: Array[Basis] = [Basis()]
		m.skeleton.skeleton_updated.connect(func() -> void: now[0] = _bone(m, "head").basis)
		await get_tree().process_frame
		await get_tree().process_frame
		var before := now[0]
		m.watching = foe
		for f in 45:
			await get_tree().process_frame
		var turned := rad_to_deg((now[0] * before.inverse()).get_rotation_quaternion().get_angle())
		print("%s V47 %s turns the head %.0f degrees to a foe on the left" % ["PASS" if turned > 25.0 else "FAIL", id, turned])
		bad += 0 if turned > 25.0 else 1
		m.queue_free()
		foe.queue_free()
	get_tree().quit(1 if bad > 0 else 0)


## Where a bone is in the model, in metres, after the head and the springs have had their say.
func _bone(m: ClassModel, bone: String) -> Transform3D:
	return m.skeleton.get_bone_global_pose(m.skeleton.find_bone(bone))


func _eye(degrees: float, size: Vector2i) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.use_taa = _args.has("film")
	view.msaa_3d = Viewport.MSAA_4X if _args.has("fine") else Viewport.MSAA_DISABLED
	add_child(view)
	var cam := Camera3D.new()
	view.add_child(cam)
	cam.fov = float(_args.get("fov", "30"))
	var a := deg_to_rad(degrees)
	var far := float(_args.get("far", "5.6"))
	var aim := Vector3(0, float(_args.get("high", "1.05")), 0)
	cam.look_at_from_position(aim + Vector3(sin(a) * far, float(_args.get("up", "0.25")), -cos(a) * far), aim)
	cam.make_current()
	return view


func _numbers(text: String) -> Array[float]:
	var out: Array[float] = []
	for n in text.split(","):
		out.append(float(n))
	return out


func _light() -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.19, 0.21, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.70, 0.82)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.environment = e
	add_child(world)
	for l: Array in [[Vector3(-38, 150, 0), 2.2, Color(1, 0.93, 0.82), true], [Vector3(-20, -50, 0), 1.3, Color(0.6, 0.75, 1), false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[3]
		sun.directional_shadow_max_distance = 9.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		add_child(sun)
	var floor_ := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	floor_.mesh = plane
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.26, 0.27, 0.28)
	stone.roughness = 0.9
	floor_.material_override = stone
	add_child(floor_)
