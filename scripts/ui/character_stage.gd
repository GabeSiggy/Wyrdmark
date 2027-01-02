class_name CharacterStage
extends Node3D
## The world behind the title, the select screen and the creation screen (title-screen spec T1, T4 to
## T7): VowLake with the picked hero on the threshold, other heroes waiting behind, and the camera that
## flies from the far end of the lake to them. Drag with the mouse, or hold Q / E, to turn the hero.

signal arrived
## A hero in the background was clicked.
signal companion_clicked(id: int)

## Camera stops along the flight: where it is, and what it looks at.
const FAR_AT := Vector3(-3.0, 5.2, 82.0)
const FAR_TO := Vector3(-36.0, 29.0, -190.0)
const MIDDLE_AT := Vector3(0.0, 1.5, 34.0)
const NEAR_AT := Vector3(-0.9, 1.35, 5.2)
const NEAR_TO := Vector3(-0.9, 1.03, 0.0)
const DOOR_AT := Vector3(0.9, 2.0, -12.0)
const FOV := 40.0
const FLIGHT_SECONDS := 5.2
const SLOW_BACK_SECONDS := 2.6
const ENTER_SECONDS := 2.1
const HERO_TURN := 200.0
## Where the others wait: x, z and how far each is turned from facing you. Nearest first.
const SPOTS: Array[Vector3] = [Vector3(2.25, -2.9, -14), Vector3(-2.15, -3.3, 16), Vector3(4.0, -4.7, -22), Vector3(-3.5, -5.6, 24)]

var lake: VowLake
var camera: Camera3D
var turntable: Node3D
var preview: ClassModel
## How far the camera has come: 0 at the title, 1 in front of the hero.
var travel: float = 1.0
var flying: bool = false

var _dragging: bool = false
var _drag_from := Vector2.ZERO
var _flight: Tween
var _flight_to: float = 1.0
var _enter: float = 0.0
var _time: float = 0.0
var _sway := Vector2.ZERO
var _class: StringName = &""
## Heroes by character number, and who waits where (spot -> number, 0 = nobody).
var _heroes: Dictionary[int, ClassModel] = {}
var _waiting: Array[int] = [0, 0, 0, 0]
var _circle: Node3D
var _circle_light: OmniLight3D
var _circle_glow: ShaderMaterial


func _ready() -> void:
	lake = VowLake.new()
	lake.gate_marks = VowLake.shader("vow_glow")
	add_child(lake)
	HawthornGate.build(self, lake.gate_marks)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.far = 900.0
	add_child(camera)
	camera.current = true
	turntable = Node3D.new()
	add_child(turntable)
	turntable.rotation_degrees.y = HERO_TURN
	_make_circle()
	lake.show_mood(StageMood.new(), 0.0)
	_glow(0.28)
	_place_camera(0.0)


# ------------------------------------------------------------ heroes

## The creation screen's hero: rebuilt on every change, with the class's mood when that changes.
func show_character(player_class: StringName, look: CharacterLook) -> void:
	if preview != null:
		preview.queue_free()
	preview = _build(player_class, look)
	turntable.add_child(preview)
	_set_class(player_class)


func _build(player_class: StringName, look: CharacterLook) -> ClassModel:
	return ClassModel.new().build(player_class, look.model_look(player_class, Game.base_class_look(player_class), Cosmetics.options, Cosmetics.catalog))


func _set_class(c: StringName) -> void:
	if c == _class:
		return
	var first := _class == &""
	_class = c
	var mood := StageMood.of(c)
	lake.show_mood(mood, 0.0 if first else 1.2)
	_circle_glow.set_shader_parameter("color", mood.accent)
	_circle_light.light_color = mood.accent
	if not first:
		step_forward()


## Puts a saved character on the threshold. Whoever stood there goes to wait behind.
func pick(c: Dictionary) -> void:
	var id: int = c["id"]
	var hero := _hero(c)
	if hero == preview:
		return
	var spot := _waiting.find(id)
	if spot >= 0:
		_waiting[spot] = 0
	if preview != null:
		var old: int = _heroes.find_key(preview)
		if spot < 0:
			# Somebody from further back. The last one in line makes room.
			spot = _waiting.find(0)
			if spot < 0:
				spot = SPOTS.size() - 1
				_send_away(_waiting[spot])
		_wait_at(old, spot)
	preview = hero
	_put(hero, turntable, Transform3D.IDENTITY)
	turntable.rotation_degrees.y = HERO_TURN
	var same: bool = _class == c["class"]
	_set_class(c["class"])
	if same:
		step_forward()


