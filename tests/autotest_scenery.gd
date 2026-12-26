extends Node
## Takes pictures of a level, or films slow camera moves through it, with the HUD hidden.
## The camera stops and the rule numbers are in tests/scenery_shots.json, one entry per level.
##   xvfb-run -a godot --path . res://scenes/runewick.tscn -- --autotest=scenery --out=/tmp/pics
## Options: --only=name1,name2   --player (keep the player in view)
##          --tells (draw one ground warning of each kind in front of the camera)
##          --hud (keep the player, the menus and the name labels, as when you play)
##          --shots=path (another list of stops)
##          --film (every stop is a moving shot, saved as numbered frames; add --fixed-fps 30
##          before the two dashes. A stop may give "from2", "to2", "seconds", "tells" and "extra".
##          "path": a list of [from, to] pairs gives a curved move instead of a straight one.
##          "run": a list of points sends the player along them, seen by the game's own camera.
##          "marks": true shows the route marks of a rough layout.
##          "play": true stands the player at "from" and uses the game's own camera)
##          "open": true opens every gate first, "empty": true hides enemies and bosses)
## Headless (as in tests/check.sh) it takes no pictures: it checks the scenery rules instead.

## Shadow lamps the player can be near at once (E2).
const SHADOW_LAMPS := 8

var _out: String = "/tmp/scenery"
var _only: PackedStringArray = []
var _keep_player: bool = false
var _tells: bool = false
var _film: bool = false
var _hud: bool = false
var _shots_path: String = "res://tests/scenery_shots.json"
var _fails: int = 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
		elif arg.begins_with("--shots="):
			_shots_path = arg.trim_prefix("--shots=")
		elif arg == "--player":
			_keep_player = true
		elif arg == "--tells":
			_tells = true
		elif arg == "--hud":
			_hud = true
		elif arg == "--film":
			_film = true
	await get_tree().create_timer(0.5).timeout
	if DisplayServer.get_name() == "headless":
		await _rules()
		print("scenery autotest: %d failed" % _fails)
		get_tree().quit(1 if _fails > 0 else 0)
		return
	await _pictures()
	get_tree().quit(0)


func _level_name() -> String:
	return get_tree().current_scene.scene_file_path.get_file().get_basename()


