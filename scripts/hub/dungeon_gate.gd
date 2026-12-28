class_name DungeonGate
extends HubPortal
## A dungeon's own entrance in Hawmoor (hub-town H26 to H29). It has four looks, and each one adds
## something to the one before: Normal, then three steps up as the chosen Mark rises. It shows the
## finished model (GateArt) once there is one, and plain stand-ins (GateProps) until then.

const LOOKS := 4
## A lamp in a finished model. The reach is just under where lamps start to cast shadows, because the
## town already has its eight.
const LAMP_ENERGY := 3.0
const LAMP_REACH := 7.8
const BOB_SPEED := 0.9
const CALM: Dictionary = {&"salt_court": Color(1.0, 0.68, 0.34), &"wispmire": Color(1.0, 0.72, 0.36)}
const HARD: Dictionary = {&"salt_court": Color(1.0, 0.2, 0.12), &"wispmire": Color(1.0, 0.13, 0.06)}

## &"salt_court" or &"wispmire".
var dungeon_id: StringName = &"salt_court"
## The name without the difficulty.
var place: String = ""
## False while a dungeon has no Marks yet: it then always shows its normal look.
var has_marks: bool = true
var look: int = 0

var sizes: GateSizes
## The finished model, or null while the stand-ins are there.
var art: GateArt

var _extras: Array[Node3D] = []
var _swinging: Node3D
var _lamps: Array[OmniLight3D] = []
var _glow: StandardMaterial3D
var _clock: float = 0.0


func _ready() -> void:
	add_to_group(&"dungeon_gates")
	super._ready()
	use_radius = 5.0
	show_mark(Game.shown_mark())


## Portal calls this to build what stands here.
func _build_arch() -> void:
	sizes = GateSizes.of(dungeon_id)
	art = GateArt.open(dungeon_id, LOOKS - 1)
	if art != null:
		add_child(art)
		for spot in art.light_spots:
			_lamps.append(Scenery.lamp(spot, Vector3.ZERO, CALM[dungeon_id], LAMP_ENERGY, LAMP_REACH))
	if dungeon_id == &"wispmire":
		if art == null:
			_stand_in_ferry()
		_around_ferry()
	else:
		if art == null:
			_stand_in_bell()
		_around_bell()


func _label_height() -> float:
	return sizes.label_height


func _stand_in_bell() -> void:
	var s := Sculpt.new(301)
	GateProps.bell_gate(s)
	s.commit(self, 0.5)
	_swinging = Node3D.new()
	add_child(_swinging)
	_swinging.position = GateProps.BELL_TOP
	_swinging.add_child(GateProps.bell())
	for i in range(1, LOOKS):
		s = Sculpt.new(310 + i)
		GateProps.bell_extra(s, i)
		_extras.append(s.commit(self, 0.4))


## Light, water and what stops you. The same for the stand-in and the finished bell.
func _around_bell() -> void:
	var stairs := sizes.way_in
	var middle := stairs.get_center().x
	var foot := stairs.position.y
	_glow_pane(Vector2(stairs.size.x - 1.0, 2.4), Vector3(middle, 1.0 - sizes.depth, foot - 0.72))
	if _lamps.is_empty():
		_lamps.append(Scenery.lamp(self, Vector3(middle, 1.8 - sizes.depth, foot + 1.2), CALM[dungeon_id], 4.0, 7.9))
	Scenery.lamp(self, Vector3(middle, 2.6, stairs.end.y + 0.7), Color(0.6, 0.8, 1.0), 0.8, 7.0, 0.0)
	Scenery.drips(self, Vector3(middle, 2.4, 0.3), Vector3(stairs.size.x, 0.2, 1.4), 10)
	Scenery.mist(self, Vector3(middle, 0.0, 0), Vector3(stairs.size.x, 0.4, 5.0), 5, Color(0.6, 0.75, 0.8, 0.09), Vector2(1.5, 3))
	# Nobody falls down the steps: the way stops at the first one.
	Scenery.block(self, Vector3(stairs.size.x + 1.6, 3.0, stairs.size.y + 1.0), Vector3(middle, 1.5, stairs.get_center().y - 0.6))
	for box in sizes.solid:
		Scenery.block(self, box.size, box.get_center())


func _stand_in_ferry() -> void:
	var s := Sculpt.new(302)
	GateProps.ferry_gate(s)
	s.commit(self, 0.3)
	var berth := Node3D.new()
	add_child(berth)
	berth.position = GateProps.BOAT
	berth.rotation_degrees.y = GateProps.BOAT_TURN
	_swinging = Node3D.new()
	berth.add_child(_swinging)
	s = Sculpt.new(303)
	GateProps.ferry_boat(s)
	s.commit(_swinging, 0.3)
	for i in range(1, LOOKS):
		s = Sculpt.new(320 + i)
		GateProps.ferry_extra(s, i)
		_extras.append(s.commit(_swinging, 0.2))
	var lamp_at := GateProps.BOAT + Vector3(0.4, 2.9, 5.0).rotated(Vector3.UP, deg_to_rad(GateProps.BOAT_TURN))
	_lamps.append(Scenery.lamp(self, lamp_at, CALM[dungeon_id], 2.6, 7.8))


