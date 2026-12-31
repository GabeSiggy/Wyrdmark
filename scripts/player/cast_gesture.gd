extends RefCounted
## FP13. Add small, grip-space accents to the authored base pose before arm IK.
enum Move { NONE, WARD, PLANT, DRAW, SWEEP, THROW, BRACE }
var motion := Move.NONE
var elapsed := 1.0
var load_amount := 0.0
var released := false
var paired := false


func classify(a: AbilityData) -> Move:
	if a.slot_kind == "passive" or a.id in [&"lightning_bolt",&"drench"] or (paired and a.id == &"powder_run"):
		return Move.NONE
	if a.id in [&"weigh_anchor",&"barrow_chains",&"long_shackle",&"undertow",&"rootbind",&"cut_the_thread",&"wights_grasp"]:
		return Move.DRAW
	if a.slot_kind == "movement":
		return Move.BRACE
	if a.slot_kind == "guard" or a.targeting == AbilityData.Targeting.SELF:
		return Move.WARD
	if a.targeting == AbilityData.Targeting.GROUND:
		return Move.PLANT
	if a.targeting == AbilityData.Targeting.AIMED_CONE or a.range_style == "melee":
		return Move.SWEEP
	return Move.THROW


func reset() -> void:
	motion = Move.NONE
	load_amount = 0.0
	elapsed = 1.0
	released = false


func release(a: AbilityData) -> void:
	motion = classify(a)
	if motion == Move.NONE:
		reset()
		return
	elapsed = 0.0
	released = true


func pose(grip: Node3D, combat: ClassCombat, field: float, delta: float) -> void:
	if combat.casting != null:
		motion = classify(combat.casting)
		released = false
		var phase := 1.0-combat.cast_remaining/maxf(combat.cast_total,0.001)
		load_amount = smoothstep(0.0,0.88,phase)
	else:
		load_amount = move_toward(load_amount,0.0,delta*6.0)
	if motion == Move.NONE:
		return
	var duration := 0.65 if motion in [Move.PLANT,Move.SWEEP] else 0.49
	elapsed += delta
	var t := elapsed/duration
	var stroke := 0.0
	var follow := 0.0
	if released:
		stroke = smoothstep(0,0.21,t)*(1.0-smoothstep(0.26,0.89,t))
		follow = smoothstep(0.2,0.46,t)*(1.0-smoothstep(0.46,1.0,t))
	if load_amount == 0 and t >= 1.0:
		reset()
		return
	var shift := Vector3(0.03,0.055,0.04)*load_amount
	var turn := Vector3(7,-5,-8)*load_amount
	match motion:
		Move.WARD:
			shift += Vector3(-0.064,0.074,0.022)*stroke
			turn += Vector3(12,5,19)*stroke
		Move.PLANT:
			shift += Vector3(-0.038,-0.104,-0.105)*stroke
			turn += Vector3(-17,0,8)*stroke
		Move.DRAW:
			shift += Vector3(-0.07,0.031,-0.117)*stroke+Vector3(0.04,0.055,0.084)*follow
			turn += Vector3(-14,8,0)*stroke+Vector3(12,0,-13)*follow
		Move.SWEEP:
			shift += Vector3(-0.143,0.026,-0.062)*stroke
			turn += Vector3(-9,15,24)*stroke
		Move.THROW:
			shift += Vector3(-0.044,0.04,-0.137)*stroke
			turn += Vector3(-16,5,6)*stroke
		Move.BRACE:
			shift += Vector3(0.02,-0.069,0.033)*stroke
			turn += Vector3(-6,0,-17)*stroke
	grip.position += shift*Vector3(field,field,1)
	grip.rotation_degrees += turn+Vector3(3,-3,-4)*follow
