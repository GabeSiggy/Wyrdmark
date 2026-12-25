extends Node
## Plays every Slate spender with on-screen explanations, for recording a video (specs/spenders).
## The script of the video is tests/spender_video.json. One part at a time:
##   godot --path . --write-movie storm.avi --fixed-fps 30 -- --autotest=spender_video --class=stormcaller --part=stormcaller
## Parts: intro, stormcaller, barrow_knight, ogham_seer, outro.
## Optional: --voice=FILE is a JSON of part -> seconds per line, so each line waits for its voice clip.
## --only=1,4 plays just those lines. It prints "LINE <number> <seconds from the start>" so the clips can be laid under the movie.

const GOLD := Color(1.0, 0.84, 0.42)

var p: Player
var c: ClassCombat
var pack: Array[EnemyBase] = []
var homes: Dictionary[EnemyBase, Vector3] = {}
var ally: TrainingAlly
var _root: Control
var _card: PanelContainer
var _card_box: VBoxContainer
var _slide: PanelContainer
var _slide_box: VBoxContainer
var _caption: Label
var _start_frame: int = 0


func _ready() -> void:
	Game.debug_god_mode = true
	run.call_deferred()


func option(key: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % key):
			return arg.trim_prefix("--%s=" % key)
	return fallback


func wait(seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout


## Seconds of finished movie since recording began (frames are fixed length while recording).
func clock() -> float:
	return float(Engine.get_process_frames() - _start_frame) * get_process_delta_time()


func run() -> void:
	await wait(0.6)
	p = get_tree().get_first_node_in_group(&"player") as Player
	c = p.combat
	c.tuning = c.tuning.duplicate()
	c.tuning.crit_chance = 0.0
	var hud := p.get_parent().find_children("*", "Hud", true, false)[0] as Hud
	hud._help.visible = false
	# The caption takes the place of the target frame.
	hud._target_panel.modulate.a = 0.0
	for n in get_tree().root.find_children("*", "TrainingTutorial", true, false):
		n.queue_free()
	for e in p.targeting.alive_enemies():
		if e.global_position.distance_to(Vector3(0, 0, -8)) < 9.0:
			pack.append(e)
			homes[e] = e.spawn_position
	ally = get_tree().root.find_children("*", "TrainingAlly", true, false)[0] as TrainingAlly
	_slot_every_spender()
	# The game's own UI a bit bigger than usual, so it can be read in a video.
	get_tree().root.content_scale_factor = 1.0
	_build_overlay()
	var part := option("part", String(c.class_id))
	var script: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/spender_video.json"))
	var voice: Dictionary = {}
	var voice_file := option("voice", "")
	if voice_file != "":
		voice = JSON.parse_string(FileAccess.get_file_as_string(voice_file))
	var lines: Array = script[part]
	var only := option("only", "")
	for i in lines.size():
		if only != "" and not str(i) in only.split(","):
			continue
		var line: Dictionary = lines[i]
		await reset()
		await _show(line)
		await wait(0.3)
		print("LINE %d %.3f" % [i, clock()])
		var length := float((voice[part] as Array)[i]) if voice.has(part) else 1.0 + String(line.say).length() * 0.065
		var ends := clock() + length + 0.5
		if not (line["do"] as Array).is_empty():
			await wait(1.2)
		for step: Array in line["do"]:
			await _do(step)
		await wait(ends - clock())
	print("VIDEO DONE %.3f" % clock())
	get_tree().quit()


## Puts every spender of the class on the bar, starting at key 1.
func _slot_every_spender() -> void:
	var kinds := c.pool_kinds()
	var l := Loadout.from_list(c.class_data.default_loadout)
	# The first one keeps its key (6); the others take the skill keys from 3.
	var key := 2
	for f: String in c.class_data.pool:
		if (c.pool[f] as AbilityData).is_spender() and not l.slots.has(f):
			l.place(key, f, kinds)
			key += 1 if key != 4 else 5
	c.apply_loadout(l)


func reset() -> void:
	for id: StringName in c._follow_zones.keys():
		c.end_follow_zone(id)
	for e in pack:
		e.auras.clear()
		e.dots.clear()
		e.health = e.max_health
		e.external_velocity = Vector3.ZERO
		e._pull_remaining = 0.0
		_place(e, homes[e])
	p.auras.clear()
	p.health = p.max_health
	c.slate.clear()
	_stand(Vector3(0, 0.3, 2), Vector3(0, 0, -8))
	p.targeting.set_target(front())
	await wait(0.1)


## Dummies walk back to where they started, so moving one also moves its home.
func _place(e: EnemyBase, at: Vector3) -> void:
	e.global_position = at
	e.spawn_position = at


func front() -> EnemyBase:
	var best: EnemyBase = null
	for e in pack:
		if best == null or e.global_position.distance_to(Vector3(0, 0, -6)) < best.global_position.distance_to(Vector3(0, 0, -6)):
			best = e
	return best


func _stand(at: Vector3, look_at: Vector3) -> void:
	p.global_position = at
	var to := look_at - at
	p.camera_yaw = atan2(-to.x, -to.z)
	p.rotation.y = p.camera_yaw
	p.camera_pitch = -0.42
	p.zoom = 9.0


func _do(step: Array) -> void:
	match String(step[0]):
		"wait":
			await wait(float(step[1]))
		"fill":
			c.slate.clear()
			for i in range(1, step.size()):
				c.slate.carve(StringName(step[i]))
				await wait(0.45)
			await wait(0.8)
		"use":
			await _use(StringName(step[1]))
		"walk":
			Input.action_press(StringName(step[1]))
			await wait(float(step[2]))
			Input.action_release(StringName(step[1]))
		"look":
			p.camera_pitch = float(step[1])
			p.zoom = float(step[2])
		"soak":
			for e in pack:
				e.apply_soaked(30.0)
		"near":
			_stand(front().global_position + Vector3(0, 0.3, 3.0), front().global_position)
		"far":
			_stand(front().global_position + Vector3(0, 0.3, 14.0), front().global_position)
			p.zoom = 11.0
			p.camera_pitch = -0.27
		"middle":
			_stand(front().global_position + Vector3(0, 0.3, 1.8), front().global_position)
			for i in pack.size():
				var angle := TAU * (i + 0.5) / pack.size()
				_place(pack[i], p.global_position + Vector3(sin(angle) * 3.2, -0.3, cos(angle) * 3.2))
		"line":
			_stand(Vector3(0, 0.3, 1.0), Vector3(0, 0, -8))
			for i in pack.size():
				_place(pack[i], Vector3(0, 0, -4.0 - i * 2.2))
			p.targeting.set_target(pack[0])
			p.camera_pitch = -0.36
		"low":
			front().health = front().max_health * 0.3
		"ally":
			var at := ally.global_position
			_stand(at + Vector3(4, 0.3, 6), at)
			c.cast_point = at
			p.targeting.set_target(null)
		"hurt":
			p.health = p.max_health * float(step[1])
			ally.revive(float(step[1]))


## Presses the spender. Aimed and placed ones go where the camera looks.
func _use(id: StringName) -> void:
	c.cooldowns.reset_all()
	c._set_resource(c.resource_max())
	var a := c.ability(id)
	c.cast_point = p.targeting.current_target.global_position if p.targeting.current_target != null else ally.global_position
	var why := c._check_use(a, p.targeting.current_target)
	if why != "":
		print("FAIL %s refused: %s" % [id, why])
		return
	c._execute(a, p.targeting.current_target)
	await wait(0.2)


# ---------------------------------------------------------------- overlay

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	_card = _panel(Vector2(24, 170), Vector2(400, 0), 0.86)
	_card_box = _card.get_child(0) as VBoxContainer
	_slide = _panel(Vector2(300, 200), Vector2(1000, 330), 0.95)
	_slide_box = _slide.get_child(0) as VBoxContainer
	var back := _panel(Vector2(330, 16), Vector2(940, 84), 0.86)
	_caption = _text("", 24, Color.WHITE)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.get_child(0).add_child(_caption)


func _panel(at: Vector2, size: Vector2, alpha: float) -> PanelContainer:
	var panel := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.06, 0.07, 0.1, alpha)
	look.border_color = Color(GOLD, 0.6)
	look.set_border_width_all(2)
	look.set_corner_radius_all(10)
	look.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", look)
	panel.position = at
	panel.custom_minimum_size = size
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return panel


