extends Node3D
## A plain photo studio for one model at a time. Saves pictures from several sides and quits.
##   godot --path . res://tests/empty_room.tscn -- --autotest=studio --model=folk/barrow_wight --out=C:/temp/studio
## --model= is a file in assets/models without ".glb" (folk/..., npcs/..., wispmire/...) or a class:
## barrow_knight, ogham_seer, stormcaller. A boss: brannoc, morrigh, hrafnkel. --views=25,90,180 are the sides in degrees (0 is the front).
## --weapon=tide_greatsword puts another weapon in a class's hand and adds a picture of it. --close adds a close-up of the head, --game a wide picture at the distance of the game's camera. --at=2 is the second of the animation, --anim=idle which one.

const PICTURE_SIZE := Vector2i(900, 1200)
const GAME_SIZE := Vector2i(1920, 1080)
const GAME_CUT := Vector2i(900, 640)  # only the middle of the screen is kept
const GAME_FOV := 70.0
const GAME_DISTANCE := 8.0

var _args: Dictionary[String, String] = {}
var _lamps := Node3D.new()  # turns with the camera, so the back is lit as well as the front


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	_light()
	var id: String = _args.get("model", "barrow_knight")
	var box := _show_class(StringName(id)) if StringName(id) in ClassData.IDS else _show_file(id)
	var out: String = _args.get("out", "user://studio")
	DirAccess.make_dir_recursive_absolute(out)
	var tall := box.end.y
	var middle := Vector3(0, tall * 0.5, 0)
	# Far enough to fit the height, or the width of wings and weapons in an upright picture.
	var span := maxf(tall, maxf(box.size.x, box.size.z) * 1.15)
	var shots: Array[Array] = []
	for v: String in String(_args.get("views", "25,90,180")).split(","):
		shots.append(["%s_%s" % [id.get_file(), v], float(v), middle, span * 1.06])
	if _args.has("close"):
		for i in 3:
			await get_tree().process_frame
		var bones := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var at := bones.find_bone("head")
		var head: Vector3 = Vector3(0, tall * 0.88, 0) if at < 0 else (bones.global_transform * bones.get_bone_global_pose(at)) * Vector3(0, 0.1, 0)
		shots.append([id.get_file() + "_close", 25.0, head, float(_args.get("size", "0.8"))])
	if _args.has("weapon"):
		for i in 3:
			await get_tree().process_frame
		var bones := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var grip := bones.global_transform * bones.get_bone_global_pose(bones.find_bone("weapon"))
		shots.append(["weapon_" + String(_args["weapon"]), 25.0, grip * Vector3(0, 0.45, 0), 2.1])
	if _args.has("game"):
		shots.append([id.get_file() + "_game", 25.0, Vector3(0, tall * 0.5, 0), 0.0])
	get_viewport().disable_3d = true
	var view := SubViewport.new()
	view.size = PICTURE_SIZE
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var cam := Camera3D.new()
	cam.fov = 28.0
	view.add_child(cam)
	cam.make_current()
	for s in shots:
		var a := deg_to_rad(s[1])
		var in_game: bool = s[3] == 0.0
		view.size = GAME_SIZE if in_game else PICTURE_SIZE
		cam.fov = GAME_FOV if in_game else 28.0
		var far: float = GAME_DISTANCE if in_game else s[3] / (2.0 * tan(deg_to_rad(cam.fov * 0.5)))
		var aim: Vector3 = s[2]
		_lamps.rotation.y = -a
		cam.look_at_from_position(aim + Vector3(sin(a) * far, far * (0.3 if in_game else 0.05), -cos(a) * far), aim)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := view.get_texture().get_image()
		if in_game:
			picture = picture.get_region(Rect2i((GAME_SIZE - GAME_CUT) / 2, GAME_CUT))
		picture.save_jpg("%s/%s.jpg" % [out, s[0]], 0.95)
	print("STUDIO saved %d pictures of %s in %s" % [shots.size(), id, out])
	get_tree().quit(0)


func _show_class(id: StringName) -> AABB:
	var m := ClassModel.new()
	var look := Cosmetics.model_look(id, Game.base_class_look(id)).duplicate()
	if id == &"stormcaller":
		look.merge({"beard": 2, "hair_style": 2, "hair_color": Color(0.78, 0.82, 0.9)}, true)
	if _args.has("weapon"):
		look["weapon"] = StringName(_args["weapon"])
	m.build(id, look)
	var body := CharacterBody3D.new()
	add_child(body)
	m.host = body
	body.add_child(m)
	return AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 2.25, 1.8))


func _show_file(id: String) -> AABB:
	var boss: Node3D = null
	match id:
		"brannoc": boss = BrannocModel.new().build((load("res://data/dungeons/saltgrave/bosses/brannoc.tres") as BossData).body_color)
		"morrigh": boss = MorrighModel.new().build((load("res://data/dungeons/saltgrave/bosses/morrigh.tres") as BossData).body_color)
		"hrafnkel": boss = HrafnkelModel.new().build((load("res://data/dungeons/saltgrave/bosses/hrafnkel.tres") as BossData).body_color)
	if boss:
		add_child(boss)
		return _box(boss)
	if id.begins_with("npcs/"):
		var n := NpcModel.new().build(id.get_file())
		add_child(n)
		n.player.seek(float(_args.get("at", "1")), true)
		return AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 2.05, 1.8))
	var body := (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate() as Node3D
	add_child(body)
	for piece: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			var masked: bool = piece.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2 != 0
			var worn := RealSurfaces.dress(piece.mesh.surface_get_material(i).resource_name, Color.WHITE, masked)
			if worn:
				piece.set_surface_override_material(i, worn)
	var player := body.find_child("AnimationPlayer") as AnimationPlayer
	if player:
		player.play(StringName(_args.get("anim", "idle")))
		player.seek(float(_args.get("at", "1")), true)
	return _box(body)


func _box(of: Node3D) -> AABB:
	var box := AABB()
	for piece: MeshInstance3D in of.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(piece.global_transform * piece.get_aabb())
	return box


func _light() -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.33, 0.35, 0.37)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.70, 0.82)
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true  # so eyes, runes and lightning show their colour
	world.environment = e
	add_child(world)
	add_child(_lamps)
	for l: Array in [[Vector3(-38, 150, 0), 2.6, Color(1, 0.93, 0.82), true], [Vector3(-20, -50, 0), 1.5, Color(0.6, 0.75, 1), false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		sun.shadow_enabled = l[3]
		sun.directional_shadow_max_distance = 12.0
		_lamps.add_child(sun)
