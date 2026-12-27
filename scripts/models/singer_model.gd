class_name SingerModel
extends CharacterModel
## Rough stand-ins for the three voices of the Nine, told apart by outline, movement and light (NB33).
## Low: wide and bent, deep blue from the chest. Middle: upright, one arm held out, warm gold from the
## hand. High: tall and thin with hair trailing up, cold white from the eyes.
## Tells: sing (seconds), hush. `scream` is how far the high voice has got into your head, 0 to 1.

const LIGHTS := {&"low": Color(0.12, 0.3, 1.0), &"middle": Color(1.0, 0.72, 0.25), &"high": Color(0.9, 0.97, 1.0)}

var voice: StringName = &"low"
var scream: float = 0.0
var _glow: StandardMaterial3D
var _eyes: Array[MeshInstance3D] = []
var _hair: Array[Node3D] = []
var _lift: float = 0.0
var _singing: float = 0.0


func build(coat: Color, p_voice: StringName, veiled: bool = false) -> SingerModel:
	voice = p_voice
	body_material = mat(coat)
	_glow = mat(LIGHTS[voice], 0.0 if veiled else 2.2)
	var cloth := mat(coat.darkened(0.35))
	match voice:
		&"low":
			_low(cloth)
		&"middle":
			_middle(cloth)
		_:
			_high(cloth)
	if veiled:
		part(null, rod(0.75, 0.2, 2.2), Vector3(0, 1.35, 0), see_through(Color(0.7, 0.75, 0.8), 0.45, 0.1))
	return self


func _low(cloth: Material) -> void:
	part(null, rod(1.15, 0.6, 1.3), Vector3(0, 0.65, 0), cloth)
	var torso := joint(&"torso", null, Vector3(0, 1.2, 0), Vector3(-26, 0, 0))
	part(torso, ball(0.75, 1.35), Vector3(0, 0.4, 0), body_material)
	part(torso, ball(0.3), Vector3(0, 0.45, -0.58), _glow)
	var head := joint(&"head", torso, Vector3(0, 1.05, -0.25), Vector3(22, 0, 0))
	part(head, ball(0.3, 0.66), Vector3(0, 0.12, 0), body_material)
	for i in 5:
		part(head, rod(0.03, 0.09, 1.2), Vector3(-0.28 + i * 0.14, -0.35, 0.18), cloth)
	for side: float in [-1.0, 1.0]:
		var arm := joint(&"arm_r" if side > 0.0 else &"arm_l", torso, Vector3(side * 0.72, 0.75, 0), Vector3(22, 0, side * 12.0))
		limb(arm, 1.25, 0.2, 0.15, body_material)
		part(arm, ball(0.24), Vector3(0, -1.3, 0), body_material)


func _middle(cloth: Material) -> void:
	_lift = 0.25
	part(null, rod(0.55, 0.24, 1.25), Vector3(0, 0.65, 0), cloth)
	var torso := joint(&"torso", null, Vector3(0, 1.2, 0))
	part(torso, rod(0.24, 0.3, 0.6), Vector3(0, 0.25, 0), body_material)
	var head := joint(&"head", torso, Vector3(0, 0.62, 0))
	part(head, ball(0.17, 0.4), Vector3(0, 0.16, 0), body_material)
	part(head, ball(0.24, 0.85), Vector3(0, -0.02, 0.13), cloth)
	var held := joint(&"arm_r", torso, Vector3(0.3, 0.48, 0), Vector3(84, 0, 10))
	limb(held, 0.8, 0.08, 0.06, body_material)
	part(held, ball(0.17), Vector3(0, -0.88, 0), _glow)
	var arm := joint(&"arm_l", torso, Vector3(-0.3, 0.48, 0), Vector3(0, 0, -10))
	limb(arm, 0.85, 0.08, 0.06, body_material)


func _high(cloth: Material) -> void:
	_lift = 1.15
	part(null, rod(0.05, 0.22, 1.5), Vector3(0, 0.7, 0), cloth)
	var torso := joint(&"torso", null, Vector3(0, 1.4, 0))
	part(torso, rod(0.18, 0.23, 0.85), Vector3(0, 0.4, 0), body_material)
	for side: float in [-1.0, 1.0]:
		var arm := joint(&"arm_r" if side > 0.0 else &"arm_l", torso, Vector3(side * 0.24, 0.75, 0), Vector3(0, 0, side * 14.0))
		limb(arm, 1.15, 0.06, 0.04, body_material)
	var head := joint(&"head", torso, Vector3(0, 0.95, 0))
	part(head, ball(0.2, 0.52), Vector3(0, 0.2, 0), body_material)
	for side: float in [-1.0, 1.0]:
		_eyes.append(part(head, ball(0.06), Vector3(side * 0.085, 0.24, -0.17), _glow))
	for i in 12:
		var strand := Node3D.new()
		head.add_child(strand)
		strand.position = Vector3(0, 0.32, 0.03)
		strand.rotation = Vector3(0, TAU * i / 12.0, 0)
		var lean := Node3D.new()
		strand.add_child(lean)
		part(lean, rod(0.045, 0.012, 1.1), Vector3(0, 0.55, 0), cloth)
		_hair.append(lean)


func _process(delta: float) -> void:
	super._process(delta)
	position.y = _lift + (sin(_time * 1.4) * 0.09 if _lift > 0.0 else 0.0)
	_singing = maxf(_singing - delta, 0.0)
	_glow.emission_energy_multiplier = lerpf(_glow.emission_energy_multiplier, 7.0 + sin(_time * 9.0) * 1.5 if _singing > 0.0 else 2.2, minf(1.0, 5.0 * delta))
	if voice != &"high":
		return
	for e in _eyes:
		e.scale = Vector3.ONE * lerpf(1.0, 3.2, scream)
	for i in _hair.size():
		# From trailing up to a flat ring round her head, as if she were under water.
		_hair[i].rotation.x = lerpf(0.25, 1.5, scream) + sin(_time * (1.5 + scream * 9.0) + i) * 0.12


func sing(seconds: float) -> void:
	_singing = seconds
	match voice:
		&"low":
			pose(&"sing", {&"torso": Vector3(20, 0, 0), &"arm_l": Vector3(20, 0, -40), &"arm_r": Vector3(20, 0, 40), &"head": Vector3(25, 0, 0)}, 0.8)
		&"middle":
			pose(&"sing", {&"arm_l": Vector3(84, 0, 0), &"head": Vector3(12, 0, 0)}, 0.8)
		_:
			pose(&"sing", {&"arm_l": Vector3(0, 0, -100), &"arm_r": Vector3(0, 0, 100), &"head": Vector3(14, 0, 0)}, 0.8)


func hush() -> void:
	_singing = 0.0
	relax(0.4)


func play_tell(id: StringName, info: Dictionary = {}) -> bool:
	match id:
		&"sing":
			sing(info["seconds"])
		&"hush":
			hush()
		_:
			return super.play_tell(id, info)
	return true
