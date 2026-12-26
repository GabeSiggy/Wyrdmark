class_name TrainingTutorial
extends Node3D
## The first-time tutorial in the Training Yard (settings spec S16 to S19): a panel with one
## instruction at a time, a beacon where a step needs a place, practice telegraphs that never hurt,
## and a Casting Dummy to interrupt. Steps live in res://data/ui/tutorial.tres; the logic that
## moves between them is TutorialTracker.

var data: TutorialData
var tracker: TutorialTracker
var player: Player
var hud: Hud

var _layer: CanvasLayer
var _panel: PanelContainer
var _title: Label
var _text: Label
var _beacon: Node3D
var _casting_dummy: TrainingDummy = null
var _last_yaw: float = 0.0
var _turned: float = 0.0
var _practice_timer: float = 0.0
var _practice: Telegraph = null
var _flash_time: float = 0.0


func setup(p_player: Player, p_hud: Hud) -> void:
	player = p_player
	hud = p_hud


func _ready() -> void:
	data = load("res://data/ui/tutorial.tres") as TutorialData
	tracker = TutorialTracker.new(data.steps)
	tracker.step_changed.connect(_on_step_changed)
	tracker.finished.connect(_on_finished)
	_build_panel()
	_build_beacon()
	player.combat.ability_used.connect(_on_ability_used)
	hud.tooltip_shown.connect(func() -> void: tracker.notify("tooltip"))
	Settings.menu_opened.connect(func() -> void: tracker.notify("menu"))
	Settings.tutorial_changed.connect(_on_tutorial_changed)
	Settings.changed.connect(_refresh_text)
	Settings.device_changed.connect(func(_pad: bool) -> void: _refresh_text())
	# Not while playing online: its practice shapes and dummy exist only on one screen.
	if Settings.tutorial_active() and not Net.is_online():
		start()
	else:
		_set_visible(false)


func start() -> void:
	_set_visible(true)
	tracker.start()


func stop() -> void:
	tracker.stop()
	_set_visible(false)
	_clear_step_props()


func _set_visible(on: bool) -> void:
	_panel.visible = on
	_beacon.visible = on and current_marker() != null


func _on_tutorial_changed() -> void:
	if Settings.tutorial_active() and not Net.is_online():
		start()
	else:
		stop()


# ---------------------------------------------------------------- building

func _build_panel() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 11
	add_child(_layer)
	var top := CenterContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 128
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(top)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.12, 0.92)
	sb.border_color = Color(0.4, 0.9, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.custom_minimum_size = Vector2(620, 0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_panel)
	var col := VBoxContainer.new()
	_panel.add_child(col)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 15)
	_title.add_theme_color_override("font_color", Color(0.5, 0.95, 1.0))
	col.add_child(_title)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_text.custom_minimum_size = Vector2(590, 0)
	_text.add_theme_font_size_override("font_size", 19)
	col.add_child(_text)


func _build_beacon() -> void:
	_beacon = Node3D.new()
	add_child(_beacon)
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 14.0
	col.mesh = cyl
	col.position.y = 7.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.4, 0.95, 1.0, 0.28)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	col.material_override = mat
	_beacon.add_child(col)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = data.reach_radius - 0.25
	torus.outer_radius = data.reach_radius
	ring.mesh = torus
	ring.scale = Vector3(1, 0.2, 1)
	ring.position.y = 0.1
	ring.material_override = Greybox.material(Color(0.4, 0.95, 1.0), 2.0)
	_beacon.add_child(ring)
	_beacon.visible = false


# ---------------------------------------------------------------- text

func current_marker() -> Variant:
	var m: Variant = tracker.current().get("marker", null)
	return m if m is Vector3 else null


func _lookup(token: String) -> String:
	var combat := player.combat
	if token.begins_with("key:"):
		return Settings.key_for(StringName(token.trim_prefix("key:")))
	if token.begins_with("slotkey:"):
		var i := int(token.trim_prefix("slotkey:"))
		return Settings.key_for(ClassCombat.SLOT_ACTIONS[clampi(i, 0, ClassCombat.SLOT_ACTIONS.size() - 1)])
	if token.begins_with("slot:"):
		var i := int(token.trim_prefix("slot:"))
		return combat.abilities[i].display_name if i < combat.abilities.size() and combat.abilities[i] != null else "?"
	if token.begins_with("kindkey:") or token.begins_with("kind:"):
		var i := combat.slot_of_kind(StringName(token.get_slice(":", 1)))
		if i < 0:
			return "?"
		return combat.abilities[i].display_name if token.begins_with("kind:") else Settings.key_for(ClassCombat.SLOT_ACTIONS[i])
	if token == "spender" or token == "spenderkey":
		var s := spender_slot()
		if s < 0:
			return "?"
		return combat.abilities[s].display_name if token == "spender" else Settings.key_for(ClassCombat.SLOT_ACTIONS[s])
	return ""


## The first bar slot whose ability spends the Rune Slate.
func spender_slot() -> int:
	for i in player.combat.abilities.size():
		if player.combat.abilities[i] != null and player.combat.abilities[i].is_spender():
			return i
	return -1


func _refresh_text() -> void:
	if not tracker.active:
		return
	_title.text = "TUTORIAL   %s   (Esc > Tutorial to skip)" % tracker.progress_text()
	_text.text = TutorialTracker.fill(String(tracker.current().get("text", "")), _lookup)


