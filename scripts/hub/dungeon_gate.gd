class_name DungeonGate
extends HubPortal
## A dungeon's own entrance in Hawmoor (hub-town H26 to H29). It has four looks, and each one adds
## something to the one before: Normal, then three steps up as the chosen Mark rises.

const LOOKS := 4
## How far the bell swings or the boat rocks in each look, in degrees.
const SWING: Array[float] = [0.35, 1.3, 2.8, 5.0]
const BOB_SPEED := 0.9
const CALM: Dictionary = {&"salt_court": Color(1.0, 0.68, 0.34), &"wispmire": Color(1.0, 0.72, 0.36)}
const HARD: Dictionary = {&"salt_court": Color(1.0, 0.2, 0.12), &"wispmire": Color(0.45, 1.0, 0.4)}

## &"salt_court" or &"wispmire".
var dungeon_id: StringName = &"salt_court"
## The name without the difficulty.
var place: String = ""
## False while a dungeon has no Marks yet: it then always shows its normal look.
var has_marks: bool = true
var look: int = 0

var _extras: Array[Node3D] = []
var _swinging: Node3D
var _lamp: OmniLight3D
var _glow: StandardMaterial3D
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"dungeon_gates")
	super._ready()
	use_radius = 5.0
	show_mark(Game.shown_mark())


## Portal calls this to build what stands here.
func _build_arch() -> void:
	if dungeon_id == &"wispmire":
		_build_ferry()
	else:
		_build_bell()


func _label_height() -> float:
	return 4.6 if dungeon_id == &"wispmire" else 9.6


func _build_bell() -> void:
	var s := Sculpt.new(301)
	GateProps.bell_gate(s)
	s.commit(self, 0.5)
	_swinging = Node3D.new()
	add_child(_swinging)
	_swinging.position = GateProps.BELL_TOP
	_swinging.add_child(GateProps.bell())
	var stairs := GateProps.STAIRS
	_glow_pane(Vector2(2.0, 2.4), Vector3(0, -2.0, stairs.position.y - 0.72))
	_lamp = Scenery.lamp(self, Vector3(0, -1.2, stairs.position.y + 1.2), CALM[dungeon_id], 4.0, 7.9)
	Scenery.lamp(self, Vector3(0, 2.6, 3.2), Color(0.6, 0.8, 1.0), 0.8, 7.0, 0.0)
	Scenery.drips(self, Vector3(0, 2.4, 0.3), Vector3(3.0, 0.2, 1.4), 10)
	Scenery.mist(self, Vector3(0, 0.0, 0), Vector3(3.0, 0.4, 5.0), 5, Color(0.6, 0.75, 0.8, 0.09), Vector2(1.5, 3))
	for i in range(1, LOOKS):
		s = Sculpt.new(310 + i)
		GateProps.bell_extra(s, i)
		_extras.append(s.commit(self, 0.4))
	# Nobody falls down the steps: the way stops at the first one.
	Scenery.block(self, Vector3(4.6, 3.0, stairs.size.y + 1.0), Vector3(0, 1.5, stairs.get_center().y - 0.6))
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(2.4, 7.0, 2.6), Vector3(side * 3.4, 3.5, -0.6))


func _build_ferry() -> void:
	var s := Sculpt.new(302)
	GateProps.ferry_gate(s)
	s.commit(self, 0.3)
	_swinging = Node3D.new()
	add_child(_swinging)
	_swinging.position = GateProps.BOAT
	_swinging.rotation_degrees.y = GateProps.BOAT_TURN
	var hull := Node3D.new()
	_swinging.add_child(hull)
	s = Sculpt.new(303)
	GateProps.ferry_boat(s)
	s.commit(hull, 0.3)
	for i in range(1, LOOKS):
		s = Sculpt.new(320 + i)
		GateProps.ferry_extra(s, i)
		_extras.append(s.commit(hull, 0.2))
	_swinging = hull
	var pond := GateProps.POND
	Scenery.sea(self, Vector3(pond.get_center().x, -0.12, pond.get_center().y), pond.size + Vector2(1.6, 1.6), Color(0.02, 0.035, 0.035), Color(0.05, 0.075, 0.06), false)
	var lamp_at := GateProps.BOAT + Vector3(0.4, 2.9, 5.0).rotated(Vector3.UP, deg_to_rad(GateProps.BOAT_TURN))
	_lamp = Scenery.lamp(self, lamp_at, CALM[dungeon_id], 2.6, 7.8)
	Scenery.mist(self, Vector3(0, 0.3, -1.0), Vector3(9, 0.4, 11), 10, Color(0.62, 0.74, 0.72, 0.1), Vector2(2.5, 4.5))
	# The water stops you everywhere but on the boards, and the boards stop at the boat.
	var walk_end := pond.end.y + 0.3 - GateProps.BOARDWALK
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(pond.size.x * 0.5 - 1.3, 3.0, pond.end.y - walk_end), Vector3(side * (pond.size.x * 0.25 + 0.65), 1.5, (pond.end.y + walk_end) * 0.5))
	Scenery.block(self, Vector3(pond.size.x, 3.0, walk_end - pond.position.y), Vector3(pond.get_center().x, 1.5, (walk_end + pond.position.y) * 0.5))


## A soft pane of light at the end of the way in.
func _glow_pane(size: Vector2, at: Vector3) -> void:
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var round_fade := GradientTexture2D.new()
	round_fade.gradient = fade
	round_fade.fill = GradientTexture2D.FILL_RADIAL
	round_fade.fill_from = Vector2(0.5, 0.75)
	round_fade.fill_to = Vector2(0.5, 0.05)
	_glow.albedo_texture = round_fade
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	pane.mesh = quad
	pane.material_override = _glow
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	pane.position = at


## Show the entrance for a run at this Mark (0 is Normal).
func show_mark(p_mark: int) -> void:
	look = Game.ladder.gate_look(p_mark) if has_marks else 0
	for i in _extras.size():
		_extras[i].visible = look > i
	var c := (CALM[dungeon_id] as Color).lerp(HARD[dungeon_id], look / float(LOOKS - 1))
	_lamp.light_color = c
	if _glow != null:
		_glow.albedo_color = c.darkened(0.25)
	if has_marks:
		set_title("%s (%s)" % [place, MarkLadder.title(p_mark)])


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta * BOB_SPEED
	var far := SWING[look]
	if dungeon_id == &"wispmire":
		_swinging.rotation_degrees = Vector3(sin(_clock * 0.8) * far * 0.35, 0, sin(_clock) * far * 0.8 + 0.6)
		_swinging.position.y = sin(_clock * 0.7) * 0.03 * (1.0 + look)
	else:
		_swinging.rotation_degrees = Vector3(sin(_clock * 1.3) * far, 0, sin(_clock * 0.9) * far * 0.3)
