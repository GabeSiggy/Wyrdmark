extends Node
## Checks running with both mouse buttons and "Exit to hub" (settings spec S21 to S25), free look (S28 to S31),
## and the cinematic action camera (action camera spec), with real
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


func mouse(button: MouseButton, pressed: bool, at: Vector2 = Vector2.INF) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	# Empty ground, away from every panel.
	e.position = at if at.is_finite() else get_viewport().get_visible_rect().size * Vector2(0.5, 0.62)
	# The game draws its UI scaled; real mouse events arrive in window pixels.
	e.position = get_viewport().get_final_transform() * e.position
	e.global_position = e.position
	Input.parse_input_event(e)


## Moves the mouse as if dragged by this many pixels.
func drag(by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = get_viewport().get_final_transform().basis_xform(by)
	e.position = get_viewport().get_visible_rect().size * 0.5
	e.global_position = e.position
	Input.parse_input_event(e)


func camera_turn() -> float:
	return angle_difference(p.rotation.y, p.pivot.rotation.y)


## S28 to S30.
func check_free_look() -> void:
	# S29: click an enemy on screen, with a small wobble.
	var dummy := get_tree().get_first_node_in_group(&"enemies") as EnemyBase
	var to := dummy.global_position - p.global_position
	p.camera_yaw = atan2(-to.x, -to.z)
	p.targeting.clear_target()
	await wait(0.3)
	var at := p.camera.unproject_position(dummy.center())
	mouse(MOUSE_BUTTON_LEFT, true, at)
	drag(Vector2(3, 0))
	mouse(MOUSE_BUTTON_LEFT, false, at)
	await wait(0.1)
	expect(p.targeting.current_target == null, "AX1 free look never locks")
	expect(absf(camera_turn()) > 0.001, "S29 the camera moved a little with it")
	mouse(MOUSE_BUTTON_RIGHT, true)
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.1)
	# S28: a long drag turns the camera only.
	var facing := p.rotation.y
	mouse(MOUSE_BUTTON_LEFT, true)
	drag(Vector2(200, 0))
	await wait(0.1)
	expect(absf(camera_turn()) > 0.8 and is_equal_approx(p.rotation.y, facing), "S28 dragging left turns the camera, not the character")
	await shot("free_look")
	var turned := camera_turn()
	Input.action_press(&"move_forward")
	var dist := await walked()
	expect(dist.x > 2.5 and absf(dist.y) < 0.2 and is_equal_approx(camera_turn(), turned), "S28 you can look around while walking straight on")
	Input.action_release(&"move_forward")
	mouse(MOUSE_BUTTON_LEFT, false)
	await wait(0.5)
	expect(is_equal_approx(camera_turn(), turned), "S30 the camera stays put while you stand still")
	expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "S29 the pointer is back")
	if DisplayServer.get_name() != "headless":
		var pressed_at := get_viewport().get_visible_rect().size * Vector2(0.5, 0.62)
		expect(get_viewport().get_mouse_position().distance_to(pressed_at) < 3.0, "S29 the pointer is where you pressed")
	Settings.data.recenter_camera = false
	Input.action_press(&"move_forward")
	await wait(0.5)
	expect(is_equal_approx(camera_turn(), turned), "S31 with drift off, walking leaves the camera alone")
	Settings.data.recenter_camera = true
	await wait(0.5)
	expect(absf(camera_turn()) < absf(turned) - 0.1 and absf(camera_turn()) > 0.1, "S30 at the normal speed the camera drifts back slowly")
	Settings.data.recenter_speed = Settings.tuning.recenter_speed_max
	await wait(2.0)
	Settings.data.recenter_speed = Settings.tuning.recenter_speed_default
	Input.action_release(&"move_forward")
	expect(absf(camera_turn()) < 0.03 and is_equal_approx(p.rotation.y, facing), "S30 walking swings the camera back behind you")
	# S30: right turns the character to the camera, and both buttons still run.
	mouse(MOUSE_BUTTON_LEFT, true)
	drag(Vector2(-150, 0))
	await wait(0.1)
	var view := p.pivot.rotation.y
	mouse(MOUSE_BUTTON_RIGHT, true)
	await wait(0.1)
	expect(absf(angle_difference(p.rotation.y, view)) < 0.01 and absf(camera_turn()) < 0.01, "S30 right turns you to face where you look")
	expect((await walked()).x > 2.5, "S21 left, look, then right still runs")
	if DisplayServer.get_name() != "headless":
		facing = p.rotation.y
		drag(Vector2(60, 0))
		await wait(0.1)
		expect(absf(angle_difference(p.rotation.y, facing)) > 0.1 and absf(camera_turn()) < 0.01, "S21 the mouse still steers the run")
	mouse(MOUSE_BUTTON_LEFT, false)
	mouse(MOUSE_BUTTON_RIGHT, false)
	await wait(0.1)