## The others step out of the dark one at a time, so the screen never waits for them (T5).
func gather(characters: Array[Dictionary], picked: int) -> void:
	for c in characters:
		if c["id"] == picked or c["id"] in _waiting:
			continue
		var spot := _waiting.find(0)
		if spot < 0:
			return
		_waiting[spot] = c["id"]
		await get_tree().create_timer(0.12).timeout
		# In the meantime they may have been picked or deleted.
		if not is_inside_tree() or _waiting[spot] != c["id"]:
			continue
		_hero(c)
		_wait_at(c["id"], spot)


## Forgets a deleted character.
func remove(id: int) -> void:
	_send_away(id)


func _send_away(id: int) -> void:
	var spot := _waiting.find(id)
	if spot >= 0:
		_waiting[spot] = 0
	if _heroes.has(id):
		if _heroes[id] == preview:
			preview = null
		_heroes[id].queue_free()
		_heroes.erase(id)


func _hero(c: Dictionary) -> ClassModel:
	if not _heroes.has(c["id"]):
		_heroes[c["id"]] = _build(c["class"], c["look"])
	return _heroes[c["id"]]


func _wait_at(id: int, spot: int) -> void:
	_waiting[spot] = id
	var s := SPOTS[spot]
	_put(_heroes[id], self, Transform3D(Basis(Vector3.UP, PI + deg_to_rad(s.z)), Vector3(s.x, HawthornGate._land_height(s.x, s.y) + 0.02, s.y)))


func _put(hero: ClassModel, parent: Node3D, place: Transform3D) -> void:
	var size := hero.scale
	if hero.get_parent() != null:
		hero.get_parent().remove_child(hero)
	parent.add_child(hero)
	hero.transform = place.scaled_local(size)


# ------------------------------------------------------------ the circle under their feet

## Twelve vow marks in a ring on the slabs. Dark until a hero steps forward.
func _make_circle() -> void:
	_circle = Node3D.new()
	add_child(_circle)
	_circle_glow = VowLake.shader("vow_glow")
	var flat := Sculpt.new(71)
	flat.layer = Sculpt.Layer.GLOW
	for i in 12:
		var a := TAU * i / 12.0
		for stroke: Array in VowMarks.all[i]:
			var p := Vector2(stroke[0], stroke[1]) * 0.2 + Vector2(0, 0.80)
			var q := Vector2(stroke[2], stroke[3]) * 0.2 + Vector2(0, 0.80)
			_line(flat, p.rotated(a), q.rotated(a), 0.016)
	for r: float in [0.74, 1.08, 1.12]:
		for k in 72:
			if r < 1.1 and k % 18 == 0:
				continue
			_line(flat, Vector2.from_angle(TAU * k / 72.0) * r, Vector2.from_angle(TAU * (k + 1) / 72.0) * r, 0.014 if r < 1.1 else 0.006)
	var mi := MeshInstance3D.new()
	mi.mesh = flat.mesh()
	mi.material_override = _circle_glow
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_circle.add_child(mi)
	_circle.position = Vector3(0, 0.02, 0)
	_circle_light = OmniLight3D.new()
	_circle_light.omni_range = 4.5
	_circle_light.light_energy = 0.0
	_circle.add_child(_circle_light)
	_circle_light.position = Vector3(0, 0.5, 0.5)


static func _line(s: Sculpt, a: Vector2, b: Vector2, thick: float) -> void:
	var d := (b - a).normalized() * thick * 0.5
	var n := Vector2(-d.y, d.x)
	var pts: Array[Vector2] = [a - d + n, a - d - n, b + d - n, b + d + n]
	s.quad(Vector3(pts[0].x, 0, pts[0].y), Vector3(pts[1].x, 0, pts[1].y), Vector3(pts[2].x, 0, pts[2].y), Vector3(pts[3].x, 0, pts[3].y), Color.WHITE)


func _glow(value: float) -> void:
	_circle_glow.set_shader_parameter("lit", value)
	_circle_light.light_energy = value * 1.8
	lake.gate_marks.set_shader_parameter("lit", 0.25 + value * 0.5)