func _on_step_changed(_index: int) -> void:
	_clear_step_props()
	_turned = 0.0
	_last_yaw = player.camera_yaw
	_practice_timer = 0.5
	var m: Variant = current_marker()
	_beacon.visible = m != null
	if m != null:
		_beacon.global_position = m
	if tracker.goal() == "interrupt":
		_spawn_casting_dummy()
	if tracker.index > 0:
		_flash_time = data.done_flash_seconds
		Fx.floating_text(get_parent(), player.center() + Vector3(0, 1.6, 0), "Well done!", Color(0.5, 1.0, 0.7), true)
	_refresh_text()


func _on_finished() -> void:
	_clear_step_props()
	_set_visible(false)
	Settings.finish_tutorial()
	Game.announce("Tutorial complete! Good luck in Saltgrave Barrow.", Color(0.5, 1.0, 0.7))


func _clear_step_props() -> void:
	if _practice != null and is_instance_valid(_practice):
		_practice.cancel()
	_practice = null
	# The Casting Dummy stays in the yard (you may still be targeting it); it just stops casting.
	if _casting_dummy != null and is_instance_valid(_casting_dummy):
		_casting_dummy.cancel_cast()


# ---------------------------------------------------------------- checks

func _on_ability_used(a: AbilityData) -> void:
	if not tracker.active:
		return
	var slot := player.combat.slot_of(a.id)
	if a.is_spender() and tracker.notify("spender"):
		return
	if tracker.notify("kind:" + a.slot_kind):
		return
	tracker.notify("slot:%d" % slot)


## Rest ends at once when you're already full, so the key press out of combat counts too.
func _input(event: InputEvent) -> void:
	if tracker.active and tracker.goal() == "rest" and event.is_action_pressed(&"rest") and not player.in_combat():
		tracker.notify("rest")


func _process(delta: float) -> void:
	if not tracker.active or player == null:
		return
	tracker.tick(delta)
	if not tracker.active:
		return
	if _needs_empty_slot(tracker.goal()):
		tracker.notify(tracker.goal())
		return
	match tracker.goal():
		"reach":
			var m: Variant = current_marker()
			if m != null:
				var to: Vector3 = (m as Vector3) - player.global_position
				to.y = 0.0
				if to.length() <= data.reach_radius:
					tracker.notify("reach")
		"look":
			_turned += absf(angle_difference(_last_yaw, player.camera_yaw))
			_last_yaw = player.camera_yaw
			if _turned >= data.look_radians:
				tracker.notify("look")
		"jump":
			if not player.is_on_floor() and player.velocity.y > 1.0:
				tracker.notify("jump")
		"target":
			if player.targeting.current_target != null:
				tracker.notify("target")
		"rest":
			if player.auras.has(&"resting"):
				tracker.notify("rest")
		"dodge":
			_tick_practice(delta)
		"interrupt":
			_tick_casting_dummy()


## Loadouts can leave a slot empty. A step that needs one skips itself, so nobody gets stuck.
func _needs_empty_slot(goal: String) -> bool:
	if goal == "spender":
		return spender_slot() < 0
	if goal == "interrupt":
		return player.combat.slot_of_kind(&"interrupt") < 0
	if goal.begins_with("kind:"):
		return player.combat.slot_of_kind(StringName(goal.trim_prefix("kind:"))) < 0
	var slot := -1
	if goal.begins_with("slot:"):
		slot = int(goal.trim_prefix("slot:"))
	return slot >= 0 and (slot >= player.combat.abilities.size() or player.combat.abilities[slot] == null)


## Drops a harmless telegraph under the player every few seconds until they step out of one.
func _tick_practice(delta: float) -> void:
	if _practice != null and is_instance_valid(_practice):
		return
	_practice_timer -= delta
	if _practice_timer > 0.0:
		return
	_practice_timer = data.practice_gap
	var at := player.global_position
	at.y = 0.0
	_practice = Telegraph.circle(get_parent(), at, data.practice_radius, data.practice_seconds, _on_practice_done)


func _on_practice_done(t: Telegraph) -> void:
	_practice = null
	if t.contains(player.global_position):
		Fx.floating_text(get_parent(), player.center() + Vector3(0, 1.4, 0), "Hit! (no damage in practice)", Color(1.0, 0.6, 0.4), true)
	else:
		Fx.floating_text(get_parent(), player.center() + Vector3(0, 1.4, 0), "Dodged!", Color(0.5, 1.0, 0.7), true)
		tracker.notify("dodge")


func _spawn_casting_dummy() -> void:
	if _casting_dummy != null and is_instance_valid(_casting_dummy):
		_casting_dummy.auras.remove(&"locked_out")
		return
	var d := TrainingDummy.new()
	d.display_name = "Casting Dummy"
	d.body_color = Color(0.55, 0.45, 0.75)
	get_parent().add_child(d)
	d.global_position = data.casting_dummy_position
	d.spawn_position = data.casting_dummy_position
	d.face_toward(player.global_position)
	_casting_dummy = d


## Keeps the dummy casting a harmless practice spell; an interrupt locks it out, which finishes the step.
func _tick_casting_dummy() -> void:
	var d := _casting_dummy
	if d == null or not is_instance_valid(d):
		return
	if d.auras.has(&"locked_out"):
		tracker.notify("interrupt")
		return
	if not d.is_casting():
		d.start_cast("Practice Bolt", data.cast_seconds, true, func() -> void: pass)