## S32, every way the pointer gets hidden. Needs a real window: without one nothing is ever hidden.
func check_pointer_comes_back() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var spot := get_viewport().get_visible_rect().size * Vector2(0.3, 0.7)
	var both: Array[MouseButton] = [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]
	var right_only: Array[MouseButton] = [MOUSE_BUTTON_RIGHT]
	await pointer_trip(spot, right_only, right_only, "the right button")
	await pointer_trip(spot, both, both, "both buttons, right let go first")
	await pointer_trip(spot, both, [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT], "both buttons, left let go first")
	# Many quick looks in a row must not make it creep.
	for i in 10:
		mouse(MOUSE_BUTTON_RIGHT, true, spot)
		await wait(0.05)
		mouse(MOUSE_BUTTON_RIGHT, false)
		await wait(0.05)
	expect_pointer_at(spot, "ten more right clicks")
	get_viewport().warp_mouse(spot)
	await wait(0.1)
	press_v()
	await wait(0.2)
	expect(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "the action camera hides the pointer")
	Settings.open_menu()
	await wait(0.2)
	expect_pointer_at(spot, "opening the menu from the action camera")
	Settings.close_menu()
	await wait(0.2)
	press_v()
	await wait(0.2)
	expect_pointer_at(spot, "leaving the action camera")


func pointer_trip(spot: Vector2, press: Array[MouseButton], let_go: Array[MouseButton], what: String) -> void:
	get_viewport().warp_mouse(spot)
	await wait(0.1)
	for b in press:
		mouse(b, true, spot)
	await wait(0.1)
	expect(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "%s hides the pointer" % what)
	drag(Vector2(120, 0))
	await wait(0.1)
	for b in let_go:
		mouse(b, false)
		drag(Vector2(20, 0))
		await wait(0.1)
	expect_pointer_at(spot, what)


func expect_pointer_at(spot: Vector2, what: String) -> void:
	var at := get_viewport().get_mouse_position()
	expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and at.distance_to(spot) < 3.0, "S32 the pointer is back in place after %s (%s, wanted %s)" % [what, at, spot])


## Action camera spec AC1 to AC3, AC5 and AC6.
func check_action_camera() -> void:
	p.global_position = Vector3(0, 0.3, 10)
	p.camera_yaw = 0.0
	p.camera_pitch = -0.3
	p.zoom = 8.0
	await wait(0.6)
	await shot("camera_normal")
	var t := p.framing.tuning
	press_v()
	await wait(2.0)
	await shot("camera_cinematic")
	expect(absf(p.camera.fov - t.cine_fov) < 0.5 and absf(p.spring.spring_length - t.cine_distance) < 0.2, "AC1 V blends to the cinematic framing")
	expect(absf(rad_to_deg(p.camera_pitch) + t.cine_rest_pitch_degrees) < 0.5, "AC6 the camera settles at its resting angle")
	# AC5: a wall half a metre to the right of the camera arm.
	var wall := StaticBody3D.new()
	wall.collision_layer = EnemyBase.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.2, 4.0, 4.0)
	shape.shape = box
	wall.add_child(shape)
	get_tree().current_scene.add_child(wall)
	wall.global_position = p.spring.global_transform * Vector3(0.6, 0, p.spring.get_hit_length())
	await wait(0.2)
	expect(p.camera.position.x < 0.5, "AC5 the camera stays on this side of a wall")
	wall.queue_free()
	await wait(0.2)
	expect(is_equal_approx(p.camera.position.x, t.cine_shoulder_offset), "AC5 the shoulder offset comes back")
	p._zoom_by(100.0)
	expect(p.framing.cine_zoom == t.cine_distance_max and p.zoom == 8.0, "AC3 the wheel changes only the cinematic zoom")
	Settings.data.cinematic_action_camera = false
	await wait(2.0)
	expect(absf(p.camera.fov - Settings.data.fov) < 0.5, "AC2 the setting turns the framing off")
	Settings.data.cinematic_action_camera = true
	press_v()
	await wait(2.0)
	expect(not p.action_camera and absf(p.spring.spring_length - 8.0) < 0.3 and absf(p.camera.position.x - t.shoulder_offset) < 0.02, "AC1 V again brings the normal view back")