## The hero answers: the circle burns, the lake rings, the gate's marks wake (T6).
func step_forward() -> void:
	if preview == null or not is_inside_tree():
		return
	var mood := StageMood.of(_class)
	preview.play_action(mood.arrive_action)
	lake.ripple()
	if mood.air == StageMood.Air.STORM:
		lake.strike()
	Fx.spray(self, Vector3(0, 0.1, 0), mood.accent, 30, 3.2, false, 1.1)
	create_tween().tween_method(_glow, 1.7, 0.28, 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


# ------------------------------------------------------------ the camera

## Out on the lake, before anybody has pressed a key.
func wait_far() -> void:
	travel = 0.0
	_light_stones()
	_place_camera(0.0)


## Over the causeway to the hero. Every pair of stones lights up as the camera passes (T4).
func fly_in() -> void:
	_fly(1.0, FLIGHT_SECONDS)


func fly_out() -> void:
	_fly(0.0, SLOW_BACK_SECONDS)


func _fly(to: float, seconds: float) -> void:
	if _flight != null:
		_flight.kill()
	flying = true
	_flight_to = to
	_flight = create_tween()
	_flight.tween_method(_travel_to, travel, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight.tween_callback(_land)


func _travel_to(t: float) -> void:
	travel = t
	_light_stones()


func _land() -> void:
	flying = false
	arrived.emit()


## Goes straight to the end of the flight.
func skip_flight() -> void:
	if not flying:
		return
	_flight.kill()
	_travel_to(_flight_to)
	_land()


func _light_stones() -> void:
	var at := _path(travel).z
	for i in lake.stone_marks.size():
		var z := VowLake.FIRST_STONE + i * VowLake.STONE_STEP
		var lit := smoothstep(z + 22.0, z + 9.0, at)
		lake.stone_marks[i].set_shader_parameter("lit", 0.10 + lit * (0.55 + 0.6 * exp(-pow((at - z - 7.0) / 5.0, 2.0))))


static func _path(t: float) -> Vector3:
	return FAR_AT.bezier_interpolate(Vector3(-2.0, 2.0, 52.0), MIDDLE_AT, NEAR_AT, t)


## The camera pushes past the hero toward the door while the tree wakes (T7).
func enter_world() -> void:
	skip_flight()
	var mood := StageMood.of(_class)
	if preview != null:
		preview.play_action(mood.enter_action)
	lake.wake_tree(ENTER_SECONDS * 0.95)
	lake.ripple()
	_glow(1.7)
	Fx.spray(self, Vector3(0, 0.1, 0), mood.accent, 50, 5.0, false, 1.4)
	var tw := create_tween()
	tw.tween_property(self, "_enter", 1.0, ENTER_SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)


func _place_camera(delta: float) -> void:
	var at := _path(travel)
	# What it looks at moves from the tree to the hero in the second half.
	var k := smoothstep(0.25, 0.97, travel)
	var far_way := (FAR_TO - FAR_AT).normalized()
	var near_way := (NEAR_TO - NEAR_AT).normalized()
	var way := far_way.slerp(near_way, k)
	# Breathing, and a little of the mouse.
	_time += delta
	var t := _time
	var mouse := Vector2.ZERO
	if DisplayServer.get_name() != "headless":
		mouse = (get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	_sway = _sway.lerp(mouse, minf(1.0, delta * 2.0))
	var loose := lerpf(1.6, 0.10, k)
	at += Vector3(sin(t * 0.21) * 0.5 + _sway.x * 0.9, sin(t * 0.17 + 1.0) * 0.22 - _sway.y * 0.4, 0) * loose
	if _enter > 0.0:
		at = at.bezier_interpolate(Vector3(-0.95, 1.5, 2.0), Vector3(-1.25, 1.9, -3.0), DOOR_AT, _enter)
		way = way.slerp((VowLake.TREE_AT + Vector3(0, 9, 8) - at).normalized(), smoothstep(0.0, 0.75, _enter))
	camera.fov = FOV + 26.0 * _enter
	camera.look_at_from_position(at, at + way)


# ------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if travel < 1.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
		elif _dragging and event.position.distance_to(_drag_from) < 6.0:
			_click(event.position)
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		turntable.rotation.y += event.relative.x * 0.01


func _click(at: Vector2) -> void:
	for spot in SPOTS.size():
		if _waiting[spot] == 0 or not _heroes.has(_waiting[spot]):
			continue
		var feet := _heroes[_waiting[spot]].global_position
		var low := camera.unproject_position(feet)
		var high := camera.unproject_position(feet + Vector3(0, 1.9, 0))
		if Rect2(low.x - (low.y - high.y) * 0.22, high.y, (low.y - high.y) * 0.44, low.y - high.y).has_point(at):
			companion_clicked.emit(_waiting[spot])
			return


func _process(delta: float) -> void:
	_place_camera(delta)
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var turn := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(turn) > 0.2:
		turntable.rotation.y += turn * delta * 2.5
	if Input.is_key_pressed(KEY_Q):
		turntable.rotation.y -= delta * 2.0
	if Input.is_key_pressed(KEY_E):
		turntable.rotation.y += delta * 2.0
