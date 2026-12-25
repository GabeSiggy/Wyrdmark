extends Node
## Checks running with both mouse buttons and "Exit to hub" (settings spec S21 to S25), with real
## mouse events:
##   godot --headless --path . -- --autotest=controls
## With a window it also saves screenshots of the menu to user://screenshots.

var p: Player
var fails: int = 0


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func expect(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		fails += 1


func shot(file_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://screenshots/%s.png" % file_name)


func mouse(button: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	# Empty ground, away from every panel.
	e.position = get_viewport().get_visible_rect().size * Vector2(0.5, 0.62)
	e.global_position = e.position
	Input.parse_input_event(e)


## How far the character walks in half a second, along its facing (x) and sideways (y).
func walked() -> Vector2:
	var from := p.global_position
	await wait(0.5)
	var d := p.global_position - from
	return Vector2(d.dot(p.facing()), d.dot(p.global_basis.x))


func find_player() -> void:
	p = get_tree().get_first_node_in_group(&"player") as Player


func run() -> void:
	await wait(1.0)
	find_player()
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.1)
	expect(absf((await walked()).x) < 0.1, "S21 the right button alone only looks")
	var dummy := get_tree().get_first_node_in_group(&"enemies") as EnemyBase
	p.targeting.set_target(dummy)
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	expect((await walked()).x > 2.5, "S21 right then left runs forward")
	expect(p.targeting.current_target == dummy, "S22 running keeps your target")
	mouse(MOUSE_BUTTON_LEFT, false)
	await wait(0.1)
	expect(absf((await walked()).x) < 0.1, "S21 letting go of left stops")
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.1)
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	expect(absf((await walked()).x) < 0.1, "S21 the left button alone doesn't move you")
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.1)
	expect((await walked()).x > 2.5, "S21 left then right runs forward too")
	p.auras.apply(&"rooted", 0.7)
	await wait(0.05)
	expect(absf((await walked()).x) < 0.1, "S21 a root stops the mouse run")
	await wait(0.4)
	# S23: open the menu mid-run and let go there.
	Settings.open_menu()
	await wait(0.2)
	mouse(MOUSE_BUTTON_LEFT, false)
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.2)
	Settings.close_menu()
	expect(not p.mouselook and absf((await walked()).x) < 0.1, "S23 no stuck run after the menu")
	mouse(MOUSE_BUTTON_RIGHT, true)
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(0.1)
	p.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(absf((await walked()).x) < 0.1, "S23 losing focus stops the run")
	mouse(MOUSE_BUTTON_LEFT, false)
	mouse(MOUSE_BUTTON_RIGHT, false)
	# S24: one click from the Training Yard.
	Settings.open_menu()
	expect(Settings.menu._hub_button.visible, "S24 the button shows in the Training Yard")
	Settings.menu._hub_button.pressed.emit()
	await wait(1.5)
	expect(Net.current_scene_path() == Game.RUNEWICK and not get_tree().paused, "S24 one click goes from the yard to Runewick, unpaused")
	Settings.open_menu()
	expect(not Settings.menu._hub_button.visible, "S24 the button is hidden in Runewick")
	Settings.close_menu()
	# S25: a dungeon asks first.
	Game.go_to_dungeon(1)
	await wait(2.0)
	find_player()
	expect(Net.current_scene_path() == Game.SALTGRAVE, "in the dungeon")
	Settings.open_menu()
	await wait(0.3)
	await shot("menu_exit_to_hub")
	Settings.menu._hub_button.pressed.emit()
	await wait(0.5)
	await shot("menu_exit_to_hub_confirm")
	expect(Net.current_scene_path() == Game.SALTGRAVE and Settings.is_menu_open() and "lost" in Settings.menu._message.text, "S25 the first click in a dungeon only warns")
	Settings.close_menu()
	Settings.open_menu()
	expect(not Settings.menu._hub_confirming, "S25 reopening the menu asks again")
	Settings.menu._hub_button.pressed.emit()
	Settings.menu._hub_button.pressed.emit()
	await wait(1.5)
	expect(Net.current_scene_path() == Game.RUNEWICK and Game.mark == 0 and not get_tree().paused, "S25 the second click goes to Runewick")
	print("controls autotest: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)