func press_v() -> void:
	var e := InputEventAction.new()
	e.action = &"toggle_action_camera"
	e.pressed = true
	Input.parse_input_event(e)


## How far the character walks in half a second, along its facing (x) and sideways (y).
func walked() -> Vector2:
	var from := p.global_position
	await wait(0.5)
	var d := p.global_position - from
	return Vector2(d.dot(p.facing()), d.dot(p.global_basis.x))


func find_player() -> void:
	p = get_tree().get_first_node_in_group(&"player") as Player


func tap_key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
	await wait(.15)


func wardrobe_pointer() -> void:
	var panel := get_tree().root.find_children("*", "WardrobePanel", true, false)[0] as WardrobePanel
	var windowed := DisplayServer.get_name() != "headless"
	expect(p.first_person and p.action_camera, "first-person aiming active")
	mouse(MOUSE_BUTTON_LEFT, true)
	await wait(.05)
	await tap_key(KEY_U)
	expect(panel.is_open() and GameWindow.open_count == 1 and not p.basic.held, "U opens Wardrobe and cancels held fire")
	mouse(MOUSE_BUTTON_LEFT, false)
	await wait(.1)
	if windowed:
		expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Wardrobe releases cursor")
	var yaw := p.camera_yaw
	drag(Vector2(120,0))
	await wait(.1)
	expect(is_equal_approx(yaw,p.camera_yaw), "browsing leaves aim alone")
	var picker := panel._pickers["weapon"] as OptionButton
	var at := picker.get_global_rect().get_center()
	mouse(MOUSE_BUTTON_LEFT,true,at)
	await wait(.06)
	mouse(MOUSE_BUTTON_LEFT,false,at)
	await wait(.15)
	expect(picker.get_popup().visible and not p.basic.held, "click opens the weapon list without attacking")
	var popup := picker.get_popup()
	var index: int = panel._ids["weapon"].find(&"weapon_still_autumn")
	if index>=0 and popup.visible:
		popup.set_focused_item(index)
		await tap_key(KEY_ENTER)
		await wait(.25)
	expect(picker.selected==index and Cosmetics.look.get_slot(p.class_id,"weapon")==&"weapon_still_autumn", "selected weapon equips")
	if windowed:
		expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "cursor stays free after changing equipment")
	expect(not popup.visible,"selection closes only the dropdown")
	popup.hide()
	await wait(.1)
	await tap_key(KEY_U)
	expect(not panel.is_open() and GameWindow.open_count == 0, "U closes Wardrobe")
	if windowed:
		expect(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "aim recaptured")
	await tap_key(KEY_U)
	await tap_key(KEY_ESCAPE)
	expect(not panel.is_open() and GameWindow.open_count == 0, "Escape closes Wardrobe")


func run() -> void:
	await wait(1.0)
	find_player()
	if "--wardrobe-pointer" in OS.get_cmdline_user_args():
		await wardrobe_pointer()
		get_tree().quit(1 if fails else 0)
		return
	expect(p.action_camera, "AX2 action steering starts enabled")
	press_v()
	await wait(0.1)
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
	await check_free_look()
	await check_pointer_comes_back()
	await check_action_camera()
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
