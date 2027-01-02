extends RefCounted
## FP13. Add small, grip-space accents to the authored base pose before arm IK.
enum Move { NONE, WARD, PLANT, DRAW, SWEEP, THROW, BRACE }
var motion := Move.NONE
var elapsed := 1.0
var load_amount := 0.0
var released := false
var paired := false
const ORDERS := [&"all_hands", &"black_broadside", &"batten_down", &"hold_fast", &"weigh_anchor", &"salt_ration"]

const Arm := preload("res://scripts/player/view_arm.gd")
var spell: StringName
const SEER_HAND := [&"pebble_shot",&"seed_pebble",&"thorn_sling",&"stones_silence",&"grind",&"dust_scatter",&"rowan_ward",&"barkskin_ward",&"return_from_the_mound",&"grove_circle",&"willow_step"]
const WARDS := [&"rowan_ward",&"barkskin_ward",&"grove_circle",&"return_from_the_mound"]


func rallying() -> bool:
	return paired and spell in ORDERS and (released or load_amount>0.0)


func seer_pose(left: Arm, field: float) -> void:
	var t := elapsed
	var ward := spell in WARDS
	var scatter := spell == &"dust_scatter"
	var crush := spell == &"grind"
	var reach := 0.0
	if released and spell in SEER_HAND:
		reach = smoothstep(0,0.16 if ward else 0.10,t)*(1.0-smoothstep(0.20,0.48,t))
	var follow := smoothstep(0.09,0.25,t)*reach
	var hand := Vector3(-0.355,-0.24,-0.53)
	var roll := 0.63
	var spread := 0.45
	if ward:
		hand += Vector3(0.04,0.24,-0.06)*reach+Vector3(0.06,0,-0.08)*follow
		roll -= 0.67*reach
		spread += 0.68*reach
	elif crush:
		hand += Vector3(0.11,0.10,0.02)*reach
		roll += 0.94*follow
		spread -= 0.42*follow
	else:
		hand += Vector3(0.17,0.17,-0.25)*reach
		hand += Vector3(-0.28 if scatter else -0.055,-0.065,0.06)*follow
		roll += (0.96 if scatter else 0.52)*follow
		spread += 0.66*reach
	var scale_xy := Vector3(field,field,1)
	left.position = hand*scale_xy
	left.basis = Basis.from_euler(Vector3(-0.21,0.20-0.43*reach,roll))*Basis.from_scale(Vector3(-1,1,1))
	var inv := left.transform.affine_inverse()
	left.solve(inv*(Vector3(-0.54,-0.48,-0.18)*scale_xy),inv*Vector3(-0.3,-0.25,0),spread)


func classify(a: AbilityData) -> Move:
	if a.slot_kind == "passive" or a.id in [&"lightning_bolt",&"drench"] or (paired and a.id in AbilityData.PISTOL_SHOTS):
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
	spell = a.id
	motion = classify(a)
	if motion == Move.NONE:
		reset()
		return
	elapsed = 0.0
	released = true


func pose(grip: Node3D, combat: ClassCombat, field: float, delta: float) -> void:
	if combat.casting != null:
		spell = combat.casting.id
		motion = classify(combat.casting)
		released = false
		var phase := 1.0-combat.cast_remaining/maxf(combat.cast_total,0.001)
		load_amount = smoothstep(0.0,0.88,phase)
	else:
		load_amount = move_toward(load_amount,0.0,delta*6.0)
	if motion == Move.NONE:
		return
	var duration := 0.65 if motion in [Move.PLANT,Move.SWEEP] else 0.49
	if spell in [&"barrow_cleave",&"marrow_rend",&"leeching_strike",&"cairn_slam",&"headsmans_due",&"bonewhirl"]:
		duration = 0.85
	elapsed += delta
	if rallying():
		# Lead with the fist, let the point catch up, then hold the signal.
		var lift := maxf(load_amount, smoothstep(0.0,.29,elapsed)*(1.0-smoothstep(.47,.89,elapsed)) if released else 0.0)
		var turn_up := maxf(load_amount,smoothstep(.055,.33,elapsed)*(1.0-smoothstep(.53,.92,elapsed)) if released else 0.0)
		grip.position += Vector3(-.15*field,.575*field,-.073)*lift
		grip.rotation_degrees += Vector3(31,6,8)*turn_up
		if elapsed>=.92 and combat.casting==null:
			reset()
		return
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
	if spell in [&"press_gang",&"keelbreaker"]:
		shift = Vector3(-0.27,0.13,-0.19)*stroke+Vector3(-0.16,-0.06,0.04)*follow
		turn = Vector3(-28,14,17)*stroke+Vector3(-9,22,14)*follow
	elif spell in [&"hollow_bash",&"deathless_charge"]:
		shift = Vector3(-0.13,0.12,-0.30)*stroke+Vector3(0,0,0.10)*follow
		turn = Vector3(-18,6,34)*stroke
	elif spell in [&"bone_wall",&"shroud_of_the_barrow",&"grave_bargain"]:
		shift = Vector3(-0.08,0.13,0.03)*stroke
		turn = Vector3(8,0,46)*stroke
	elif spell in [&"barrow_chains",&"wights_grasp"]:
		shift += Vector3(0.15,0.085,0.17)*follow
		turn += Vector3(9,-8,-17)*follow
	elif spell in SEER_HAND:
		shift *= 0.16
		turn *= 0.16
	elif spell in [&"raise_ogham_stone",&"thornquake",&"cairn_burst",&"hawthorn_hedge"]:
		shift += Vector3(-0.06,-0.14,-0.08)*follow
		turn += Vector3(-18,0,6)*follow
	elif spell in [&"sacred_grove",&"walking_grove",&"gravel_storm",&"menhir_shot"]:
		shift += Vector3(-0.065,0.21,-0.04)*stroke
		turn += Vector3(9,0,3)*stroke
	grip.position += shift*Vector3(field,field,1)
	grip.rotation_degrees += turn+Vector3(3,-3,-4)*follow
