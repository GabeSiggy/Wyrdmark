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
var link_left := 0.0
var link_target := Vector3.ZERO
var link_color := Color.WHITE
var staff_hit := false
var trace_spell: StringName
var last_origin := Vector3.ZERO


static func palm_point(left: Arm) -> Vector3:
	return left.to_global(Vector3(-0.102,0.03,0.018))


func link_palm(at: Vector3, tint: Color) -> void:
	link_target = at
	link_color = tint
	link_left = 0.21


func clear_strike() -> void:
	link_left = 0.0
	remaining = 0.0
	impact_age = 1.0
	flash.light_energy = 0.0
	lines.clear_surfaces()
	hide()


func draw_trace(left: Arm, grip: Node3D, eye: Vector3, delta: float) -> void:
	if link_left<=0:
		if visible:
			clear_strike()
		return
	show()
	var staff := trace_spell in [&"rootbind",&"blackthorn_staff",&"gravel_storm"]
	last_origin = grip.to_global(Vector3.UP*0.69) if staff else palm_point(left)
	var gun := trace_spell in [&"powder_run",&"chain_shot",&"dead_reckoning"]
	if gun:
		last_origin = left.to_global(Vector3(0,0.127,-0.319))
	var fade := smoothstep(0,0.15,link_left)
	var points := PackedVector3Array()
	for i in 15:
		var u := i/14.0
		var bow := 0.0 if gun else sin(PI*u)*(0.18 if staff else 0.09)
		points.append(last_origin.lerp(link_target,u)+Vector3(0,bow,0))
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	HitLook._strip(lines,points.slice(0,2),eye,0.0012*fade,1.0,link_color)
	HitLook._strip(lines,points.slice(1),eye,0.016*fade,0.3,link_color)
	if gun and link_left>0.14:
		for i in 7:
			var a := TAU*i/7
			var tip := left.to_global(Vector3(0,0.127,-0.319)+Vector3(cos(a)*0.055,sin(a)*0.055,-0.12-0.06*(i%2)))
			HitLook._strip(lines,PackedVector3Array([last_origin,tip]),eye,0.0024,0.02,Color(1.6,0.71,0.18))
	lines.surface_end()
	link_left = maxf(0,link_left-delta)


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


func strike(at: Vector3, strong: bool = false, from_staff := false) -> void:
	staff_hit = from_staff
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


