extends "res://tests/autotest_action.gd"
## FP1.6. Run the same 90-second course by hand or with fixed physics input.
const START := Vector3(-22, 0.05, 17)
const MANUAL := "--drive"
var manual := false
var eye := false
var tick := -1
var banner: Label
var debug: Control
var target: EnemyBase
var peak := 0.0
var air := 0.0
var worst := 0.0
var impact := 0
var running := false
var capture := ""
var frame := 0


func run() -> void:
	await wait(1.0)
	p = get_tree().get_first_node_in_group(&"player") as Player
	manual = MANUAL in OS.get_cmdline_user_args()
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 50
	eye = p.first_person
	if "--route-film" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		capture = "res://../route-%s-frames/" % ("first" if eye else "third")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(capture))
	var kit := LayoutKit.new(get_tree().current_scene)
	kit.stairs(Vector3(-22,0,14), Vector3(-22,1.5,9), 4)
	kit.deck(Vector3(-22,1.5,8), Vector2(4,2))
	kit.stairs(Vector3(-22,1.5,7), Vector3(-22,0,2), 4)
	kit.commit()
	for enemy in p.targeting.alive_enemies():
		if enemy.display_name == "Lone Dummy":
			target = enemy
	assert(target != null)
	p.global_position = START
	p.camera_yaw = 0
	p.camera_pitch = -0.14
	p.combat.dealt_damage.connect(func(_hit: HitInfo, enemy: EnemyBase):
		if enemy == target:
			impact += 1)
	var layer := CanvasLayer.new()
	get_tree().current_scene.hud._help.hide()
	layer.layer = 40
	add_child(layer)
	debug = Control.new()
	debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(debug)
	debug.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	debug.draw.connect(_line)
	banner = Label.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	card.position = Vector2(14, 88)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("10191feb")
	paper.border_color = Color("cdac70")
	paper.border_width_left = 3
	paper.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", paper)
	card.add_child(banner)
	banner.custom_minimum_size = Vector2(280,0)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_size_override("font_size", 21)
	banner.add_theme_color_override("font_color", Color("ffe6b2"))
	await wait(0.6)
	running = true


func _line() -> void:
	if not running or Settings.is_menu_open() or not p.camera.current or p.camera.is_position_behind(target.center()):
		return
	if tick < 40 * 60 or tick > 72 * 60:
		return
	var center := debug.size * 0.5
	var mark := p.camera.unproject_position(target.center())
	if not debug.get_rect().has_point(mark):
		return
	var ink := Color("96f1d5") if p.targeting.aimed_enemy() == target else Color("ffbd73")
	debug.draw_line(center, mark, ink, 1.5, true)
	debug.draw_arc(mark, 8, 0, TAU, 32, ink, 2, true)


func _process(_dt: float) -> void:
	if running and not manual and eye:
		worst = maxf(worst, p.camera.global_position.distance_to(p.global_position + Vector3.UP * Player.EYE_HEIGHT))
	if running and not capture.is_empty():
		var index := frame
		frame += 1
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image.save_jpg(capture + "%04d.jpg" % index, 0.92) != OK:
			get_tree().quit(2)


func _physics_process(_dt: float) -> void:
	if not running:
		return
	tick += 1
	var sec := tick / 60.0
	if tick == 5400:
		_finish()
		return
	var cue := "Look around, then face the stairs"
	if sec >= 8: cue = "Walk up and stop on the landing"
	if sec >= 15: cue = "Turn right, then face the dummy again"
	if sec >= 23: cue = "Walk down the far side"
	if sec >= 29: cue = "Jump on flat ground and check the landing"
	if sec >= 35: cue = "Approach the lone dummy"
	if sec >= 40: cue = "Aim at the chest   ·   green means targeted"
	if sec >= 49: cue = "Open and close Settings"
	if sec >= 56: cue = "Hold left click, then release"
	if sec >= 64: cue = "Strafe left and right, then recenter"
	if sec >= 72: cue = "Turn back toward the steps"
	if sec >= 79: cue = "Walk back over the steps"
	if sec >= 86: cue = "Stop and check the horizon"
	banner.text = "%s    /    %02d s\n%s" % ["FIRST PERSON" if p.first_person else "THIRD PERSON", ceili(90-sec), cue]
	debug.queue_redraw()
	if manual:
		return
	if sec < 22:
		peak = maxf(peak,p.global_position.y)
	if sec >= 29 and sec < 34:
		air = maxf(air,p.global_position.y)
	if sec > 1 and sec < 7:
		p.camera_pitch = -0.14 + 0.38 * sin((sec-1)*TAU/6)
	if sec >= 15 and sec <= 22:
		p.camera_yaw = -PI * 0.5 * sin((sec-15)*PI/7)
	if sec >= 24 and sec <= 28:
		p.camera_pitch = -0.15 - 0.55 * sin((sec-24)*PI/4)
	if sec >= 40 and sec < 46:
		var aim := target.center() - p.camera.global_position
		p.camera_pitch = lerp_angle(p.camera_pitch, asin(aim.normalized().y), 0.08)
		p.camera_yaw = lerp_angle(p.camera_yaw, atan2(-aim.x,-aim.z), 0.08)
	if sec >= 72 and sec <= 78:
		p.camera_yaw = PI * smoothstep(72,78,sec)
		p.camera_pitch = -0.15
	match tick:
		480, 1380, 2100, 4740: Input.action_press(&"move_forward")
		568, 1458, 2167, 4966: Input.action_release(&"move_forward")
		1740: Input.action_press(&"jump")
		1742: Input.action_release(&"jump")
		2040: check(p.is_on_floor() and air > 0.4, "land after jump")
		2880: _check_aim()
		2940: Settings.open_menu()
		3060: check(Settings.is_menu_open(), "settings open")
		3120: Settings.close_menu()
		3300: _check_aim()
		3360: hold(true)
		3550: hold(false)
		3780: _check_aim()
		3840, 4010: Input.action_press(&"move_left")
		3850, 4020: Input.action_release(&"move_left")
		3920: Input.action_press(&"move_right")
		3940: Input.action_release(&"move_right")


func _check_aim() -> void:
	var cam := p.camera
	var ray := cam.project_ray_normal(get_viewport().get_visible_rect().size * 0.5)
	check(cam.current and p.first_person == eye and p.model.visible != eye, "camera and body restored")
	check(ray.dot(-cam.global_basis.z) > 0.9999 and p.targeting.aimed_enemy() == target, "center ray selects dummy")


func _finish() -> void:
	running = false
	debug.queue_redraw()
	if manual:
		banner.text = "ROUTE COMPLETE\nX to change view\nEnter to repeat"
		return
	check(peak > 1.45 and peak < 1.6, "stairs reached %.3f m" % peak)
	check(impact > 0, "%d confirmed hits" % impact)
	if eye:
		check(worst < 0.01, "maximum eye displacement %.4f m" % worst)
	check(p.global_position.distance_to(START) < 2.0, "returned to start")
	print("Route failures ",failed)
	get_tree().quit(1 if failed else 0)


func _unhandled_key_input(event: InputEvent) -> void:
	if manual and not running and not Settings.is_menu_open() and event is InputEventKey and event.pressed and event.keycode == KEY_ENTER:
		p.global_position = START
		p.velocity = Vector3.ZERO
		p.camera_pitch = -0.14
		p.camera_yaw = 0
		tick = -1
		running = true
