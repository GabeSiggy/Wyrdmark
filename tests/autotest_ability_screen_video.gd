extends Node
## A narrated walkthrough of the ability screen, for recording a video (ability-screen spec UT6):
##   godot --path . --resolution 1920x1080 --write-movie out.avi --fixed-fps 30 res://scenes/training_yard.tscn -- --autotest=ability_screen_video
## Each line shows as a caption and prints "SAY <seconds> <number>", so a voice track can be laid
## over it. Put the length of each spoken line in user://narration.json (a list of seconds) and
## the pictures wait for the voice. With --class=barrow_knight or ogham_seer it plays a short tour.

var hud: Hud
var p: Player
var c: ClassCombat
var screen: LoadoutScreen
var lengths: Array = []
var said: int = 0
var line_ends: float = 0.0
var clock: float = 0.0
var backdrop := TextureRect.new()
var pointer := Polygon2D.new()
var caption := Label.new()


func _ready() -> void:
	run.call_deferred()


func _process(delta: float) -> void:
	clock += delta
	# You stand still while the window is open, so a still picture of the world stands in for it.
	# Recording without a graphics card is several times faster that way.
	if backdrop.texture != null:
		backdrop.visible = screen.visible
		get_viewport().disable_3d = screen.visible


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Shows and logs a line. Waits first for the line before it to finish.
func say(text: String) -> void:
	await line_done()
	caption.text = text
	print("SAY %.3f %d %s" % [clock, said, text])
	var length := float(lengths[said]) if said < lengths.size() else text.length() / 15.0
	line_ends = clock + length + 0.35
	said += 1


func line_done() -> void:
	while clock < line_ends:
		await get_tree().process_frame


# ---------------------------------------------------------------- a visible mouse

func _send(ev: InputEventMouse, at: Vector2) -> void:
	ev.position = at
	ev.global_position = at
	get_viewport().push_input(ev, true)


func glide(to: Vector2, held: bool = false) -> void:
	var from := pointer.position
	var steps := clampi(int(from.distance_to(to) / 45.0), 8, 22)
	for i in steps:
		var at := from.lerp(to, smoothstep(0.0, 1.0, (i + 1.0) / steps))
		var ev := InputEventMouseMotion.new()
		ev.relative = at - pointer.position
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		pointer.position = at
		_send(ev, at)
		await get_tree().process_frame


func button(down: bool, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = which
	ev.pressed = down
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down and which == MOUSE_BUTTON_LEFT else 0
	pointer.scale = Vector2.ONE * (0.8 if down else 1.0)
	_send(ev, pointer.position)


func click(at: Vector2, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await glide(at)
	await wait(0.2)
	button(true, which)
	await wait(0.1)
	button(false, which)
	await wait(0.35)


func drag(from: Vector2, to: Vector2) -> void:
	await glide(from)
	button(true)
	await wait(0.15)
	await glide(to, true)
	await wait(0.2)
	button(false)
	await wait(0.4)


func press(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		get_viewport().push_input(ev, true)
		await wait(0.06)


func key(i: int) -> Vector2:
	return screen._tiles[i].get_global_rect().get_center()


func card(file: String) -> Vector2:
	for n in screen._pool_box.find_children("*", "AbilityTile", true, false):
		if (n as AbilityTile).file == file:
			return (n as AbilityTile).global_position + Vector2(49, 42)
	push_error("No card for " + file)
	return Vector2.ZERO


func type(text: String) -> void:
	for i in text.length():
		screen._search.text = text.substr(0, i + 1)
		screen._refresh()
		await wait(0.12)


# ---------------------------------------------------------------- the show

func _stage() -> void:
	await wait(0.6)
	p = get_tree().get_first_node_in_group(&"player") as Player
	hud = get_tree().get_first_node_in_group(&"hud") as Hud
	c = p.combat
	screen = hud.loadout_screen
	hud._help.visible = false
	if FileAccess.file_exists("user://narration.json"):
		lengths = JSON.parse_string(FileAccess.get_file_as_string("user://narration.json"))
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	caption.position = Vector2(400, 22)
	caption.size = Vector2(1200, 100)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 27)
	caption.add_theme_constant_override("outline_size", 10)
	caption.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	layer.add_child(caption)
	pointer.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(7, 23), Vector2(12, 34), Vector2(17, 32), Vector2(12, 21), Vector2(22, 21)])
	pointer.color = Color.WHITE
	var edge := Line2D.new()
	edge.points = pointer.polygon
	edge.closed = true
	edge.width = 2.5
	edge.default_color = Color.BLACK
	pointer.add_child(edge)
	pointer.position = Vector2(1000, 560)
	layer.add_child(pointer)
	if DisplayServer.get_name() != "headless":
		await _photograph_world()


func _photograph_world() -> void:
	var hidden: Array[CanvasLayer] = []
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (n as CanvasLayer).visible:
			(n as CanvasLayer).visible = false
			hidden.append(n)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	backdrop.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	for n in hidden:
		n.visible = true
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.visible = false
	layer.add_child(backdrop)


func run() -> void:
	await _stage()
	match Game.player_class:
		&"barrow_knight":
			await _tour("Here is the Barrow Knight. Same screen, different spellbook.", ["bonewhirl", "grave_volley", "headsmans_due"], "Bonewhirl is up close. Grave Volley is ranged. Headsman's Due is for finishing something off.")
		&"ogham_seer":
			await _tour("And the Ogham Seer.", ["thornquake", "menhir_shot", "walking_grove"], "Thornquake is the melee spender. Menhir Shot is aimed from range, and Walking Grove goes where you go.")
			await say("It works with a controller too. Press Escape and choose Abilities.")
			await say("That's the screen. My guesses and my questions for you are written down in the thread. Tell me what to change.")
		_:
			await _main_show()
	await line_done()
	await wait(0.6)
	print("VIDEO DONE %.3f" % clock)
	get_tree().quit()


