class_name MorrighModel
extends RiggedBossModel
## Morrigh the Rune-Eater: a tall, starved hag in tattered robes who floats above the floor.
## Her skull face has a jaw that opens far too wide, her long arms end in claws, and stolen runes circle her.
## Tells (models spec V9, V10): for Devour she throws her arms wide, her jaw gapes and the
## room is dragged into her mouth (DevourVortex); she flicks a claw for Rune-Hex.

const SCENE := "res://assets/models/morrigh.glb"
const SIZE := 1.75
const GLOW := Color(0.85, 0.4, 1.0)
const ORBIT_SPEED := 0.8
const ORBIT_RADIUS := 1.5
const MAW_GLOW := 0.5
const SWAY: Array[Array] = [
	["robe_f1", "robe_f3", 2.0, 0.4, 1.0, 0.04, false],
	["robe_b1", "robe_b3", 2.0, 0.4, 1.0, 0.04, false],
	["robe_r1", "robe_r3", 2.0, 0.4, 1.0, 0.04, false],
	["robe_l1", "robe_l3", 2.0, 0.4, 1.0, 0.04, false],
	["hair_r1", "hair_r3", 1.6, 0.4, 1.4, 0.02, true],
	["hair_l1", "hair_l3", 1.6, 0.4, 1.4, 0.02, true],
]
const SOLID: Array[Array] = [["chest", 0.13, 0.36], ["spine", 0.11, 0.25]]

var orbit_speed: float = ORBIT_SPEED
var orbit_radius: float = ORBIT_RADIUS
var _orbit: Node3D
var _runes: Array[MeshInstance3D] = []
var _orbit_tween: Tween
var _vortex: DevourVortex = null


func build(robe: Color) -> MorrighModel:
	_move_clip = &"drift"
	_move_speed = 2.5
	_load(SCENE, SIZE, robe, {"Eyes": GLOW, "Maw": GLOW})
	_glow("Maw", MAW_GLOW, 0.0)
	top = 2.12 * SIZE
	_sway = Sway.add(skeleton, SWAY, SOLID)
	_bone_marker(&"mouth", "head", Vector3(0, 1.72, -0.20))
	# The stolen runes leave the skeleton and circle her. This node is not scaled with her body.
	_orbit = Node3D.new()
	add_child(_orbit)
	_orbit.scale = Vector3.ONE / SIZE
	_orbit.position.y = 2.3 / SIZE
	for i in 6:
		var rune := skeleton.find_child("rune_%d" % (i + 1), true, false) as MeshInstance3D
		rune.get_parent().remove_child(rune)
		rune.owner = null
		rune.skin = null
		rune.skeleton = NodePath()
		_orbit.add_child(rune)
		rune.scale = Vector3.ONE * 2.4
		_runes.append(rune)
	_place_runes()
	return self


## Devour (3s cast): arms flung wide, jaw gaping, the room pulled into her mouth.
func devour_inhale(seconds: float, room_radius: float) -> void:
	_sound("devour_inhale")
	_act(&"devour", seconds, true)
	_stop_vortex()
	var level := _level()
	if level != null:
		_vortex = DevourVortex.start(level, get_parent() as Node3D, markers[&"mouth"], room_radius, seconds)
	_circle(7.0, 0.4, seconds)
	_glow("Maw", 6.0, seconds)
	_glow("Eyes", 9.0, seconds)


## The jaw snaps shut on what she ate.
func devour_snap() -> void:
	_sound("slam")
	_act(&"snap", 0.0, false, 0.03)
	_calm()


## Throwing the eaten ability back: claws thrust at the target.
func spit_back() -> void:
	_act(&"spit")


func hex_flick() -> void:
	_act(&"hex")


func gorge() -> void:
	_act(&"gorge")


func melee_swing() -> void:
	if not _busy:
		hex_flick()


func cancel_tells() -> void:
	_stop_vortex()
	_calm()
	super.cancel_tells()


## The runes fall out of the air with her.
func fall_down() -> float:
	_circle(0.0, ORBIT_RADIUS, 1.5)
	if is_inside_tree():
		create_tween().tween_property(_orbit, "position:y", 0.1, 1.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_glow("Maw", 0.0, 1.5)
	return super.fall_down()


func _calm() -> void:
	_orbit.position.y = 2.3 / SIZE
	_circle(ORBIT_SPEED, ORBIT_RADIUS, 0.8)
	_glow("Maw", MAW_GLOW, 0.5)
	_glow("Eyes", EYE_GLOW, 0.5)


func _circle(speed: float, radius: float, seconds: float) -> void:
	if _orbit_tween != null and _orbit_tween.is_valid():
		_orbit_tween.kill()
	if not is_inside_tree():
		orbit_speed = speed
		orbit_radius = radius
		return
	_orbit_tween = create_tween().set_parallel(true)
	_orbit_tween.tween_property(self, "orbit_speed", speed, seconds)
	_orbit_tween.tween_property(self, "orbit_radius", radius, seconds)


func _stop_vortex() -> void:
	if _vortex != null and is_instance_valid(_vortex):
		_vortex.stop()
	_vortex = null


func _process(delta: float) -> void:
	super._process(delta)
	_orbit.rotation.y += orbit_speed * delta
	_place_runes()


func _place_runes() -> void:
	for i in _runes.size():
		var a := TAU * i / _runes.size()
		_runes[i].position = Vector3(sin(a) * orbit_radius, sin(i * 1.7) * 0.25, cos(a) * orbit_radius)
		_runes[i].rotation.y = a


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"devour_inhale":
			devour_inhale(float(info.get("seconds", 3.0)), float(info.get("radius", 16.0)))
		&"devour_snap":
			devour_snap()
		&"spit_back":
			spit_back()
		&"hex_flick":
			hex_flick()
		&"gorge":
			gorge()
		_:
			return super.play_tell(id, info)
	return true