func _text(what: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = what
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _show(line: Dictionary) -> void:
	_caption.text = line.say
	for box: Container in [_card_box, _slide_box]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	_card.visible = line.has("spender")
	_slide.visible = line.has("rows")
	if _slide.visible:
		_slide_box.add_child(_text(line.head, 44, GOLD))
		for row: Dictionary in line.rows:
			_slide_box.add_child(_rune_row(row.get("runes", []), row.text, 58, 28))
	if _card.visible:
		var a := c.ability(StringName(line.spender))
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		var icon := AbilityIcon.new()
		icon.custom_minimum_size = Vector2(72, 72)
		icon.ability = a
		top.add_child(icon)
		top.add_child(_text(a.display_name, 30, GOLD))
		_card_box.add_child(top)
		_card_box.add_child(_text("Use it when", 17, Color(0.7, 0.75, 0.85)))
		_card_box.add_child(_text(line.when, 23, Color.WHITE))
		_card_box.add_child(_rune_row(line.runes, "", 44, 20))
		_card_box.add_child(_text(line.pattern, 21, Color(0.8, 0.92, 1.0)))
	# Wrapped text only knows its height once it has a width, so shrink the panels a moment later.
	for i in 2:
		await get_tree().process_frame
		for panel: Control in [_card, _slide, _caption.get_parent().get_parent()]:
			panel.reset_size()


## Rune boxes like the ones on the Slate, then a sentence.
func _rune_row(runes: Array, words: String, box_size: int, font: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for r: String in runes:
		var box := Panel.new()
		box.custom_minimum_size = Vector2(box_size, box_size)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var look := StyleBoxFlat.new()
		var owner_class := _combat_with(StringName(r))
		look.bg_color = owner_class.rune_color(StringName(r))
		look.set_corner_radius_all(8)
		box.add_theme_stylebox_override("panel", look)
		var letter := _text(owner_class.rune_letter(StringName(r)), roundi(box_size * 0.45), Color.BLACK)
		owner_class.free()
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(letter)
		row.add_child(box)
	if words != "":
		row.add_child(_text(("  " if not runes.is_empty() else "") + words, font, Color.WHITE))
	return row


## A throwaway combat node of the class that carves this rune, for its colours and letters.
func _combat_with(r: StringName) -> ClassCombat:
	for id: StringName in ClassData.IDS:
		var data := ClassData.of(id)
		if r in data.rune_types:
			return data.combat_script.new() as ClassCombat
	return ClassCombat.new()