func _cast_effect(left: Arm, center: Vector3, eye: Vector3, spell: StringName, t: float, power: float) -> void:
	var frame := (left.get_parent() as Node3D).global_basis
	var water := Color(0.12,0.66,0.85)
	var width := 0.00052*power
	match spell:
		&"drench",&"brine_lance",&"tidal_surge",&"breaker",&"riptide",&"fog_bank":
			var mist := spell==&"fog_bank"
			var fan := 0.025 if spell==&"brine_lance" else 0.14
			for i in 5:
				var points := PackedVector3Array()
				for j in 10:
					var u := j/9.0
					var h := 0.12*sin(PI*u)-0.09*u if spell==&"drench" else 0.04*sin(TAU*(u-t)+i)
					var x := (i-2)*fan*(0.12+u)
					if spell in [&"breaker",&"riptide"]:
						x -= 0.21*u
					points.append(center+frame*Vector3(x,h+(0.16*u if mist else 0.0),-u*0.42))
				HitLook._strip(lines,points,eye,width*(1.35 if mist else 0.85),0.04,Color(0.58,0.7,0.74) if mist else water)
		&"downpour",&"rain_ward",&"hanging_storm",&"call_the_thunderhead":
			var rain := spell in [&"downpour",&"rain_ward"]
			for i in 11:
				var drop := fposmod(i*0.618+t*2.0,1.0)
				var at := center+frame*Vector3((i-5)*0.044,0.19-drop*0.34,-0.18-0.06*(i%3))
				if rain:
					HitLook._strip(lines,PackedVector3Array([at,at+frame*Vector3(-0.013,-0.075,0)]),eye,width,0.15,water)
				elif i%3==0:
					_arc(at,center,eye,width*0.78,0.004,6)
		&"tide_barrier",&"storm_mantle",&"ball_lightning",&"waterspout",&"undertow",&"maelstrom":
			var ring := spell in [&"tide_barrier",&"storm_mantle"]
			var sphere := spell==&"ball_lightning"
			var tint := ICE if sphere or spell in [&"maelstrom",&"storm_mantle"] else water
			for strand in 3:
				var points := PackedVector3Array()
				for j in 23:
					var u := j/22.0
					var a := TAU*(u+t+strand/3.0)
					var r := 0.12
					var point := Vector3(cos(a),sin(a),0)*r
					if ring:
						point *= (0.72+strand*0.34)*power
					elif sphere:
						point = point.rotated(Vector3.UP,2.1*strand+t)
					else:
						var y := u if spell==&"waterspout" else 1.0-u
						point = Vector3(cos(a)*(0.06+y*0.11),y*0.32-0.15,sin(a)*0.09)
					points.append(center+frame*(point+Vector3.FORWARD*0.11))
				HitLook._strip(lines,points,eye,width,0.30,tint)
		_:
			for i in 6:
				var a := TAU*i/6.0+t
				var ray := Vector3(cos(a)*0.15,sin(a)*0.15,-0.16)
				if spell==&"skyspear":
					ray = Vector3(ray.x*0.22,ray.y*0.22,-0.53)
				elif spell==&"thunderbird_form":
					ray = Vector3(-i*0.062,0.32-i*0.024,-0.15)
				elif spell==&"hammerfall":
					ray.y -= 0.22
				_arc(center,center+frame*ray,eye,width*0.82,0.003,7)


func draw(left: Arm, grip: Node3D, eye: Vector3, lift: float, delta: float, motion = null) -> void:
	clock += delta
	var charging := left.visible and lift > 0.18
	var casting: bool = motion!=null and left.visible and motion.palm_power>0.01
	var residue := strong_hit and impact_age>0.0 and impact_age<0.36
	if not casting and not charging and remaining <= 0 and not residue and link_left<=0:
		flash.light_energy = 0.0
		if visible:
			hide()
			lines.clear_surfaces()
		return
	show()
	rng.seed = int(clock*20)
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var palm := palm_point(left)
	var crown := grip.to_global(Vector3.UP*0.72)
	var source := crown if motion!=null and motion.spell in motion.STAFF else palm
	if link_left>0:
		last_origin = source
		var bend := source.lerp(link_target,0.10)
		var width := 0.018*smoothstep(0,0.12,link_left)
		var scatter := 0.11 if link_color==Fx.LIGHTNING_COLOR else 0.025
		_arc(source,bend,eye,width*0.14,0.006,7,link_color)
		_arc(bend,link_target,eye,width,scatter,17,link_color)
		link_left = maxf(0,link_left-delta)
	if casting:
		_cast_effect(left,source,eye,motion.spell,motion.palm_time,motion.palm_power)
	if charging:
		for i in [0,2,4]:
			var digit := left.bones.get_bone_global_pose(left.digits[i*3+2])
			var tip := left.bones.to_global(digit.origin)
			_arc(tip,palm,eye,0.00053,0.0023,7)
	if remaining > 0:
		flash.global_position = target+impact_axis*0.58+Vector3.UP*0.18
		flash.light_energy = (4.2 if strong_hit else 1.8)*smoothstep(0,0.17,remaining)
		var start := crown if staff_hit else palm
		last_origin = start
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


func _arc(a: Vector3, b: Vector3, eye: Vector3, width: float, scatter: float, count: int, tint: Color = ICE) -> PackedVector3Array:
	var points := PackedVector3Array([a])
	for i in range(1,count):
		var jitter := Vector3(rng.randf()-0.5,rng.randf()-0.5,rng.randf()-0.5)
		points.append(a.lerp(b,float(i)/count)+jitter*scatter)
	points.append(b)
	HitLook._strip(lines,points,eye,width,0.55,tint)
	return points
