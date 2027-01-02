extends Node3D
## Camera-local dusk falls away at the edges of the quay.
const MOOD := preload("res://data/scenery/quay_vigil.tres")
const U := LayoutMixes.UPPER
const FIRE := Color("ff9947")
const TIDE := Color("58dbef")
const PATH := [Vector3(0,0,209),Vector3(7,0,202),Vector3(7,U,159),Vector3(7,U,84),Vector3(-7,U,84),Vector3(-7,U,35),Vector3(56,U,35),Vector3(56,U,-21),Vector3(158,U,-21)]
var last_mix := -1.0
var last_height := -9.0
var glass := ShaderMaterial.new()
var lights: Array[OmniLight3D] = []
var shade := MeshInstance3D.new()
var chime := AudioStreamPlayer.new()
var elapsed := -1.0
var rest := 0.0
var gaze := 0.0
var work := 0.0
var hour := 0.0

func _ready() -> void:
	preload("res://scripts/scenery/quay_crafts.gd").new().build(self)
	_windows()
	_lighting()
	chime.stream = get_parent().sound.voices[3].stream
	chime.pitch_scale = 0.56
	chime.volume_db = -13
	add_child(chime)

func _windows() -> void:
	glass.shader = preload("res://scripts/scenery/quay_window.gdshader")
	var s := Sculpt.new(133)
	for at: Vector3 in [Vector3(-9.15,2.45,193.36),Vector3(-9.0,5.0,199.31)]:
		var pane := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.53,1.72)
		pane.mesh = q
		pane.material_override = glass
		pane.position = at
		add_child(pane)
		for side in [-1,1]:
			s.box(Vector3(0.11,1.9,0.15),at+Vector3.RIGHT*0.81*side,Props.DARK_WOOD)
			s.box(Vector3(1.94,0.13,0.23),at+Vector3.UP*0.91*side,Props.WOOD)
			s.box(Vector3(0.038,1.73,0.05),at+Vector3(0.34*side,0,0.03),Props.DARK_WOOD)
		s.box(Vector3(1.58,0.045,0.07),at+Vector3(0,0.51,0.06),Props.DARK_WOOD)
	s.commit(self,0.12)
	var floor_patch := PlaneMesh.new()
	floor_patch.size = Vector2(2.58,3.56)
	shade.mesh = floor_patch
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/scenery/quay_shadow.gdshader")
	shade.material_override = mat
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position = Vector3(-9,0.732,197.13)
	add_child(shade)

func _lighting() -> void:
	# A warm chain of work lights, cooler reflections at the water and side exits.
	for at: Vector3 in [Vector3(-6.3,2.63,202.53),Vector3(-9.2,2.35,194.08),Vector3(5.2,U+2.97,132.87),Vector3(-9.76,U+2.85,73.4),Vector3(16.5,U+2.64,33.36),Vector3(154.2,U+2.94,-22.9)]:
		var light := Scenery.lamp(self,at,FIRE,2.25,6.7,0.44)
		lights.append(light)
		if Settings.data.extra_scenery:
			_motes(at)
	for at: Vector3 in [Vector3(-4,1.7,199.5),Vector3(-11.1,2.18,195),Vector3(4.3,U+0.78,139),Vector3(-13,U+0.4,71),Vector3(-21,U-6,74),Vector3(-7,U+2.8,35),Vector3(21,U+1.6,33),Vector3(36,U+2,30),Vector3(52,U+1.9,0),Vector3(56,U+2,-27)]:
		Scenery.lamp(self,at,TIDE,1.26,8.6,0.26)
	for at: Vector3 in [Vector3(7,U+3.7,119),Vector3(-7,U+3.71,62),Vector3(37,U+3.6,35),Vector3(56,U+3.5,-2),Vector3(79,U+3.8,-21),Vector3(120,U+3.8,-21)]:
		Scenery.lamp(self,at,FIRE,1.48,10,0)

func _motes(at: Vector3) -> void:
	var dust := CPUParticles3D.new()
	dust.position = at-Vector3.UP*0.9
	dust.amount = 24
	dust.lifetime = 5
	dust.preprocess = 3
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.58,1.12,1.16)
	dust.gravity = Vector3(0.015,0.045,0.018)
	dust.initial_velocity_min = 0.06
	dust.initial_velocity_max = 0.22
	dust.spread = 150
	dust.scale_amount_min = 0.28
	var grain := QuadMesh.new()
	grain.size = Vector2(0.017,0.017)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.albedo_color = Color("ffe5ac")
	grain.material = glow
	dust.mesh = grain
	dust.visibility_range_end = 16
	add_child(dust)

func _air(eye: Vector3) -> void:
	var city = get_parent().get_parent()
	var d := eye.distance_to(Vector3(-9,1,196))
	for j in range(1,PATH.size()):
		d = minf(d,eye.distance_to(Geometry3D.get_closest_point_to_segment(eye,PATH[j-1],PATH[j])))
	var blend := snappedf(1.0-smoothstep(7.0,18.0,d),0.025)
	if last_mix == blend and last_height == city._last_mood:
		return
	last_mix = blend
	last_height = city._last_mood
	var i := clampi(floori(last_height),0,city._moods.size()-2)
	var base := SceneryMood.blend(city._moods[i][1],city._moods[i+1][1],clampf(last_height-i,0,1))
	var m := SceneryMood.blend(base,MOOD,blend)
	Scenery.apply_air(city._env,m)
	Scenery.apply_sky(city._env.sky.sky_material,m)
	city._sun.light_energy = m.sun_energy
	city._sun.light_color = m.sun_color

func tick(cam: Camera3D,workers: Array[Node3D],delta: float) -> void:
	var eye := cam.global_position
	_air(eye)
	hour += delta
	rest = maxf(0,rest-delta)
	if elapsed<0 and rest<=0:
		for worker in workers:
			if eye.distance_to(worker.global_position+Vector3.UP*1.55)<4.8:
				elapsed = 0.0
				chime.play()
				break
	if elapsed>=0:
		elapsed += delta
		gaze = smoothstep(0.22,0.83,elapsed)*(1-smoothstep(3.12,4.12,elapsed))
		if elapsed>=4.12:
			elapsed = -1.0
			rest = 12.0
	work += delta*(1-gaze)
	glass.set_shader_parameter("watch",gaze)
	glass.set_shader_parameter("hour",hour)
	shade.material_override.set_shader_parameter("watch",gaze)
	for i in lights.size():
		lights[i].light_color = FIRE.lerp(TIDE,gaze*0.83)
		lights[i].light_energy = (2.15 if i==1 else 3.25)+0.1*sin(hour*4.8+i)+0.09*sin(hour*8.6)-0.43*gaze

func bind_worker(station: Node3D,body: Node3D) -> void:
	var rig := body.find_child("Skeleton3D",true,false) as Skeleton3D
	var look := preload("res://scripts/scenery/quay_gaze.gd").new()
	rig.add_child(look)
	station.set_meta("look",look)

func watch(station: Node3D,cam: Camera3D,home: float) -> void:
	if station.has_meta("eyes"):
		station.get_meta("eyes").set_shader_parameter("glint",gaze)
	var look = station.get_meta("look")
	look.focus = cam
	look.weight = gaze
	var to := cam.global_position-station.global_position
	var turn := angle_difference(deg_to_rad(home),atan2(-to.x,-to.z))
	if absf(turn)>2.85:
		turn = signf(station.get_meta("side",turn))*absf(turn)
	station.set_meta("side",turn)
	station.rotation.y = deg_to_rad(home)+clampf(turn*0.42,-1.05,1.05)*gaze