## Keep the square dry. Only the thin waterline gets sedges and wet rocks.
func _ferry_bank(pond: Rect2) -> void:
	var bank := Sculpt.new(917)
	var rng := RandomNumberGenerator.new()
	rng.seed = 553
	for i in 106:
		var a := TAU * (i + rng.randf_range(-0.32, 0.32)) / 106.0
		var rim := Vector2(cos(a), sin(a)) * pond.size * 0.5
		var p := pond.get_center() + rim * rng.randf_range(0.96, 1.05)
		if absf(p.x) < sizes.boards.x * 0.5 + 0.92 and p.y > 0.0:
			continue
		if p.y < pond.get_center().y and absf(p.x - pond.get_center().x) < 4.5:
			continue
		# Leave the hull ends room to rock.
		if p.y < -0.4 and p.y > -3.65:
			continue
		var at := Vector3(p.x, -0.16, p.y)
		var radius := rng.randf_range(0.17, 0.53)
		Props.rock(bank, at, radius, Color("635f4f"), 0.56)
		if sin(a * 7.0) > -0.38:
			Props.reeds(bank, at, rng.randf_range(0.45, 1.0), 7, 0.36, Color("838346"))
		if i % 3 == 0:
			Props.grass_tuft(bank, at + Vector3.UP * 0.1, 0.39, Color("5c6837"), 17)
	bank.commit(self, 0.72)


## Water, mist and what stops you. The same for the stand-in and the finished ferry.
func _around_ferry() -> void:
	var pond := sizes.way_in
	var middle := pond.get_center()
	if _lamps.is_empty():
		_lamps.append(Scenery.lamp(self, Vector3(middle.x, 2.6, middle.y), CALM[dungeon_id], 2.6, 7.8))
	var water := Scenery.sea(self, Vector3(middle.x, -0.12, middle.y - 29), pond.size + Vector2(52, 59.6), Color("091813"), Color("18352b"), false)
	var skin := water.material_override as ShaderMaterial
	skin.set_shader_parameter("ripple", 0.28)
	skin.set_shader_parameter("foam_amount", 0.0)
	skin.set_shader_parameter("max_alpha", 0.99)
	skin.set_shader_parameter("sky_reflection", 0.19)
	_ferry_bank(pond)
	Scenery.mist(self, Vector3(middle.x, 0.3, middle.y - 0.75), Vector3(pond.size.x - 1.0, 0.4, pond.size.y - 2.5), 10, Color(0.62, 0.74, 0.72, 0.1), Vector2(2.5, 4.5))
	# The water stops you everywhere but on the boards, and the boards stop at the boat.
	var walk_end := pond.end.y + 0.3 - sizes.boards.y
	var beside := (pond.size.x - sizes.boards.x) * 0.5
	for side: float in [-1.0, 1.0]:
		Scenery.block(self, Vector3(beside, 3.0, pond.end.y - walk_end), Vector3(middle.x + side * (sizes.boards.x + beside) * 0.5, 1.5, (pond.end.y + walk_end) * 0.5))
	Scenery.block(self, Vector3(pond.size.x, 3.0, walk_end - pond.position.y), Vector3(middle.x, 1.5, (walk_end + pond.position.y) * 0.5))
	for box in sizes.solid:
		Scenery.block(self, box.size, box.get_center())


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
	if art != null:
		art.show_look(look)
	for i in _extras.size():
		_extras[i].visible = look > i
	var c := (CALM[dungeon_id] as Color).lerp(HARD[dungeon_id], look / float(LOOKS - 1))
	for lamp in _lamps:
		lamp.light_color = c
	if _glow != null:
		_glow.albedo_color = c.darkened(0.25)
	if has_marks:
		set_title("%s (%s)" % [place, MarkLadder.title(p_mark)])


func _process(delta: float) -> void:
	super._process(delta)
	_clock += delta * BOB_SPEED
	var far := sizes.swing[look]
	var turn := Vector3(sin(_clock * 1.3) * far, 0, sin(_clock * 0.9) * far * 0.3)
	var lift := 0.0
	if dungeon_id == &"wispmire":
		turn = Vector3(sin(_clock * 0.8) * far * 0.35, 0, sin(_clock) * far * 0.8 + 0.6)
		lift = sin(_clock * 0.7) * 0.03 * (1.0 + look)
	if art != null:
		art.move(turn, lift, _clock)
		return
	_swinging.rotation_degrees = turn
	if dungeon_id == &"wispmire":
		_swinging.position.y = lift
