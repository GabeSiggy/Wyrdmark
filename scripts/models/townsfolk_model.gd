class_name TownsfolkModel
extends HumanoidModel
## Stand-in for the drowned townsfolk of the Salt Court, until their real models come. What matters in a
## fight reads from far away: eyes and lantern are blue while they are calm, orange once they turn on you.

const CALM := Color(0.35, 0.75, 1.0)
const TURNED := Color(1.0, 0.45, 0.08)
const CLOTHS: Array[Color] = [Color(0.34, 0.4, 0.44), Color(0.4, 0.34, 0.27), Color(0.29, 0.37, 0.33), Color(0.42, 0.31, 0.32), Color(0.33, 0.33, 0.42)]

var _glow: StandardMaterial3D
var _ring: MeshInstance3D
var _down: bool = false


func build(d: EnemyData, look: int) -> TownsfolkModel:
	body_material = CharacterModel.mat(CLOTHS[look % CLOTHS.size()])
	_humanoid(SEA_SKIN, 0.85 + 0.05 * (look % 4), look % 2 == 0)
	if look % 3 == 0:
		_hood(body_material.albedo_color.darkened(0.35))
	elif look % 3 == 1:
		_long_hair(Color(0.2, 0.22, 0.2))
	else:
		_beard(Color(0.25, 0.27, 0.25))
	_glow = CharacterModel.mat(CALM, 5.0)
	for side: float in [-1.0, 1.0]:
		part(joints[&"head"], CharacterModel.ball(0.035), Vector3(0.065 * side, 0.07, -0.155), _glow)
	part(joints[&"hand_l"], CharacterModel.ball(0.09), Vector3(0, -0.18, 0), _glow)
	_ring = part(null, CharacterModel.ring(0.62, 0.7), Vector3(0, 0.05, 0), _glow)
	_ring.visible = false
	scale = Vector3.ONE * (d.body_height / 2.0) * (0.94 + 0.03 * (look % 5))
	return self


func show_turned(on: bool) -> void:
	if _ring.visible == on:
		return
	_ring.visible = on
	var c := TURNED if on else CALM
	_glow.albedo_color = c
	_glow.emission = c


## On their knees, out of the fight for a while.
func show_down(on: bool) -> void:
	if _down == on:
		return
	_down = on
	position.y = -0.5 if on else 0.0
	if on:
		pose(&"down", {&"leg_l": Vector3(-80, 0, 0), &"leg_r": Vector3(-80, 0, 0), &"torso": Vector3(-28, 0, 0), &"head": Vector3(-25, 0, 0)}, 0.35)
	else:
		relax(0.6)
