class_name MountainGuests
extends Node3D
## When nobody touches the title for a while, a boss passes by far off behind the mountains: a giant
## dark shape with lit eyes, half lost in the mist (title-screen spec T11). Nothing announces it.
## The real hills hide it, so it comes out from behind one and goes behind the next.

const LIST := "res://data/stage/guests.tres"
const FADE := 0.14

signal came(id: StringName)
signal left(id: StringName)

var list: GuestList
## Only the title watches for quiet.
var watching: bool = false
var quiet: float = 0.0
var now: MountainGuest = null
## How far the guest is on its way, 0 to 1.
var t: float = 0.0

var _wait: float = 0.0
var _bag: Array[MountainGuest] = []
var _last: MountainGuest
var _body: Node3D
var _player: AnimationPlayer
var _mats: Array[ShaderMaterial] = []
var _gone: float = 1.0
var _leaving: bool = false
var _did_halfway: bool = false
var _loading: MountainGuest = null


func _ready() -> void:
	name = "MountainGuests"
	list = load(LIST) as GuestList
	_wait = list.first_wait


func _input(event: InputEvent) -> void:
	# The smallest touch counts, but a guest who is already there finishes its walk.
	if event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton \
			or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.3):
		quiet = 0.0
		_wait = list.first_wait


## Starts or stops watching. Stopping also sends away whoever is there.
func watch(on: bool) -> void:
	watching = on
	quiet = 0.0
	_wait = list.first_wait
	_loading = null
	if not on:
		_leaving = now != null


func _process(delta: float) -> void:
	if now != null:
		_walk(delta)
		return
	if not watching or not Settings.data.extra_scenery or Settings.is_menu_open():
		return
	quiet += delta
	if quiet < _wait:
		return
	if _loading == null:
		_loading = next_guest()
		if _loading == null:
			watching = false
			return
		# Loaded beside the game, so the picture never stops.
		ResourceLoader.load_threaded_request(_loading.model)
	elif ResourceLoader.load_threaded_get_status(_loading.model) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var g := _loading
		_loading = null
		bring(g)


## Everybody comes once before anybody comes again, and nobody twice in a row.
func next_guest() -> MountainGuest:
	if _bag.is_empty():
		for g in list.guests:
			if g != null and ResourceLoader.exists(g.model):
				_bag.append(g)
		_bag.shuffle()
		if _bag.size() > 1 and _bag.back() == _last:
			_bag.reverse()
	return null if _bag.is_empty() else _bag.pop_back()


func bring(g: MountainGuest) -> void:
	_send_off()
	var scene := load(g.model) as PackedScene
	if scene == null:
		return
	now = g
	_last = g
	t = 0.0
	_gone = 1.0
	_leaving = false
	_did_halfway = false
	_body = scene.instantiate() as Node3D
	_body.scale = Vector3.ONE * g.height / g.model_height
	add_child(_body)
	_player = _body.find_children("*", "AnimationPlayer")[0] as AnimationPlayer
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for id: StringName in [&"idle", g.move]:
		_player.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_player.play(g.move, -1, g.move_speed)
	for mi: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = g.height
		for i in mi.mesh.get_surface_count():
			var from := mi.mesh.surface_get_material(i)
			var mat := VowLake.shader("far_guest")
			if from != null and from.resource_name in g.lit:
				mat.set_shader_parameter("eye", g.eyes)
				# A little swollen, or they would be smaller than a pixel from here.
				mat.set_shader_parameter("swell", 0.012 * g.model_height if from.resource_name == "Eyes" else 0.0)
			mat.set_shader_parameter("tall", g.height - g.sunk)
			mi.set_surface_override_material(i, mat)
			_mats.append(mat)
	_place()
	came.emit(g.id)


## The way there: along the ring of mountains, or up and down in one place, with a rest in the middle.
func _place() -> void:
	var half := now.pause * 0.5
	var way := clampf(t / (0.5 - half), 0.0, 1.0) * 0.5 + clampf((t - 0.5 - half) / (0.5 - half), 0.0, 1.0) * 0.5
	var rises := is_equal_approx(now.from_degrees, now.to_degrees)
	var a := deg_to_rad(lerpf(now.from_degrees, now.to_degrees, way))
	var at := Vector3(sin(a), 0, -cos(a)) * now.distance
	at.y = VowLake.WATER_Y - now.sunk
	if rises:
		at.y -= now.height * (1.0 - smoothstep(0.0, 1.0, 1.0 - absf(way * 2.0 - 1.0)))
	_body.position = at
	# Walking, it looks where it goes. Resting, it turns its face to the lake.
	var ahead := Vector3(cos(a), 0, sin(a)) * signf(now.to_degrees - now.from_degrees)
	var here := -Vector3(at.x, 0, at.z).normalized()
	var turned := 1.0 if rises else smoothstep(0.5 - half - 0.05, 0.5 - half + 0.03, t) * (1.0 - smoothstep(0.5 + half - 0.03, 0.5 + half + 0.05, t))
	if now.pause <= 0.0 and not rises:
		turned = 0.25
	_body.quaternion = Basis.looking_at(ahead.slerp(here, turned) if not rises else here).get_rotation_quaternion()
	_body.scale = Vector3.ONE * now.height / now.model_height


func _walk(delta: float) -> void:
	t += delta / now.seconds
	if _leaving:
		_gone = minf(1.0, _gone + delta / 1.2)
	else:
		_gone = 1.0 - smoothstep(0.0, FADE, t) * (1.0 - smoothstep(1.0 - FADE, 1.0, t))
	if t >= 1.0 or _leaving and _gone >= 1.0:
		_send_off()
		return
	_place()
	var half := now.pause * 0.5
	if now.halfway != &"" and not _did_halfway and t > 0.5 - half * 0.5:
		_did_halfway = true
		_player.play(now.halfway, 1.2, now.halfway_speed)
	elif (_did_halfway and not _player.is_playing()) or not _did_halfway:
		var still := absf(t - 0.5) < half
		_player.play(&"idle" if still else now.move, 1.6, now.move_speed)
	_player.advance(delta)
	for m in _mats:
		m.set_shader_parameter("seen", 1.0 - _gone)


func _send_off() -> void:
	if now == null:
		return
	var id := now.id
	now = null
	_body.queue_free()
	_body = null
	_mats.clear()
	_wait = randf_range(list.gap.x, list.gap.y)
	quiet = 0.0
	left.emit(id)
