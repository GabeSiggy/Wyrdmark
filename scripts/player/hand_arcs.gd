extends MeshInstance3D
## One reusable camera-facing mesh. Re-anchor every frame as the fingers extend.
const Arm := preload("res://scripts/player/view_arm.gd")
const ICE := Color(0.50,0.82,1.45)
var lines := ImmediateMesh.new()
var rng := RandomNumberGenerator.new()
var clock := 0.0
var remaining := 0.0
var target := Vector3.ZERO
var flash := OmniLight3D.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	flash.light_color = Color(0.45,0.71,1.0)
	flash.omni_range = 3.3
	flash.light_energy = 0
	flash.shadow_enabled = false
	add_child(flash)


func strike(at: Vector3) -> void:
	target = at
	remaining = 0.18


func draw_relic(grip: Node3D, eye: Vector3, binder: bool, delta: float) -> void:
	if remaining<=0:
		if visible:
			hide()
			lines.clear_surfaces()
		return
	show()
	var phase := 1.0-remaining/0.18
	var origin := grip.to_global(Vector3.UP*0.69)
	var span := target-origin
	var lateral := span.normalized().cross(Vector3.UP)
	var tint := Color(0.72,0.32,0.82) if binder else Color(0.62,0.91,0.28)
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# The hit already resolved. Draw the full connection, then reel in the
	# Binder thread or let the Seer's trailing end flick away from the crown.
	var fade := smoothstep(0.25,1.0,phase)
	for strand in [-1.0,1.0]:
		var points := PackedVector3Array()
		for i in 21:
			var t := i/20.0
			t = t*(1.0-fade) if binder else lerpf(fade,1.0,t)
			var bow := sin(PI*t)*minf(0.16,span.length()*0.035)
			var wave := sin(4.0*PI*t+phase*5.0) if binder else 0.5
			points.append(origin+span*t+bow*(Vector3.UP+lateral*wave*float(strand)))
		HitLook._strip(lines,points,eye,0.009*(1.0-fade),0.65,tint)
	lines.surface_end()
	remaining = maxf(0.0,remaining-delta)


func draw(left: Arm, grip: Node3D, eye: Vector3, lift: float, delta: float) -> void:
	clock += delta
	var charging := left.visible and lift > 0.18
	if not charging and remaining <= 0:
		flash.light_energy = 0.0
		if visible:
			hide()
			lines.clear_surfaces()
		return
	show()
	rng.seed = int(clock*20)
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var palm := left.to_global(Vector3(-0.102,0.03,0.018))
	if charging:
		for i in [0,2,4]:
			var digit := left.bones.get_bone_global_pose(left.digits[i*3+2])
			var tip := left.bones.to_global(digit.origin)
			_arc(tip,palm,eye,0.00053,0.0023,7)
	if remaining > 0:
		flash.global_position = target+Vector3.UP*0.38
		flash.light_energy = 2.0*smoothstep(0,0.17,remaining)
		var start := grip.to_global(Vector3.UP*0.72)
		var near := eye+(start-eye)*6.0
		var bend := near.lerp(target,0.065)
		# Keep the short segment bright against sunlit terrain as the staff moves.
		var width := 0.019*minf(1,remaining*12)
		_arc(start,bend,eye,width*0.18,0.003,7)
		_arc(bend,target,eye,width,0.11,19)
		for i in 3:
			var fork := bend.lerp(target,0.43+i*0.15)
			_arc(fork,fork+Vector3(rng.randf_range(-0.42,0.42),0.29,-0.18),eye,width*0.44,0.05,5)
		remaining = maxf(0,remaining-delta)
	else:
		flash.light_energy = 0.0
	lines.surface_end()


func _arc(a: Vector3, b: Vector3, eye: Vector3, width: float, scatter: float, count: int) -> void:
	var points := PackedVector3Array([a])
	for i in range(1,count):
		var jitter := Vector3(rng.randf()-0.5,rng.randf()-0.5,rng.randf()-0.5)
		points.append(a.lerp(b,float(i)/count)+jitter*scatter)
	points.append(b)
	HitLook._strip(lines,points,eye,width,0.55,ICE)
