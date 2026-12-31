extends Node
## Local Hawmoor camera tours. No network transition or change to a party member's camera.
const Arrival = preload("res://tools/creative/arrival.gd")
const Overlook = preload("res://tools/creative/overlook.gd")
const Path = preload("res://tools/creative/glassmere_path.gd")
var path: Path
var tour: Node3D
var elapsed := 0.0
var home: Camera3D
var hud_shown := false
var town: Node
var player: Player

func _ready() -> void:
	town = get_parent()
	player = town.player
	path = Path.new()
	town.add_child.call_deferred(path)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if tour:
		if event.keycode == KEY_ESCAPE:
			stop()
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_F6,KEY_F7,KEY_F8,KEY_F9] and _available():
		get_viewport().set_input_as_handled()
		start(event.keycode - KEY_F6)

func _available() -> bool:
	return not GameWindow.open_count and not Settings.is_menu_open() and player.can_act() and path.is_inside_tree()

func start(number: int) -> void:
	home = get_viewport().get_camera_3d()
	hud_shown = town.hud.visible
	town.hud.hide()
	player._cancel_primary()
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	elapsed = 0
	if number == 0:
		get_tree().set_meta("glassmere_seen",true)
		path.hide()
		var view := Overlook.new()
		tour = view
		town.add_child(view)
		view.set_process(false)
		view.caption.text = "GLASSMERE      Esc   Skip"
	else:
		var shot := Arrival.new()
		tour = shot
		town.add_child(shot)
		shot.begin(number-1)

func stop() -> void:
	if tour is Arrival:
		(tour as Arrival).restore()
	tour.queue_free()
	tour = null
	path.show()
	path.age = maxf(path.age,6.0)
	if is_instance_valid(home):
		home.make_current()
	town.hud.visible = hud_shown
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	player._update_mouse_mode()

func _process(delta: float) -> void:
	if not tour:
		var offset := player.position - Path.ARCH
		if not get_tree().has_meta("glassmere_seen") and absf(offset.x) < 3.8 and offset.z > 0 and offset.z < 6 and _available():
			start(0)
		return
	elapsed += delta
	if elapsed >= 14.0:
		stop()
	elif tour is Arrival:
		(tour as Arrival).frame(elapsed)
	else:
		var view := tour as Overlook
		view.sky_time = elapsed
		view.animate_rings()
		view.seek(2.5*smoothstep(4.6,13.8,elapsed))
