class_name SluiceHalf
extends Node3D
## One half of Senan's hall (salt-court NB10 to NB14): its water, foul air, iron teeth, wheel and
## pressure plate. It only holds and shows them. Senan's script decides what they do, on the machine
## that runs the fight, and friends copy it.

const WIDE := 20.0
const LONG := 36.0
const IRON := Color(0.24, 0.2, 0.18)
const RUST := Color(0.42, 0.25, 0.16)
const FOUL := Color(0.45, 0.62, 0.2)

## -1 = west of the grate, 1 = east of it.
var side: float = 1.0
var water: WaterZone
var is_wet: bool = false
## Seconds of foul air gathered, and how many are still safe.
var air: float = 0.0
var air_safe: float = 30.0
## The wheel: 0 to 1, and how long until it can turn again.
var turned: float = 0.0
var locked: float = 0.0
## The plate: seconds until it comes back up.
var plate_down: float = 0.0
const HAZE_LAYERS := 5
var _haze: Node3D
var _haze_mat: StandardMaterial3D
var _teeth: Node3D
var _wheel: Node3D
var _stone: Node3D
var _was_down: bool = false
var _slip: float = 0.0


func build(kit: LayoutKit) -> void:
	position = Vector3(side * 12.0, 0, 0)
	water = WaterZone.place(self, Vector3.ZERO, Vector3(WIDE, 0, LONG), -0.6)
	water.depth = 3.0
	water.foam = 0.4
	_haze = Node3D.new()
	_haze_mat = Fx._material(FOUL, true, 0.0)
	_haze_mat.proximity_fade_enabled = true
	_haze_mat.proximity_fade_distance = 1.5
	# Boxes in boxes, so the cloud thins out towards its edge instead of ending in a wall.
	for i in HAZE_LAYERS:
		var layer := MeshInstance3D.new()
		layer.mesh = CharacterModel.box(Vector3(WIDE - 0.4 - i * 1.6, 3.6 - i * 0.6, LONG - 0.4 - i * 1.6))
		layer.material_override = _haze_mat
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.position.y = 1.85 - i * 0.3
		_haze.add_child(layer)
	add_child(_haze)
	_build_teeth()
	_build_wheel()
	_build_plate(kit)


func wheel_place() -> Vector3:
	return to_global(Vector3(side * 8.4, 0, -11.0))


func plate_place() -> Vector3:
	return to_global(Vector3(side * 5.0, 0, 4.5))


func holds(place: Vector3) -> bool:
	var at := to_local(place)
	return absf(at.x) <= WIDE * 0.5 and absf(at.z) <= LONG * 0.5 and at.y > -2.0 and at.y < 6.0


## Spikes along the grate: they rise first, so you see which half is about to fill.
func _build_teeth() -> void:
	_teeth = Node3D.new()
	add_child(_teeth)
	_teeth.position = Vector3(-side * 9.8, -1.6, 0)
	ArtSlot.prop(_teeth, "sluice_teeth", _rough_teeth)


func _rough_teeth() -> void:
	var s := Sculpt.new(21)
	for i in 36:
		s.cyl(0.13, 0.02, 1.5, Vector3(0, 0, -17.5 + i), IRON.lightened(0.08), 5)
	s.box(Vector3(0.24, 0.16, LONG), Vector3(0, 0.12, 0), IRON)
	s.commit(_teeth)


func _build_wheel() -> void:
	var s := Sculpt.new(22)
	s.box(Vector3(0.8, 3.2, 1.4), Vector3(side * 9.5, 1.6, -11.0), LayoutKit.STONE.darkened(0.2))
	s.commit(self)
	_wheel = Node3D.new()
	add_child(_wheel)
	_wheel.position = Vector3(side * 8.9, 2.0, -11.0)
	ArtSlot.prop(_wheel, "sluice_wheel", _rough_wheel)


func _rough_wheel() -> void:
	var w := Sculpt.new(23)
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		w.tube([Vector3(0, cos(a), sin(a)) * 1.35, Vector3(0, cos(b), sin(b)) * 1.35], 0.11, 0.11, RUST, 6)
	for i in 6:
		var a := TAU * i / 6.0
		w.tube([Vector3.ZERO, Vector3(0, cos(a), sin(a)) * 1.65], 0.09, 0.07, RUST, 6)
	w.ball(Vector3.ONE * 0.28, Vector3.ZERO, IRON)
	w.commit(_wheel)


## One worn flagstone a little lower than the rest, with water in its edges and a chain in a groove.
func _build_plate(kit: LayoutKit) -> void:
	_stone = Node3D.new()
	add_child(_stone)
	_stone.position = Vector3(side * 5.0, 0.02, 4.5)
	ArtSlot.prop(_stone, "sluice_plate", func() -> void:
		var s := Sculpt.new(24)
		s.box(Vector3(1.9, 0.08, 1.9), Vector3.ZERO, Color(LayoutKit.PAVE.darkened(0.14), 1.0), Vector3(0, 3, 0), Vector2(0.95, 0.95))
		s.commit(_stone))
	var g := Sculpt.new(25)
	for i in 28:
		var at := Vector3(side * lerpf(5.0, 8.7, i / 27.0), 0.03, lerpf(3.4, -10.4, i / 27.0))
		g.box(Vector3(0.09, 0.05, 0.34), at, IRON, Vector3(0, -side * 15.0, 0))
	g.commit(self)
	kit.s.box(Vector3(2.15, 0.02, 2.15), Vector3(side * 17.0, 0.012, 4.5), Color(0.05, 0.1, 0.12))


## A push without the plate: a hand's width, a clank, and it slips back.
func slip() -> void:
	if _slip <= 0.0:
		_slip = 1.1
		Fx.sound(get_parent(), "hit_stone", wheel_place(), -10.0)


func _process(delta: float) -> void:
	var full := clampf(air / maxf(air_safe, 1.0), 0.0, 1.6)
	_haze.visible = full > 0.15 and not is_wet
	_haze_mat.albedo_color.a = 0.13 / HAZE_LAYERS * 1.6 * clampf(full, 0.0, 1.6)
	_teeth.position.y = move_toward(_teeth.position.y, 0.0 if is_wet else -1.6, 1.7 * delta)
	_slip = maxf(_slip - delta, 0.0)
	var jerk := sin(clampf((1.1 - _slip) / 0.5, 0.0, 1.0) * PI) * 0.12 if _slip > 0.0 else 0.0
	_wheel.rotation.x = side * (turned * PI * 1.5 + jerk)
	var down := plate_down > 0.0
	if down != _was_down:
		_was_down = down
		if down:
			Fx.sound(get_parent(), "hit_stone", plate_place(), -6.0)
			_slip = maxf(_slip, 0.7)
	_stone.position.y = move_toward(_stone.position.y, -0.035 if down else 0.02, 0.3 * delta)


func state() -> Array:
	return [is_wet, snappedf(air, 0.5), snappedf(turned, 0.05), plate_down > 0.0]


func copy(what: Array) -> void:
	is_wet = what[0]
	air = what[1]
	turned = what[2]
	plate_down = 0.2 if what[3] else 0.0
