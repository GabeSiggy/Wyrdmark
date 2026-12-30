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
var embers := PackedVector3Array()
var impact_age := 1.0
var strong_hit := false
var impact_axis := Vector3.FORWARD


func clear_strike() -> void:
	remaining = 0.0
	impact_age = 1.0
	flash.light_energy = 0.0
	lines.clear_surfaces()
	hide()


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


func strike(at: Vector3, strong: bool = false) -> void:
	target = at
	remaining = 0.18
	impact_age = 0.0
	strong_hit = strong
	impact_axis = target.direction_to((get_parent() as Node3D).global_position)
	embers.clear()
	if strong:
		# Cosmetic sampling is independent of charge duration and simulation RNG.
		rng.seed = hash(at)
		for i in 16:
			var a := TAU*(i+rng.randf_range(-0.3,0.3))/16.0
			embers.append(Vector3(cos(a),sin(a)+0.28,rng.randf_range(0.1,0.5))*rng.randf_range(2.1,5.2))


func _residue(eye: Vector3) -> void:
	# One shared strip mesh. Stable initial velocities keep the trails continuous.
	var toward := impact_axis
	var right := Vector3.UP.cross(toward).normalized()
	var origin := target+toward*0.45
	var t := impact_age
	var prev := maxf(0,t-0.043)
	var width := 0.044*(1.0-smoothstep(0.095,0.36,t))
	for v in embers:
		var velocity := right*v.x+Vector3.UP*v.y+toward*v.z
		var tail := origin+velocity*prev+Vector3.DOWN*6.5*prev*prev
		var tip := origin+velocity*t+Vector3.DOWN*6.5*t*t
		HitLook._strip(lines,PackedVector3Array([tip,tail]),eye,width,0.08,ICE)


func _briar_leaves(age: float) -> void:
	# Keep each leaf at the contact, even if the player turns away.
	var right := Vector3.UP.cross(impact_axis).normalized()
	var origin := target+impact_axis*0.42
	for i in 11:
		var a := i*2.4
		var outward := right*cos(a)+Vector3.UP*(sin(a)+0.45)
		var t := age*(1.0+0.11*(i%3))
		var center := origin+outward*(1.0-exp(-5.0*t))*0.90-Vector3.UP*3.6*t*t
		var twist := a+t*9.0
		var size := 0.18*(1.0-smoothstep(0.21,0.46,t))
		if size<=0.0:
			continue
		var tip := (right*cos(twist)+Vector3.UP*sin(twist))*size
		var edge := (Vector3.UP*cos(twist)-right*sin(twist))*size*0.52*cos(t*13.0+a)
		for sign_x in [-1,1]:
			lines.surface_set_color(Color(0.68,1.12,0.12) if sign_x==1 else Color(0.025,0.12,0.016))
			lines.surface_add_vertex(center-tip)
			lines.surface_add_vertex(center+edge*float(sign_x))
			lines.surface_set_color(Color(0.93,1.0,0.41))
			lines.surface_add_vertex(center+tip)


func draw_relic(grip: Node3D, eye: Vector3, binder: bool, delta: float) -> void:
	var duration := 0.39 if binder else 0.46
	if impact_age>=duration:
		if visible:
			hide()
			lines.clear_surfaces()
		return
	show()
	var phase := impact_age/duration
	var origin := grip.to_global(Vector3.UP*0.69)
	var span := target-origin
	var lateral := span.normalized().cross(Vector3.UP)
	var tint := Color(0.64,0.19,0.86) if binder else Color(0.62,0.91,0.28)
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# The hit already resolved. Draw the full connection, then reel in the
	# Binder thread or let the Seer's trailing end flick away from the crown.
	var fade := smoothstep(0.18,1.0,phase) if binder else smoothstep(0.08,0.44,phase)
	for strand in [-1.0,1.0]:
		if fade>=1.0:
			break
		var points := PackedVector3Array()
		for i in 21:
			var t := i/20.0
			t = t*(1.0-fade) if binder else lerpf(fade,1.0,t)
			var bow := sin(PI*t)*minf(0.30,span.length()*0.045)
			var twist := 4.0*PI*t+phase*6.0
			var curl := Vector3.UP*cos(twist)+lateral*sin(twist)
			var drift := (curl*float(strand)-Vector3.UP*0.52) if binder else (Vector3.UP+curl*float(strand)*0.36)
			points.append(origin+span*t+bow*drift)
		HitLook._strip(lines,points,eye,0.014*(1.0-fade),0.65,tint)
		if binder:
			# The bright knot returns to the moving focus after the thread connects.
			HitLook._strip(lines,points.slice(17),eye,0.034*(1.0-fade),0.28,Color(0.95,0.48,1.2))
		else:
			for j in [8,12,16]:
				var thorn := points[j]+(lateral*float(strand)+Vector3.UP*0.6)*0.14*(1.0-fade)
				HitLook._strip(lines,PackedVector3Array([points[j],thorn]),eye,0.023*(1.0-fade),0.03,tint)
	if not binder:
		_briar_leaves(impact_age)
	lines.surface_end()
	impact_age += delta
	remaining = maxf(0.0,remaining-delta)


func draw(left: Arm, grip: Node3D, eye: Vector3, lift: float, delta: float) -> void:
	clock += delta
	var charging := left.visible and lift > 0.18
	var residue := strong_hit and impact_age>0.0 and impact_age<0.36
	if not charging and remaining <= 0 and not residue:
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
		flash.global_position = target+impact_axis*0.58+Vector3.UP*0.18
		flash.light_energy = (4.2 if strong_hit else 1.8)*smoothstep(0,0.17,remaining)
		var start := grip.to_global(Vector3.UP*0.72)
		var near := eye+(start-eye)*6.0
		var bend := near.lerp(target,0.065)
		# Keep the short segment bright against sunlit terrain as the staff moves.
		var width := (0.032 if strong_hit else 0.019)*minf(1,remaining*12)
		_arc(start,bend,eye,width*0.18,0.003,7)
		var trunk := _arc(bend,target,eye,width,0.22 if strong_hit else 0.11,19)
		for i in 3:
			var fork := trunk[8+i*3]
			var branch := fork.lerp(target,0.26)+Vector3(rng.randf_range(-0.46,0.46),0.35 if i!=1 else -0.38,0)
			_arc(fork,branch,eye,width*0.64,0.075,5)
		remaining = maxf(0,remaining-delta)
	else:
		flash.light_energy = 0.0
	if residue:
		_residue(eye)
	impact_age += delta
	lines.surface_end()


func _arc(a: Vector3, b: Vector3, eye: Vector3, width: float, scatter: float, count: int) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	for i in range(1,count):
		var jitter := Vector3(rng.randf()-0.5,rng.randf()-0.5,rng.randf()-0.5)
		points.append(a.lerp(b,float(i)/count)+jitter*scatter)
	points.append(b)
	HitLook._strip(lines,points,eye,width,0.55,ICE)
	return points
