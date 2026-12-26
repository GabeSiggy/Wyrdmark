extends Node3D
## Standalone camera study. Does not instantiate the combat level.

const LANDMARKS := preload("res://assets/sleeper/landmarks.tscn")
var camera: Camera3D
var frame := -12
var output := ""
var take := "shore"
var seconds := 0.0
var frames := 1


func _ready() -> void:
	set_process(false)
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--out="):
			output = arg.trim_prefix("--out=")
		if arg.begins_with("--take="):
			take = arg.trim_prefix("--take=")
		if arg.begins_with("--frames="):
			frames = int(arg.trim_prefix("--frames="))
	var landmarks := LANDMARKS.instantiate()
	if "--check" in args:
		add_child(landmarks)
		var valid := landmarks.get_child_count() == 2
		valid = valid and landmarks.find_children("*", "CollisionObject3D", true, false).is_empty()
		valid = valid and landmarks.find_children("*", "NavigationRegion3D", true, false).is_empty()
		for part: Node in landmarks.get_children():
			var bodies := part.find_children("*", "MeshInstance3D", true, false)
			valid = valid and not bodies.is_empty()
			for body: MeshInstance3D in bodies:
				valid = valid and body.mesh != null and body.mesh.get_surface_count() > 0
				valid = valid and body.get_aabb().size.length() > 0.0
		print("SL2 ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)
		set_process(false)
		return
	SaltgraveScenery.new().build(self)
	# The game's cove has its own bell and island now. The study frames a second pair, so drop those.
	find_child("Landmarks", true, false).free()
	camera = Camera3D.new()
	add_child(camera)
	camera.far = 650
	if "--before" in args:
		landmarks.free()
	else:
		add_child(landmarks)
		_study_light()
	_pose(0.0)
	set_process(true)


func _study_light() -> void:
	var path: MoodPath = $Scenery/MoodPath
	path.set_process(false)
	var env := path.environment
	env.fog_density = 0.00085
	env.volumetric_fog_enabled = false
	env.fog_sky_affect = 0.12
	env.fog_light_color = Color("a49898")
	env.ssao_enabled = true
	var storm := ShaderMaterial.new()
	storm.shader = preload("res://assets/sleeper/squall.gdshader")
	storm.set_shader_parameter("grain", preload("res://assets/scenery/grain.png"))
	env.sky.sky_material = storm
	env.ambient_light_sky_contribution = 0.32
	env.glow_intensity = 0.32
	var sea := MeshInstance3D.new()
	var surface := PlaneMesh.new()
	surface.size = Vector2(240, 340)
	surface.subdivide_width = 480
	surface.subdivide_depth = 580
	sea.mesh = surface
	sea.position = Vector3(-170,0.68,-40)
	var swell := ShaderMaterial.new()
	swell.shader = preload("res://assets/sleeper/swell.gdshader")
	swell.set_shader_parameter("grain", preload("res://assets/scenery/grain.png"))
	sea.material_override = swell
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	var rocks := Sculpt.new(1729)
	for i: int in 115:
		var r := rocks.rng.randf_range(0.14, 1.6)
		var at := Vector3(rocks.rng.randf_range(-75, -63), -0.05, rocks.rng.randf_range(-41, -33))
		Props.rock(rocks, at, r, Color("393438"))
	Scenery.birds(self, Vector3(-157, 33, -44), 12.0, 8, Color("262530"), 29.0)
	for i: int in 18:
		var base := Vector3(-72 + rocks.rng.randf_range(-0.65,0.65), 0.22, -42.5 + rocks.rng.randf_range(-1.8,1.8))
		Props.rock(rocks, base, rocks.rng.randf_range(0.54, 1.18), Color("433b36"))
	rocks.commit(self, 0.2, 1.6, false)
	path.sun.rotation_degrees = Vector3(-25,-55,0)
	path.sun.light_color = Color("ffd4a8")
	path.sun.light_energy = 3.15


func _pose(t: float) -> void:
	camera.fov = 49
	camera.position = Vector3(-59.5 - t * 2.1, 4.0 - 1.0 * t, -42.4 - 0.55 * t)
	var focus := Vector3(-97, 4.7 + 2.2 * t, -44.3 - 2.6 * t)
	if take == "flight":
		camera.position = Vector3(-68 - 36 * t, 7 + t * 14, -40 - 38 * t)
		focus = Vector3(-203, 21, -57 - 20 * t)
		camera.fov = 48 - 9 * t
	if take == "bell":
		camera.position = Vector3(-63.8 - t * 2.8, 2.65 + 2.1 * t, -41.0 - t * 4.4)
		focus = Vector3(-70, 2.3, -38.8 - 1.5 * t)
		camera.fov = 48 + 5 * t
	camera.look_at(focus)


func _process(delta: float) -> void:
	if output.is_empty():
		seconds += delta
		_pose(0.5 - 0.5 * cos(seconds * 0.27))
		return
	frame += 1
	if frame < 0:
		return
	_pose(smoothstep(0.0, 1.0, float(frame) / maxf(frames - 1, 1)))
	await RenderingServer.frame_post_draw
	var file := output.path_join("%05d.jpg" % frame)
	var err := get_viewport().get_texture().get_image().save_jpg(file, 0.965)
	if err != OK:
		push_error(error_string(err))
	if err != OK or frame + 1 >= frames:
		set_process(false)
		get_tree().quit(err)
