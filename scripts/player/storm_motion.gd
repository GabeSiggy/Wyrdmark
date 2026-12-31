extends RefCounted
## Shoulder carry, forward Spark attacks and an independent casting arm.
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
var spell: StringName = &""
var palm_power := 0.0
var palm_time := 0.0
# Release point, follow-through, wrist roll and finger opening. Camera metres.
# Lightning Bolt has its own charge and cancel path below.
const RELEASES := {
	&"drench": [Vector3(-0.17,0.01,-0.72),Vector3(-0.08,-0.12,0.03),0.32,1.10],
	&"brine_lance": [Vector3(-0.14,-0.06,-0.81),Vector3(-0.02,0.04,0.12),-0.08,0.81],
	&"tidal_surge": [Vector3(-0.35,-0.12,-0.59),Vector3(0.20,0.14,-0.14),0.65,1.15],
	&"downpour": [Vector3(-0.26,0.17,-0.56),Vector3(0.06,-0.20,0.0),0.15,1.08],
	&"breaker": [Vector3(-0.15,-0.03,-0.54),Vector3(-0.22,-0.14,0.0),0.95,1.17],
	&"undertow": [Vector3(-0.17,-0.02,-0.80),Vector3(-0.13,-0.09,0.30),0.79,1.0],
	&"waterspout": [Vector3(-0.23,-0.20,-0.64),Vector3(0.02,0.36,0.06),1.12,1.09],
	&"static_arc": [Vector3(-0.22,-0.04,-0.68),Vector3(0.07,0.10,0.04),-0.40,0.95],
	&"ball_lightning": [Vector3(-0.28,-0.12,-0.48),Vector3(0.10,0.12,-0.28),0.85,0.74],
	&"thunder_fist": [Vector3(-0.15,-0.06,-0.78),Vector3(-0.07,-0.05,0.18),-0.25,0.06],
	&"thunderclap": [Vector3(-0.13,0.04,-0.66),Vector3(-0.18,0.03,0.06),-0.48,1.21],
	&"rain_ward": [Vector3(-0.29,0.09,-0.55),Vector3(0.07,-0.03,0.04),0.10,1.14],
	&"tide_barrier": [Vector3(-0.22,-0.07,-0.48),Vector3(-0.04,0.17,-0.13),-0.51,1.12],
	&"fog_bank": [Vector3(-0.14,-0.13,-0.54),Vector3(-0.20,0.21,0.0),0.9,1.0],
	&"riptide": [Vector3(-0.24,-0.17,-0.62),Vector3(-0.22,-0.05,0.11),0.65,0.92],
	&"squall_step": [Vector3(-0.16,0.03,-0.55),Vector3(-0.24,-0.18,0.13),-0.42,0.52],
	&"skyspear": [Vector3(-0.16,0.02,-0.84),Vector3(-0.04,-0.08,0.09),-0.28,0.94],
	&"hammerfall": [Vector3(-0.21,0.19,-0.50),Vector3(0.05,-0.41,-0.21),0.04,0.08],
	&"call_the_thunderhead": [Vector3(-0.26,0.21,-0.66),Vector3(0.08,-0.24,0.12),0.42,1.20],
	&"storm_mantle": [Vector3(-0.37,0.02,-0.55),Vector3(0.19,-0.12,0.10),1.03,0.91],
	&"hanging_storm": [Vector3(-0.17,0.12,-0.72),Vector3(-0.09,-0.08,0.01),0.86,0.79],
	&"maelstrom": [Vector3(-0.34,-0.10,-0.56),Vector3(0.18,0.21,-0.05),1.22,1.07],
	&"thunderbird_form": [Vector3(-0.16,-0.10,-0.55),Vector3(-0.22,0.30,0.02),-0.33,1.19],
}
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
		gesture = 1.0
		elapsed = 0.0
	else:
		gesture = 0.0
		spell = id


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
		# Lift along the shoulder, then pitch forward without circling the sight.
		at += Vector3(0.04,0.19,0.08)*draw
		angle += Vector3(8,-7,-12)*draw
		at += Vector3(-0.045,0.263,-0.30)*push
		angle += Vector3(-33,4,2)*push
	elif spark_age < 0.60:
		# Spark is instant. Drive the grip first, then let the crown overtake it.
		var t := spark_age
		var cut := smoothstep(0,0.09,t)*(1.0-smoothstep(0.15,0.53,t))
		var tip := smoothstep(0.018,0.14,t)*(1.0-smoothstep(0.20,0.58,t))
		var recoil := smoothstep(0.12,0.23,t)*(1.0-smoothstep(0.23,0.54,t))
		at += Vector3(-0.035,0.20,-0.18)*cut+Vector3(0,-0.07,0.09)*recoil
		angle += Vector3(-27+side*6,1,1)*tip+Vector3(-6,0,0)*recoil
		if finisher:
			at += Vector3(0,0.08,-0.09)*cut
			angle += Vector3(-13,0,0)*tip
		thrust = cut
	grip.position = at*scale_xy
	grip.rotation_degrees = angle
	for i in focus.size():
		focus[i].albedo_color.a = sources[i].albedo_color.a
		focus[i].emission_energy_multiplier = 0.46+1.9*lift+1.3*thrust
	var fast := spell in [&"thunderclap",&"thunder_fist",&"static_arc",&"squall_step"]
	var t := minf(1.0,gesture/(0.46 if fast else 0.65))
	var palm := smoothstep(-0.025,0.23,t)*(1.0-smoothstep(0.54,1.0,t))
	var follow := smoothstep(0.23,0.57,t)
	palm_time = t
	palm_power = palm
	var gather := smoothstep(0.08,0.62,lift)*(1.0-smoothstep(0,0.23,elapsed) if not charging else 1.0)
	var bolt := 1.0-smoothstep(0.19,0.46,elapsed)
	var spark := 1.0-smoothstep(0.18,0.43,spark_age)
	var amount := maxf(maxf(palm,gather),maxf(bolt,spark))
	left.visible = amount > 0.01
	if left.visible:
		var hand := Vector3(-0.46,-0.5,-0.42)
		if gesture<0.12 and spell in [&"drench",&"brine_lance",&"static_arc",&"thunder_fist",&"thunderclap",&"skyspear",&"ball_lightning"]:
			# Instant spells need a visible source on the first damage frame.
			hand = Vector3(-0.36,-0.26,-0.53).lerp(hand,smoothstep(0.04,0.12,gesture))
		var profile: Array = RELEASES.get(spell,RELEASES[&"drench"])
		var reach: Vector3 = profile[0]+profile[1]*follow
		var spread := lerpf(0.99-0.32*draw,float(profile[3]),palm)
		if spell==&"undertow":
			spread *= 1.0-0.84*follow*palm
		elif spell==&"ball_lightning":
			spread += 0.40*follow*palm
		elif spell==&"maelstrom":
			reach += Vector3(0.08*cos(TAU*t),0.08*sin(TAU*t),0)
		hand = hand.lerp(Vector3(-0.29,-0.09,-0.54),gather).lerp(reach,palm)
		# Keep the palm extended until the lightning connection fades.
		if bolt>0:
			var drive := smoothstep(0,0.10,elapsed)
			hand = hand.lerp(Vector3(-0.29,-0.09,-0.54).lerp(Vector3(-0.17,-0.045,-0.78),drive),bolt)
			spread = lerpf(spread,0.76+0.42*drive,bolt)
		if spark>0:
			var flick := smoothstep(0,0.095,spark_age)
			var launch := Vector3(-0.19,-0.09+0.04*side,-0.80 if finisher else -0.69)
			hand = hand.lerp(Vector3(-0.36,-0.32,-0.52).lerp(launch,flick),spark)
			spread = lerpf(spread,0.82+0.32*flick,spark)
		left.position = hand*scale_xy
		var roll := 0.54+0.38*gather*(1.0-palm)+float(profile[2])*palm
		left.basis = Basis.from_euler(Vector3(-0.21,0.23-0.54*palm,roll))*Basis.from_scale(Vector3(-1,1,1))
		var inv := left.transform.affine_inverse()
		left.solve(inv*(Vector3(-0.54,-0.48,-0.18)*scale_xy),inv*Vector3(-0.3,-0.25,0),spread)
	elapsed = minf(1.0,elapsed+delta)
	spark_age = minf(1.0,spark_age+delta)
	gesture = minf(1.0,gesture+delta)