func _pictures() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var level := get_tree().current_scene
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_shots_path))
	var shots: Array = all.get(_level_name(), [])
	if not _hud:
		hide_ui(level, _keep_player)
	var cam := Camera3D.new()
	cam.far = 600.0
	add_child(cam)
	for s: Dictionary in shots:
		if not _only.is_empty() and not String(s["name"]) in _only:
			continue
		cam.fov = float(s.get("fov", 65.0))
		if s.has("from"):
			cam.look_at_from_position(_v(s["from"]), _v(s["to"]))
		if s.has("run"):
			_stand_player(_v(s["run"][0]), _v(s["run"][1]))
		elif s.get("play", false):
			_stand_player(_v(s["from"]), _v(s["to"]))
		else:
			cam.make_current()
		if s.get("open", false):
			for g: RouteGate in level.find_children("*", "RouteGate", true, false):
				for sw in g.switches:
					sw.finish()
			await get_tree().create_timer(7.0).timeout
		if s.has("extra"):
			get_tree().set_group(&"scenery_extra", &"visible", bool(s["extra"]))
		if s.has("marks"):
			get_tree().set_group(&"route_marks", &"visible", bool(s["marks"]))
		if s.get("empty", false):
			get_tree().set_group(&"enemies", &"visible", false)
			get_tree().set_group(&"enemies", &"process_mode", Node.PROCESS_MODE_DISABLED)
		if _tells or s.get("tells", false):
			_draw_tells(level, cam)
		for i in 4 if not _tells else 45:
			await get_tree().process_frame
		if _film:
			await _shoot_film(cam, s)
			continue
		await RenderingServer.frame_post_draw
		_save("%s/%s.jpg" % [_out, s["name"]])
		print("%s: %d draw calls, %d triangles" % [s["name"],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## Puts the player somewhere, seen by the game's own camera.
func _stand_player(at: Vector3, look: Vector3) -> void:
	var p := get_tree().get_first_node_in_group(&"player") as Player
	p.global_position = at
	p.camera_yaw = atan2(at.x - look.x, at.z - look.z)
	p.camera_pitch = -0.2


func _shoot_film(cam: Camera3D, s: Dictionary) -> void:
	var from := _v(s.get("from", [0, 0, 0]))
	var to := _v(s.get("to", [0, 0, -1]))
	var from2 := _v(s.get("from2", [from.x, from.y, from.z]))
	var to2 := _v(s.get("to2", [to.x, to.y, to.z]))
	var frames := int(float(s.get("seconds", 5.0)) * 30.0)
	var path: Array = s.get("path", [])
	var run: Array = s.get("run", [])
	var p := get_tree().get_first_node_in_group(&"player") as Player
	var next := 1
	if not run.is_empty():
		_stand_player(_v(run[0]), _v(run[1]))
		p.camera_pitch = float(s.get("pitch", -0.22))
	DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, s["name"]])
	for i in frames:
		var t := float(i) / maxi(1, frames - 1)
		if not run.is_empty():
			var ahead := _v(run[next]) - p.global_position
			if Vector2(ahead.x, ahead.z).length() < 1.2 and next < run.size() - 1:
				next += 1
			p.camera_yaw = lerp_angle(p.camera_yaw, atan2(-ahead.x, -ahead.z), 0.09)
			Input.action_press(&"move_forward")
		elif not path.is_empty():
			cam.look_at_from_position(_along(path, 0, t), _along(path, 1, t))
		else:
			cam.look_at_from_position(from.lerp(from2, t), to.lerp(to2, t))
		await RenderingServer.frame_post_draw
		_save("%s/%s/%04d.jpg" % [_out, s["name"], i])
		await get_tree().process_frame


## A smooth curve through one half (0 = camera, 1 = what it looks at) of the pairs in `path`.
static func _along(path: Array, half: int, t: float) -> Vector3:
	var eased := lerpf(t, smoothstep(0.0, 1.0, t), 0.6) * (path.size() - 1)
	var i := mini(int(eased), path.size() - 2)
	var at := func(k: int) -> Vector3: return _v(path[clampi(k, 0, path.size() - 1)][half])
	return at.call(i).cubic_interpolate(at.call(i + 1), at.call(i - 1), at.call(i + 2), eased - i)


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(path, 0.93)


## One warning of each kind on the floor in front of the camera, to see that they stand out.
func _draw_tells(level: Node, cam: Camera3D) -> void:
	var ahead := -cam.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var side := ahead.cross(Vector3.UP)
	var mid := cam.global_position + ahead * 14.0
	mid.y = 0.0
	var colors: Array[Color] = [Color(1.0, 0.2, 0.1), Color(1.0, 0.9, 0.3), Color(0.9, 0.9, 1.0), Color(0.3, 0.6, 1.0)]
	for i in 4:
		Telegraph.circle(level, mid + side * (i - 1.5) * 5.6, 2.5, 6.0, func(_hit: Variant) -> void: pass, colors[i])
	Telegraph.cone(level, mid - ahead * 3.0, -ahead, 6.0, 60.0, 6.0, func(_hit: Variant) -> void: pass)


# ------------------------------------------------------------ rules (headless)

func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails += 1


## The most lamps whose shadows are on together, standing at any one of them.
func _most_shadow_lamps(lamps: Array[Node]) -> int:
	var most := 0
	for a: OmniLight3D in lamps:
		var near := 0
		for b: OmniLight3D in lamps:
			if b.shadow_enabled and a.global_position.distance_to(b.global_position) < b.distance_fade_shadow:
				near += 1
		most = maxi(most, near)
	return most


