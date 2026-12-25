class_name HrafnkelModel
extends RiggedBossModel
## Hrafnkel the Unwritten: the drowned first rune-carver, a ghostly jarl in mail and a sea-blue cloak,
## with a long white beard, a pale gold crown and his glowing Unwritten Blade.
## Tells (models spec V11): he raises the blade before Unwritten Blade, lifts a crackling hand
## to the sky for Stormbrand, points at you for Judgment of the Dead and raises both arms for Tidal Crown.

const SCENE := "res://assets/models/hrafnkel.glb"
const SIZE := 2.1
const CROWN_GLOW := 0.5
const BLADE_GLOW := 0.9
const SWAY: Array[Array] = [
	["cape_1", "cape_4", 2.4, 0.5, 2.8, 0.05, true],
	["beard", "beard_2", 2.6, 0.5, 1.4, 0.03, false],
]
const SOLID: Array[Array] = [["chest", 0.17, 0.42], ["hips", 0.18, 0.36], ["thigh_r", 0.12, 0.5], ["thigh_l", 0.12, 0.5],
	["shin_r", 0.10, 0.45], ["shin_l", 0.10, 0.45]]


func build(mail: Color) -> HrafnkelModel:
	_move_speed = 1.21 * SIZE
	_load(SCENE, SIZE, mail, {"Eyes": Color(0.55, 0.85, 1.0), "Crown": Color(0.95, 0.75, 0.3), "Blade": Color(0.5, 0.8, 1.0)}, "Mail")
	_glow("Crown", CROWN_GLOW, 0.0)
	_glow("Blade", BLADE_GLOW, 0.0)
	top = 2.1 * SIZE
	_sway = Sway.add(skeleton, SWAY, SOLID)
	_bone_marker(&"palm_l", "claw_l", skeleton.get_bone_global_rest(skeleton.find_bone("claw_l")).origin)
	return self


## Unwritten Blade wind-up: the sword goes back over his right shoulder, glowing brighter.
func windup_blade(seconds: float) -> void:
	_sound("boss_windup")
	_act(&"blade_windup", seconds, true)
	_glow("Blade", 6.0, seconds)


## The blade sweeps across in front of him.
func sweep_blade() -> void:
	_act(&"blade_sweep", 0.0, false, 0.02)
	_glow("Blade", BLADE_GLOW, 0.5)


## Stormbrand: left hand raised to the sky, crackling.
func call_storm() -> void:
	_sound("hit_lightning")
	_act(&"storm")
	# The bolt waits until the hand is up.
	get_tree().create_timer(0.3).timeout.connect(_strike_palm)


func _strike_palm() -> void:
	var parent := _level()
	if parent != null and current_pose == &"storm":
		var palm := marker_position(&"palm_l")
		Fx.lightning(parent, palm + Vector3(0, 0.3, 0), palm + Vector3(0, 9, 0), Fx.LIGHTNING_COLOR, 0.1)


## Judgment of the Dead: he points the blade at the judged.
func point_judgment() -> void:
	_act(&"judgment")


## Tidal Crown: both arms raised, the crown blazes until the wave breaks.
func raise_tide(seconds: float) -> void:
	_sound("boss_windup")
	_act(&"tide", seconds, true)
	_glow("Crown", 8.0, seconds)
	get_tree().create_timer(seconds).timeout.connect(_end_tide)


func _end_tide() -> void:
	if current_pose == &"tide":
		_act(&"tide_end", 0.0, false, 0.04)
		_glow("Crown", CROWN_GLOW, 0.5)


func cancel_tells() -> void:
	_glow("Blade", BLADE_GLOW, 0.2)
	_glow("Crown", CROWN_GLOW, 0.2)
	_glow("Eyes", EYE_GLOW, 0.2)
	super.cancel_tells()


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"windup_blade":
			windup_blade(float(info.get("seconds", 1.6)))
		&"sweep_blade":
			sweep_blade()
		&"call_storm":
			call_storm()
		&"point_judgment":
			point_judgment()
		&"raise_tide":
			raise_tide(float(info.get("seconds", 2.5)))
		_:
			return super.play_tell(id, info)
	return true