func _tour(hello: String, spenders: Array, about: String) -> void:
	screen.open_on(5)
	await say(hello)
	await glide(card(spenders[0]))
	await say(about)
	for f: String in spenders:
		await glide(card(f))
		await wait(1.9)


func _main_show() -> void:
	await say("Hi Gabriel. This is the new ability screen. First, look at your action bar.")
	await glide(_bar(1))
	await say("Every ability has its own icon now. Point at one to see its name and what it does.")
	await wait(0.8)
	await glide(_bar(5))
	await line_done()
	await glide(Vector2(1000, 620))
	await press(KEY_P)
	await say("Press P. Your bar is on the left, in the same shape as the real one. Everything your class can do is on the right.")
	await glide(key(2))
	await wait(1.6)
	await glide(card("breaker"))
	await say("The outline tells you the job. Circles are builders, which carve runes.")
	await glide(card("ball_lightning"))
	await say("Hexagons are spenders, which use those runes up.")
	await glide(card("call_the_thunderhead"))
	await say("Gold is an ultimate, and a shield keeps you alive. Yellow is lightning, blue is water.")
	await glide(card("maelstrom"))
	await wait(1.2)
	await glide(card("tide_barrier"))
	await say("It works the way you described New World. Click the key you want to change. I'll take 5.")
	await wait(1.6)
	await click(key(4))
	await say("Then click an ability. Hammerfall, a new melee spender. It's on the bar and saved.")
	await glide(card("hammerfall"))
	await wait(1.6)
	await click(card("hammerfall"))
	await say("Any ability can go on any key. Here's Skyspear on R, where the interrupt was.")
	await click(key(7))
	await click(card("skyspear"))
	await say("The screen warns me that I've lost my interrupt, but it lets me do it.")
	await glide(Vector2(key(12).x + 40, key(12).y + 62))
	await say("If an ability is already on another key, the two trade places. Nothing gets lost.")
	await click(key(0))
	await click(card("static_arc"))
	await say("You can drag, too.")
	await drag(key(2), key(0))
	await say("Or point at an ability and press the key you want it on. I'll press 4 for Undertow.")
	await glide(card("undertow"))
	await wait(1.8)
	await press(KEY_4)
	await say("There are only two hard rules. One ultimate per build, so Thunderbird Form replaces Maelstrom.")
	await wait(1.0)
	await click(key(6))
	await click(card("thunderbird_form"))
	await line_done()
	await click(screen._saved_buttons[1].get_global_rect().get_center())
	await say("And you need a builder and a spender. This is saved build 2. If I right-click its only spender away, the screen says what's missing.")
	await wait(3.6)
	await click(key(5), MOUSE_BUTTON_RIGHT)
	await glide(Vector2(key(12).x + 160, key(12).y + 62))
	await say("Your real bar stays as it was until you pick a new one.")
	await wait(1.2)
	await click(card("hanging_storm"))
	await say("You can search by what an ability does. Try shield.")
	await click(screen._search.get_global_rect().get_center())
	await type("shield")
	await line_done()
	await wait(0.8)
	screen._search.text = ""
	screen._search.release_focus()
	screen._refresh()
	await say("Or show only melee, to put together an up-close build.")
	await click(screen._range_buttons["melee"].get_global_rect().get_center())
	await line_done()
	await click(screen._range_buttons[""].get_global_rect().get_center())
	await say("Passives have their own two slots, because there's no button to press.")
	await click(key(12))
	await glide(card("conductor"))
	await line_done()
	await click(screen._saved_buttons[0].get_global_rect().get_center())
	await say("You still have three saved builds up here, and a code down here to share one with a friend.")
	await wait(2.2)
	await click(screen._code_edit.get_global_rect().end + Vector2(70, -15))
	await line_done()
	await press(KEY_P)
	await say("And this is the Fellowship part. Right-click a button on your real bar, and the screen opens on that key.")
	await wait(1.5)
	await click(_bar(3), MOUSE_BUTTON_RIGHT)
	await line_done()
	await press(KEY_P)
	await _fight()


func _bar(i: int) -> Vector2:
	return (hud._slots[i]["panel"] as Control).get_global_rect().get_center()


## The build made above, used on the dummies.
func _fight() -> void:
	pointer.visible = false
	await line_done()
	caption.position.y = 130  # below the target's health bar
	await say("So here's that build in a fight. Soak them, carve with lightning, then Hammerfall up close.")
	var target: EnemyBase = null
	for e in p.targeting.alive_enemies():
		if target == null or e.global_position.distance_to(Vector3(0, 0, -6)) < target.global_position.distance_to(Vector3(0, 0, -6)):
			target = e
	p.global_position = target.global_position + Vector3(0, 0.3, 3.0)
	p.camera_yaw = 0.0
	p.targeting.set_target(target)
	await wait(0.4)
	for id: StringName in [&"drench", &"lightning_bolt", &"lightning_bolt", &"hammerfall", &"static_arc"]:
		var i := c.slot_of(id)
		while not c.cooldowns.is_ready(id, true):
			await wait(0.05)
		c.try_use(i)
		while c.casting != null:
			await wait(0.05)
		await wait(0.5)