## Every photo scan in the game must be listed with its free licence in SOURCES.md.
func _check_scans() -> void:
	var listed := FileAccess.get_file_as_string("res://assets/scans/SOURCES.md")
	var missing: PackedStringArray = []
	for folder: String in ["res://assets/scans", "res://assets/scans/models"]:
		for dir in DirAccess.get_directories_at(folder):
			if not dir in ["models", "leaves"] and not ("| %s |" % dir) in listed:
				missing.append(dir)
	check(missing.is_empty() and "CC0" in listed, "E9 every scan is listed as CC0 (missing: %s)" % ", ".join(missing))


## Reads the finished level and checks the numbers in scenery_shots.json under "rules".
func _rules() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/scenery_shots.json"))
	var rule: Dictionary = all["rules"].get(_level_name(), {})
	var level := get_tree().current_scene
	var scenery := level.get_node_or_null("Scenery")
	check(scenery != null and not rule.is_empty(), "E1 %s has scenery and rules" % _level_name())
	if scenery == null:
		return
	check(level.find_children("*", "WorldEnvironment", true, false).size() == 1, "E3 one sky and one air setting")
	var lamps := scenery.find_children("*", "OmniLight3D", true, false)
	var fading := lamps.all(func(l: Node) -> bool: return (l as OmniLight3D).distance_fade_enabled)
	check(lamps.size() <= int(rule["lamps"]) and fading, "E2 %d lamps, at most %d, all fade out far away" % [lamps.size(), int(rule["lamps"])])
	check(_most_shadow_lamps(lamps) <= SHADOW_LAMPS, "E2 %d lamps cast shadows at once, at most %d" % [_most_shadow_lamps(lamps), SHADOW_LAMPS])
	_check_scans()
	var triangles := 0
	var bumps := 0
	var pieces := 0
	for n in scenery.find_children("*", "MeshInstance3D", true, false):
		var inst := n as MeshInstance3D
		# Shadow copies are never seen (E30), and a plain twin never at the same time as the real thing (E29).
		if inst.mesh == null or inst.visibility_range_begin > 0.0 or inst.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		pieces += 1
		# Light beams and glows are see-through and can be switched off, so they can't hide a warning.
		var see_through := inst.is_in_group(&"scenery_extra")
		for i in inst.mesh.get_surface_count():
			var verts: PackedVector3Array = inst.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var order: Variant = inst.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			triangles += (order as PackedInt32Array).size() / 3 if order != null else verts.size() / 3
			for arena: Array in ([] if see_through else rule.get("boss_floors", [])):
				for v in verts:
					var p := inst.global_transform * v
					if p.y > 0.06 and p.y < 2.0 and Vector2(p.x - arena[0], p.z - arena[1]).length() < arena[2]:
						bumps += 1
	for n in scenery.find_children("*", "MultiMeshInstance3D", true, false):
		var many := (n as MultiMeshInstance3D).multimesh
		if many != null and (n as MultiMeshInstance3D).visibility_range_begin <= 0.0 and many.mesh != null:
			triangles += many.mesh.get_faces().size() / 3 * many.instance_count
	check(triangles > 0 and triangles <= int(rule["triangles"]), "E2 %d scenery triangles, at most %d" % [triangles, int(rule["triangles"])])
	check(pieces <= int(rule["pieces"]), "E2 %d scenery meshes, at most %d" % [pieces, int(rule["pieces"])])
	check(bumps == 0, "E4 nothing sticks up out of a boss floor (%d points do)" % bumps)
	var before: bool = Settings.data.extra_scenery
	var extras := get_tree().get_nodes_in_group(&"scenery_extra")
	for wanted: bool in [false, true]:
		Settings.data.extra_scenery = wanted
		Settings.apply()
		await get_tree().process_frame
		var right := not extras.is_empty()
		for e in extras:
			right = right and (e as Node3D).visible == wanted
		check(right, "E6 Extra scenery %s: %d pieces follow" % ["on" if wanted else "off", extras.size()])
	Settings.data.extra_scenery = before
	Settings.apply()


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func hide_ui(level: Node, keep_player: bool) -> void:
	for n in level.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	for n in level.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false
	if not keep_player:
		for n in level.get_tree().get_nodes_in_group(&"player"):
			(n as Node3D).visible = false
