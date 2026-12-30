extends RefCounted
## FP6. A peripheral carry, sweeping Spark attacks, and an independent casting arm.
const Arm := preload("res://scripts/player/view_arm.gd")
const CARRY := Vector3(0.47,-0.35,-0.49)
const REST := Vector3(-48,-18,-8)
var lift := 0.0
var elapsed := 1.0
var thrust := 0.0
var side := -1
var spark_age := 1.0
var finisher := false
var release_lead := 0.0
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


func spark(heavy: bool) -> void:
	side *= -1
	spark_age = 0.0
	finisher = heavy


func release(id: StringName) -> void:
	spark_age = 1.0
	if id == &"lightning_bolt":
		elapsed = 0.0
	else:
		gesture = 0.0
		ward = id in [&"rain_ward",&"tide_barrier",&"storm_mantle"]


func pose(grip: Node3D, left: Arm, combat: ClassCombat, field: float, delta: float) -> void:
	var charging := combat.casting != null and combat.casting.id == &"lightning_bolt"
	var scale_xy := Vector3(field,field,1)
	if charging:
		spark_age = 1.0
		# Begin bringing the crown back into view before the damage event.
		release_lead = 0.78*(1.0-smoothstep(0.0,0.18,combat.cast_remaining))
		var phase := 1.0-combat.cast_remaining/maxf(0.001,combat.cast_total)
		lift = 0.57*smoothstep(0,0.42,phase)+0.43*smoothstep(0.42,0.91,phase)
		elapsed = 1.0
	elif elapsed > 0.15:
		lift = move_toward(lift,0.0,delta*4.1)
		release_lead = move_toward(release_lead,0.0,delta*6.0)
	var at := CARRY
	var angle := REST
	var push := lerpf(release_lead,1.0,smoothstep(0,0.085,elapsed))*(1.0-smoothstep(0.14,0.66,elapsed))
	if charging or elapsed>=1.0:
		push = release_lead
	var draw := lift*(1.0-push)
	thrust = push
	if charging or draw+push > 0:
		var sweep := sin(draw*PI)*(1.0-push)
		at += Vector3(0.16,0.14,0.08)*draw+Vector3(-0.085,0.084,-0.06)*sweep
		angle += Vector3(-10,-21,-32)*draw+Vector3(-24,15,14)*sweep
		at += Vector3(-0.105,0.263,-0.30)*push
		angle += Vector3(-33,10,16)*push
	elif spark_age < 0.60:
		# Spark is instant. Drive the grip first, then let the crown overtake it.
		var t := spark_age
		var cut := smoothstep(0,0.09,t)*(1.0-smoothstep(0.15,0.53,t))
		var tip := smoothstep(0.018,0.14,t)*(1.0-smoothstep(0.20,0.58,t))
		var recoil := smoothstep(0.12,0.23,t)*(1.0-smoothstep(0.23,0.54,t))
		at += Vector3(-0.14,0.20,-0.18)*cut+Vector3(-0.04,-0.07,0.09)*recoil
		angle += Vector3(-27+side*9,12,19)*tip+Vector3(-6,side*8,4)*recoil
		if finisher:
			at += Vector3(-0.05,0.08,-0.09)*cut
			angle += Vector3(-13,6,3)*tip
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
	spark_age = minf(1.0,spark_age+delta)
	gesture = minf(1.0,gesture+delta)
