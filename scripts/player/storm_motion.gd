extends RefCounted
## FP6. A peripheral carry, sweeping Spark attacks, and an independent casting arm.
const Arm := preload("res://scripts/player/view_arm.gd")
const CARRY := Vector3(0.47,-0.35,-0.49)
const REST := Vector3(-48,-18,-8)
var lift := 0.0
var elapsed := 1.0
var thrust := 0.0
var side := -1
var gesture := 1.0
var ward := false
var focus: Array[StandardMaterial3D] = []
var sources: Array[StandardMaterial3D] = []


func bind_staff(tool: MeshInstance3D) -> void:
	# The world rig still picks which individual filaments are lit.
	for i in tool.mesh.get_surface_count():
		var source := tool.get_active_material(i) as StandardMaterial3D
		if source == null or not source.emission_enabled:
			continue
		var local := source.duplicate() as StandardMaterial3D
		tool.set_surface_override_material(i,local)
		sources.append(source)
		focus.append(local)


func release(id: StringName) -> void:
	if id == &"lightning_bolt":
		elapsed = 0.0
	else:
		gesture = 0.0
		ward = id in [&"rain_ward",&"tide_barrier",&"storm_mantle"]


func pose(grip: Node3D, left: Arm, combat: ClassCombat, swing: float, field: float, delta: float) -> void:
	var charging := combat.casting != null and combat.casting.id == &"lightning_bolt"
	var scale_xy := Vector3(field,field,1)
	if charging:
		var phase := 1.0-combat.cast_remaining/maxf(0.001,combat.cast_total)
		lift = 0.57*smoothstep(0,0.42,phase)+0.43*smoothstep(0.42,0.91,phase)
		elapsed = 1.0
	elif elapsed > 0.15:
		lift = move_toward(lift,0.0,delta*4.1)
	var at := CARRY
	var angle := REST
	var push := smoothstep(0,0.105,elapsed)*(1.0-smoothstep(0.14,0.66,elapsed))
	var draw := lift*(1.0-push)
	thrust = push
	if charging or draw+push > 0:
		var sweep := sin(draw*PI)*(1.0-push)
		at += Vector3(0.16,0.14,0.08)*draw+Vector3(-0.085,0.084,-0.06)*sweep
		angle += Vector3(-10,-21,-32)*draw+Vector3(-24,15,14)*sweep
		at += Vector3(-0.105,0.263,-0.30)*push
		angle += Vector3(-33,10,16)*push
	elif gesture > 0.65 and swing < 0.60:
		var wind := smoothstep(0,0.085,swing)*(1.0-smoothstep(0.085,0.19,swing))
		var cut := smoothstep(0.075,0.21,swing)*(1.0-smoothstep(0.245,0.59,swing))
		var follow := smoothstep(0.2,0.34,swing)*(1.0-smoothstep(0.34,0.6,swing))
		at += Vector3(0.15,0.07*side,0.03)*wind+Vector3(-0.15,0.25,-0.22)*cut
		at += Vector3(-0.13,-0.06*side,0.0)*follow
		angle += Vector3(-4,-16,-29)*wind+Vector3(-33+side*13,14,24)*cut
		angle += Vector3(-12*side,7,17)*follow
		thrust = cut
	grip.position = at*scale_xy
	grip.rotation_degrees = angle
	for i in focus.size():
		focus[i].albedo_color.a = sources[i].albedo_color.a
		focus[i].emission_energy_multiplier = 0.46+1.9*lift+1.3*thrust
	var palm := smoothstep(0,0.19,gesture)*(1.0-smoothstep(0.24,0.65,gesture))
	var gather := smoothstep(0.08,0.62,lift)*(1.0-smoothstep(0,0.23,elapsed) if not charging else 1.0)
	var amount := maxf(palm,gather)
	left.visible = amount > 0.01
	if left.visible:
		var hand := Vector3(-0.46,-0.5,-0.42)
		var reach := Vector3(-0.32,0.03,-0.51) if ward else Vector3(-0.16,-0.035,-0.73)
		hand = hand.lerp(Vector3(-0.29,-0.09,-0.54),gather).lerp(reach,palm)
		left.position = hand*scale_xy
		left.basis = Basis.from_euler(Vector3(-0.21,0.23-0.54*palm,0.54+0.38*amount))*Basis.from_scale(Vector3(-1,1,1))
		var inv := left.transform.affine_inverse()
		left.solve(inv*(Vector3(-0.54,-0.48,-0.18)*scale_xy),inv*Vector3(-0.3,-0.25,0),0.99-0.32*draw+0.19*palm)
	elapsed = minf(1.0,elapsed+delta)
	gesture = minf(1.0,gesture+delta)
