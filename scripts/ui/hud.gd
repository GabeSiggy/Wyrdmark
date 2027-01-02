class_name Hud
extends CanvasLayer
## The on-screen interface, built in code: unit frames, action bar, cast bar, Rune Slate,
## reticle, messages, damage meter, run tracker, help and loot windows.

const SLOT_SIZE := 64
## The movement slot (Shift) is a small icon beside the bars, not a full slot (Gabriel, 2026-12-24).
const SMALL_SLOT_SIZE := 40
## Action bar rows, bottom first: the 1-6 rotation row, then the cooldown row (Q R T F G).
const BAR_ROWS: Array = [[0, 1, 2, 3, 4, 5], [6, 7, 9, 10, 11]]
const MOVEMENT_SLOT := 8
## The four-spell trial's only row (specs/four-spells).
const FOUR_ROWS: Array = [[0, 1, 2, 3]]
## Screen height the bag leaves free: 120 below it, and its border and a little air above.
const BAG_MARGIN := 160.0
## Height of the Tally and the action bars under it. Loot and the end-of-run screen stay above.
const BARS_HEIGHT := 338.0
## Your health and resource, in one block right above the buttons (health bars spec HB4).
const VITALS_SIZE := Vector2(414, 43)
## What sits above them moves up by this much.
const VITALS_ROOM := 48

## The player hovered a bar slot and its tooltip showed (the tutorial listens).
signal tooltip_shown

var player: Player
var combat: ClassCombat
var run: Node = null  # DungeonRun when inside Saltgrave Barrow

var _root: Control
var _player_hp: ProgressBar
var _player_hp_text: Label
var _player_mana: ProgressBar
var _player_mana_text: Label
var _player_title: Label
var _hp_fill: StyleBoxFlat
var _help_text: RichTextLabel
var _player_auras: Label
var _target_panel: PanelContainer
var _target_name: Label
var _target_hp: ProgressBar
var _target_hp_text: Label
var _target_cast: ProgressBar
var _target_cast_text: Label
var _target_auras: Label
## "Attacking: you" and the threat warning (group roles spec G11).
var _target_threat: Label
## Party frames under the player frame (group roles spec G10): one row per other party member.
var _party_box: VBoxContainer
var _party_rows: Array[Dictionary] = []
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_hp: ProgressBar
var _boss_info: Label
var _cast_bar: ProgressBar
var _cast_text: Label
var _slate_boxes: Array[Panel] = []
var _slate_letters: Array[Label] = []
var _slate_hint: Label
var _spine: SpineMeter
var _charges: ChargeMeter
var _row: ReiverMeter
var _saplings: SaplingMeter
var _stone: StoneSight
## The hard hit's small button in the four-spell trial, empty otherwise.
var _hard_hit: Dictionary = {}
var _slots: Array[Dictionary] = []
var _reticle: Label
var _announce: Label
var _announce_time: float = 0.0
var _error: Label
var _error_time: float = 0.0
var _log: Label
var _log_lines: Array[String] = []
var _meter: Label
var _tracker: Label
var _help: PanelContainer
var _prompt: Label
var _death: PanelContainer
var _death_text: Label
var _loot: PanelContainer
var _loot_text: RichTextLabel
var _tooltip: PanelContainer
var _tooltip_text: RichTextLabel
var _bag: PanelContainer
var _bag_scroll: ScrollContainer
var _bag_text: RichTextLabel
var _loot_until: float = 0.0


func _ready() -> void:
	layer = 10
	add_to_group(&"hud")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_player_frame()
	_build_vitals()
	_build_target_frame()
	_build_boss_frame()
	_build_center()
	_build_side_panels()
	_build_help()
	_build_death()
	_build_loot()
	_build_bag()
	compass = TownCompass.new()
	_root.add_child(compass)
	add_child(WardrobePanel.new())
	Game.announced.connect(_on_announce)
	Game.log_line.connect(_on_log)


func bind(p: Player, show_help: bool = true) -> void:
	_help.visible = show_help and Settings.data.show_help_on_start
	player = p
	compass.player = p
	combat = p.combat
	combat.error.connect(_on_error)
	_build_action_bar()
	_build_windows()
	_player_title.text = combat.class_title
	_player_title.add_theme_color_override("font_color", Game.class_look(combat.class_id)["ui"])
	var fill := _player_mana.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = combat.resource_color()
	_help_text.text = help_bbcode()
	combat.loadout_changed.connect(_refresh_help)
	Settings.changed.connect(_refresh_help)
	player.died.connect(func() -> void: _death.visible = true)
	player.respawned.connect(func() -> void: _death.visible = false)


# ---------------------------------------------------------------- building

func _panel(pos: Vector2, size: Vector2, anchor: int = Control.PRESET_TOP_LEFT) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.1, 0.78)
	sb.border_color = Color(0.45, 0.55, 0.7, 0.8)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(p)
	p.custom_minimum_size = size
	_place(p, anchor, pos)
	return p


## Remembers where a control sits relative to a screen corner or edge; _layout() applies it.
var _placed: Array = []


func _place(c: Control, anchor: int, offset: Vector2) -> void:
	var a := Vector2.ZERO
	match anchor:
		Control.PRESET_CENTER_TOP:
			a = Vector2(0.5, 0.0)
		Control.PRESET_TOP_RIGHT:
			a = Vector2(1.0, 0.0)
		Control.PRESET_BOTTOM_LEFT:
			a = Vector2(0.0, 1.0)
		Control.PRESET_BOTTOM_RIGHT:
			a = Vector2(1.0, 1.0)
		Control.PRESET_CENTER_BOTTOM:
			a = Vector2(0.5, 1.0)
		Control.PRESET_CENTER:
			a = Vector2(0.5, 0.5)
	_placed.append([c, a, offset])


func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	_fit_scroll(_bag_scroll, _bag_text, vp.y - BAG_MARGIN)
	for entry in _placed:
		var c: Control = entry[0]
		var a: Vector2 = entry[1]
		var off: Vector2 = entry[2]
		if c is PanelContainer:
			# Panels only grow by themselves. Without this a long bag or log leaves an empty box behind.
			c.reset_size()
		var pos := vp * a + off
		# Keep bottom-anchored panels growing upward.
		if a.y >= 1.0 and c is PanelContainer:
			pos.y = vp.y + off.y - c.size.y + 0.0
		# The town compass has the top middle to itself (town-compass spec TC6).
		if c == _target_panel and compass.visible:
			pos.y += compass.tuning.target_frame_shift
		c.position = pos


## Puts a long text in a panel with a scroll box, so it can't grow past the screen.
func _scroll_box(panel: PanelContainer, text: RichTextLabel) -> ScrollContainer:
	text.scroll_active = false
	# PASS, so the mouse wheel reaches the scroll box around it.
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	# At the end of the list the wheel stops here instead of zooming the camera behind it.
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events = false
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	scroll.add_child(text)
	return scroll


## As tall as its text, up to max_height. The 16 is room for the scroll bar.
func _fit_scroll(scroll: ScrollContainer, text: RichTextLabel, max_height: float) -> void:
	var wanted := text.get_combined_minimum_size()
	scroll.custom_minimum_size = Vector2(wanted.x + 16, minf(wanted.y, max_height))


func _bar(color: Color, height: float = 18.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(0, height)
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.1, 0.12, 0.9)
	bg.set_corner_radius_all(3)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _label(text: String = "", size: int = 15, color: Color = Color(0.92, 0.94, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _overlay_label(bar: ProgressBar) -> Label:
	var l := _label("", 13)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	return l


func _build_player_frame() -> void:
	var p := _panel(Vector2(16, 16), Vector2(300, 0))
	var v := VBoxContainer.new()
	p.add_child(v)
	_player_title = _label("", 17, Color(0.7, 0.85, 1.0))
	v.add_child(_player_title)
	_player_auras = _label("", 13, Color(0.8, 0.9, 1.0))
	_player_auras.autowrap_mode = TextServer.AUTOWRAP_WORD
	_player_auras.custom_minimum_size = Vector2(280, 0)
	v.add_child(_player_auras)
	_party_box = VBoxContainer.new()
	_party_box.visible = false
	v.add_child(_party_box)
	_party_box.add_child(_label("Party", 13, Color(1.0, 0.85, 0.5)))
	for i in 4:
		var row := HBoxContainer.new()
		var nm_label := _label("", 13)
		nm_label.custom_minimum_size = Vector2(110, 0)
		row.add_child(nm_label)
		var bar := _bar(Color(0.2, 0.75, 0.3), 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var text := _overlay_label(bar)
		text.add_theme_font_size_override("font_size", 11)
		row.add_child(bar)
		_party_box.add_child(row)
		_party_rows.append({"row": row, "name": nm_label, "bar": bar, "text": text})


## Your health, right above the buttons where you look in a fight, and your resource under it.
func _build_vitals() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_hp = _bar(HP_COLOR, 24)
	_hp_fill = _player_hp.get_theme_stylebox("fill") as StyleBoxFlat
	_player_hp_text = _overlay_label(_player_hp)
	_player_hp_text.add_theme_font_size_override("font_size", 16)
	v.add_child(_player_hp)
	_player_mana = _bar(Color(0.25, 0.45, 0.95), 16)
	_player_mana_text = _overlay_label(_player_mana)
	_player_mana_text.add_theme_font_size_override("font_size", 12)
	v.add_child(_player_mana)
	_place(v, Control.PRESET_CENTER_BOTTOM, Vector2(-VITALS_SIZE.x / 2.0 - 3.0, -bar_rows().size() * (SLOT_SIZE + 6) - 14 - VITALS_SIZE.y - 6))
	v.size = VITALS_SIZE
	_root.add_child(v)


func _build_target_frame() -> void:
	_target_panel = _panel(Vector2(-170, 16), Vector2(340, 0), Control.PRESET_CENTER_TOP)
	var v := VBoxContainer.new()
	_target_panel.add_child(v)
	_target_name = _label("", 17, Color(1.0, 0.85, 0.7))
	v.add_child(_target_name)
	_target_hp = _bar(Color(0.8, 0.25, 0.2), 20)
	_target_hp_text = _overlay_label(_target_hp)
	v.add_child(_target_hp)
	_target_cast = _bar(Color(0.95, 0.7, 0.2), 14)
	_target_cast_text = _overlay_label(_target_cast)
	v.add_child(_target_cast)
	_target_auras = _label("", 13, Color(0.7, 0.85, 1.0))
	v.add_child(_target_auras)
	_target_threat = _label("", 13, Color(1.0, 0.8, 0.6))
	v.add_child(_target_threat)


func _build_boss_frame() -> void:
	_boss_panel = _panel(Vector2(-260, 150), Vector2(520, 0), Control.PRESET_CENTER_TOP)
	var v := VBoxContainer.new()
	_boss_panel.add_child(v)
	_boss_name = _label("", 18, Color(1.0, 0.75, 0.4))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_boss_name)
	_boss_hp = _bar(Color(0.7, 0.15, 0.15), 16)
	v.add_child(_boss_hp)
	_boss_info = _label("", 14, Color(0.9, 0.9, 0.95))
	_boss_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_boss_info)
	_boss_panel.visible = false


## The rows of keys on the bar in the version being played.
static func bar_rows() -> Array:
	return FOUR_ROWS if FourSpells.on else BAR_ROWS


## Where slot i sits on the bar and how big it is: two stacked rows of full slots, and the
## movement slot as a small icon to the left of the bottom row.
static func slot_rect(i: int) -> Rect2:
	var step := SLOT_SIZE + 6
	var width: float = (bar_rows()[0] as Array).size() * step
	if i == MOVEMENT_SLOT:
		return Rect2(Vector2(-SMALL_SLOT_SIZE - 12, (bar_rows().size() - 1) * step + SLOT_SIZE - SMALL_SLOT_SIZE), Vector2(SMALL_SLOT_SIZE, SMALL_SLOT_SIZE))
	for r in bar_rows().size():
		var row: Array = bar_rows()[r]
		var col := row.find(i)
		if col >= 0:
			var x := (width - row.size() * step) / 2.0 + col * step
			var y := (bar_rows().size() - 1 - r) * step
			return Rect2(Vector2(x, y), Vector2(SLOT_SIZE, SLOT_SIZE))
	return Rect2(Vector2.ZERO, Vector2(SLOT_SIZE, SLOT_SIZE))


func _build_action_bar() -> void:
	var count := combat.abilities.size()
	var step := SLOT_SIZE + 6
	var width: float = (bar_rows()[0] as Array).size() * step
	var bar := Control.new()
	_place(bar, Control.PRESET_CENTER_BOTTOM, Vector2(-width / 2.0, -bar_rows().size() * step - 14))
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	for i in count:
		var rect := slot_rect(i)
		var small := i == MOVEMENT_SLOT
		var s := _make_slot(rect, small)
		var slot := s["panel"] as Panel
		slot.visible = FourSpells.is_open(i)
		slot.gui_input.connect(_bar_slot_input.bind(i))
		bar.add_child(slot)
		var idx := i
		slot.mouse_entered.connect(func() -> void: _show_tooltip(idx))
		slot.mouse_exited.connect(func() -> void: _tooltip.visible = false)
		_slots.append(s)
	if FourSpells.on:
		# The hard hit sits on the other side of the spells from the movement key (four-spells FS13).
		var move := slot_rect(MOVEMENT_SLOT)
		_hard_hit = _make_slot(Rect2(Vector2(width + 6, move.position.y), move.size), true)
		(_hard_hit["icon"] as AbilityIcon).ability = FourSpells.tuning().hard_hit
		(_hard_hit["key"] as Label).text = "RMB"
		(_hard_hit["panel"] as Panel).tooltip_text = FourSpells.tuning().hard_hit.tooltip
		bar.add_child(_hard_hit["panel"] as Panel)
	_build_tooltip()

	# Cast bar
	_cast_bar = _bar(Color(1.0, 0.85, 0.3), 18)
	_place(_cast_bar, Control.PRESET_CENTER_BOTTOM, Vector2(-160, -bar_rows().size() * (SLOT_SIZE + 6) - 50 - VITALS_ROOM))
	_cast_bar.size = Vector2(320, 18)
	_cast_text = _overlay_label(_cast_bar)
	_root.add_child(_cast_bar)
	# Rune Slate
	var slate := Control.new()
	_place(slate, Control.PRESET_CENTER_BOTTOM, Vector2(-75, -bar_rows().size() * (SLOT_SIZE + 6) - 114 - VITALS_ROOM))
	slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(slate)
	for i in RuneSlate.SIZE:
		var box := Panel.new()
		box.size = Vector2(44, 44)
		box.position = Vector2(i * 52, 0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.15, 0.15, 0.18, 0.85)
		sb.border_color = Color(0.6, 0.6, 0.7)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(22)
		box.add_theme_stylebox_override("panel", sb)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slate.add_child(box)
		var letter := _label("", 18)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(letter)
		_slate_boxes.append(box)
		_slate_letters.append(letter)
	_slate_hint = _label("", 13, Color(0.85, 0.85, 1.0))
	_slate_hint.position = Vector2(-125, -22)
	_slate_hint.size = Vector2(400, 20)
	_slate_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slate.add_child(_slate_hint)
	# The trial Knight's scale sits where the slots are (balance-knight spec BK5).
	_spine = SpineMeter.new()
	_spine.position = Vector2(75 - SpineMeter.SIZE.x * 0.5, -34)
	_spine.visible = false
	slate.add_child(_spine)
	# The trial Stormcaller's charges sit there too (four-spells FS7).
	_charges = ChargeMeter.new()
	_charges.position = Vector2(75, 6)
	_charges.visible = false
	slate.add_child(_charges)
	_saplings = SaplingMeter.new()
	_saplings.position = Vector2(75, 6)
	_saplings.visible = false
	slate.add_child(_saplings)
	_row = ReiverMeter.new()
	_row.position = Vector2(75, 6)
	_row.visible = false
	slate.add_child(_row)


## One empty button of the bar, with its parts.
func _make_slot(rect: Rect2, small: bool) -> Dictionary:
	var slot := Panel.new()
	slot.size = rect.size
	slot.position = rect.position
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.16, 0.9)
	sb.border_color = Color(0.5, 0.6, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	slot.add_theme_stylebox_override("panel", sb)
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := AbilityIcon.new()
	icon.position = Vector2(4, 4)
	icon.size = rect.size - Vector2(8, 8)
	slot.add_child(icon)
	var key := _label("", 11 if small else 14, Color(1.0, 0.9, 0.5))
	key.position = Vector2(-3, -4)
	var key_back := StyleBoxFlat.new()
	key_back.bg_color = Color(0.03, 0.04, 0.06, 0.85)
	key_back.set_corner_radius_all(4)
	key_back.content_margin_left = 3
	key_back.content_margin_right = 3
	key.add_theme_stylebox_override("normal", key_back)
	slot.add_child(key)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.position = Vector2.ZERO
	shade.size = Vector2(rect.size.x, 0)
	slot.add_child(shade)
	var cd := _label("", 14 if small else 20, Color.WHITE)
	cd.set_anchors_preset(Control.PRESET_FULL_RECT)
	cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slot.add_child(cd)
	return {"panel": slot, "style": sb, "icon": icon, "key": key, "shade": shade, "cd": cd, "size": rect.size.x}


## Right-click a button on the bar to choose what goes there (ability-screen spec U15).
func _bar_slot_input(event: InputEvent, i: int) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		_tooltip.visible = false
		loadout_screen.open_on(i)
		get_viewport().set_input_as_handled()


## A solid panel for ability tooltips (settings spec S12), shown above the hovered slot.
func _build_tooltip() -> void:
	_tooltip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.96)
	sb.border_color = Color(0.55, 0.65, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	_tooltip.add_theme_stylebox_override("panel", sb)
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_text = RichTextLabel.new()
	_tooltip_text.bbcode_enabled = true
	_tooltip_text.fit_content = true
	_tooltip_text.scroll_active = false
	_tooltip_text.custom_minimum_size = Vector2(440, 0)
	_tooltip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_child(_tooltip_text)
	_tooltip.visible = false
	_root.add_child(_tooltip)


func _build_center() -> void:
	_stone = StoneSight.new()
	_stone.visible = false
	_root.add_child(_stone)
	_root.move_child(_stone, 0)
	_reticle = _label("+", 30, Color(1, 1, 1, 0.8))
	_place(_reticle, Control.PRESET_CENTER, Vector2(-9, -22))
	_root.add_child(_reticle)
	_announce = _label("", 26, Color(1.0, 0.85, 0.3))
	_place(_announce, Control.PRESET_CENTER_TOP, Vector2(-500, 250))
	_announce.size = Vector2(1000, 40)
	_announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce.autowrap_mode = TextServer.AUTOWRAP_WORD
	_root.add_child(_announce)
	_error = _label("", 18, Color(1.0, 0.35, 0.3))
	_place(_error, Control.PRESET_CENTER, Vector2(-300, 60))
	_error.size = Vector2(600, 30)
	_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_error)
	_prompt = _label("", 18, Color(0.9, 1.0, 0.8))
	_place(_prompt, Control.PRESET_CENTER, Vector2(-300, 100))
	_prompt.size = Vector2(600, 30)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_prompt)


func _build_side_panels() -> void:
	var lp := _panel(Vector2(16, -16), Vector2(350, 0), Control.PRESET_BOTTOM_LEFT)
	_log = _label("", 13, Color(0.85, 0.88, 0.95))
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD
	_log.custom_minimum_size = Vector2(330, 110)
	lp.add_child(_log)
	var mp := _panel(Vector2(-316, 16), Vector2(300, 0), Control.PRESET_TOP_RIGHT)
	_meter = _label("", 14)
	mp.add_child(_meter)
	var tp := _panel(Vector2(-316, 170), Vector2(300, 0), Control.PRESET_TOP_RIGHT)
	_tracker = _label("", 13)
	_tracker.autowrap_mode = TextServer.AUTOWRAP_WORD
	_tracker.custom_minimum_size = Vector2(280, 0)
	tp.add_child(_tracker)


func _refresh_help() -> void:
	_help_text.text = help_bbcode()


## The controls panel (H): short sections, keys in gold, few words (Gabriel, 2026-12-24: the old
## wall of text was hard to read). Keys come from the player's own bindings.
func help_bbcode() -> String:
	var k := func(action: StringName) -> String: return Settings.key_for(action)
	var t := "[color=#ffd770][b]CONTROLS[/b][/color]   [color=#8a93a6]%s hides this[/color]\n" % k.call(&"toggle_help")
	t += _help_table([
		["WASD", "Move"], ["Space", "Jump"],
		["Mouse", "Aim"], ["LMB", "Hold to attack"],
		["Wheel", "Zoom"], [k.call(&"toggle_action_camera"), "Free cursor"],
		["Esc", "Menu"], [k.call(&"toggle_perspective"), "Change view"],
		[k.call(&"interact"), "Interact"], [k.call(&"rest"), "Rest"],
	] + ([["RMB", "Stop a cast"]] if FourSpells.on else []))
	t += "\n[color=#ffd770][b]WINDOWS[/b][/color]\n"
	t += _help_table([
		[k.call(&"toggle_loadout"), "Abilities"], [k.call(&"toggle_bag"), "Bag"],
		[k.call(&"toggle_recipe_book"), "Recipes"], [k.call(&"toggle_wardrobe"), "Wardrobe"],
		[k.call(&"toggle_party"), "Party"], [k.call(&"toggle_results"), "Last results"],
	])
	t += "\n[color=#ffd770][b]%s[/b][/color]\n" % combat.class_title.to_upper()
	var passives: Array[String] = []
	for id in combat.passive_ids:
		var a := combat.ability(id)
		if a != null:
			passives.append(a.display_name)
	if not passives.is_empty():
		t += "[color=#8a93a6]Passives[/color]  %s\n" % ", ".join(passives)
	for line in combat.help_notes().split("\n", false):
		t += "• %s\n" % line
	t += "\n[color=#8a93a6]%s opens the admin panel (testing)[/color]" % k.call(&"admin_panel")
	return t


## Two key + action pairs per row.
func _help_table(rows: Array) -> String:
	var t := "[table=4]"
	for r: Array in rows:
		t += "[cell][color=#ffd770]%s[/color]  [/cell][cell]%s     [/cell]" % [r[0], r[1]]
	if rows.size() % 2 == 1:
		t += "[cell][/cell][cell][/cell]"
	return t + "[/table]\n"


func _build_help() -> void:
	_help = _panel(Vector2(16, 150), Vector2(340, 0))
	_help_text = RichTextLabel.new()
	_help_text.bbcode_enabled = true
	_help_text.fit_content = true
	_help_text.scroll_active = false
	_help_text.custom_minimum_size = Vector2(340, 0)
	_help_text.add_theme_font_size_override("normal_font_size", 15)
	_help_text.add_theme_font_size_override("bold_font_size", 15)
	_help_text.add_theme_color_override("default_color", Color(0.9, 0.92, 0.97))
	_help_text.add_theme_constant_override("line_separation", 3)
	_help_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.add_child(_help_text)


func _build_death() -> void:
	_death = _panel(Vector2(-200, -60), Vector2(400, 120), Control.PRESET_CENTER)
	_death_text = _label("You died.\nReturning to the last checkpoint...", 22, Color(1.0, 0.5, 0.5))
	_death_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death.add_child(_death_text)
	_death.visible = false


func _build_loot() -> void:
	_loot = _panel(Vector2(-260, -BARS_HEIGHT), Vector2(520, 0), Control.PRESET_CENTER_BOTTOM)
	_loot_text = RichTextLabel.new()
	_loot_text.bbcode_enabled = true
	_loot_text.fit_content = true
	_loot_text.custom_minimum_size = Vector2(500, 0)
	_loot_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot.add_child(_loot_text)
	_loot.visible = false


func _build_bag() -> void:
	_bag = _panel(Vector2(-476, -120), Vector2(460, 0), Control.PRESET_BOTTOM_RIGHT)
	_bag_text = RichTextLabel.new()
	_bag_text.bbcode_enabled = true
	_bag_text.fit_content = true
	_bag_text.custom_minimum_size = Vector2(440, 0)
	_bag_text.meta_clicked.connect(_on_bag_clicked)
	_bag_scroll = _scroll_box(_bag, _bag_text)
	_bag.visible = false
	Game.gear_changed.connect(func() -> void:
		if _bag.visible:
			_refresh_bag())


## WG2.1: clicking a gear line in the bag wears it.
func _on_bag_clicked(meta: Variant) -> void:
	var s := str(meta)
	if s.begins_with("equip:"):
		Game.equip_from_bag(int(s.trim_prefix("equip:")))
		_refresh_bag()


func _refresh_bag() -> void:
	var b := Game.bag
	var eq := Game.equipment
	var lines: Array[String] = ["[b]Worn gear[/b]  Gear score [b]%.1f[/b] (%d%% power)" % [eq.gear_score(), int(eq.power() * 100)]]
	for slot in Game.progression.slots:
		var w := eq.item_in(slot)
		lines.append("  [color=#9aa]%s:[/color] [color=%s]%s[/color] %d" % [slot, LootRoller.RARITY_COLORS.get(w.get("rarity", "White"), "#fff"), ShownNames.of(w.get("name", "-")), int(w.get("item_level", 0))])
		for text: String in [GearItem.rolls_text(w), GearItem.extras_text(w)]:
			if text != "":
				lines.append("      " + text)
	for text in Game.equipment.stats(Game.player_class).summary():
		lines.append("  " + text)
	lines.append("")
	lines.append("[b]Bag[/b]  %d / %d slots   (%s closes, click gear to wear it)" % [b.used(), b.slots, Settings.key_for(&"toggle_bag")])
	if b.items.is_empty():
		lines.append("[color=#9aa]Empty. Kill bosses in Saltgrave Barrow to fill it.[/color]")
	for i in b.items.size():
		var it := b.items[i]
		if it.get("kind") == "gear":
			var extras := GearItem.extras_text(it)
			lines.append("[url=equip:%d]%s[/url]%s%s" % [i, LootRoller.describe(it), Game.upgrade_tag(it), "  " + extras if extras != "" else ""])
			lines.append("      [color=#9aa]If you wear it:[/color] " + Game.compare_text(it))
		else:
			lines.append(LootRoller.describe(it))
	_bag_text.text = "\n".join(lines)


func show_loot(bbcode: String, seconds: float = 14.0) -> void:
	_loot_text.text = bbcode
	_loot.visible = true
	if _bag.visible:
		_refresh_bag()
	_loot_until = Game.time + seconds
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		# Newer loot restarted the clock: its own timer hides the panel.
		if Game.time >= _loot_until - 0.05:
			_loot.visible = false)


# ---------------------------------------------------------------- events

func _on_announce(text: String, color: Color) -> void:
	_announce.text = text
	_announce.add_theme_color_override("font_color", color)
	_announce_time = 3.5


func _on_error(text: String) -> void:
	_error.text = text
	_error_time = 1.5


func _on_log(text: String) -> void:
	_log_lines.append(text)
	while _log_lines.size() > 6:
		_log_lines.pop_front()
	_log.text = "\n".join(_log_lines)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_help"):
		_help.visible = not _help.visible
	elif event.is_action_pressed(&"clear_target") and _bag.visible:
		_bag.visible = false
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_results"):
		if results_screen.visible:
			results_screen.close()
		else:
			results_screen.show_last()
	elif event.is_action_pressed(&"toggle_bag"):
		_bag.visible = not _bag.visible
		if _bag.visible:
			_refresh_bag()


# ---------------------------------------------------------------- windows (build-discovery spec)

var loadout_screen: LoadoutScreen
var carving_panel: CarvingPanel
var recipe_book_panel: RecipeBookPanel
var results_screen: ResultsScreen
var compass: TownCompass


func _build_windows() -> void:
	# Dims the game around the ability screen, so the eye goes to the abilities.
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	_root.add_child(dim)
	loadout_screen = LoadoutScreen.new()
	_root.add_child(loadout_screen)
	loadout_screen.setup(combat)
	# The controls panel would stick out from under the window.
	loadout_screen.visibility_changed.connect(func() -> void:
		dim.visible = loadout_screen.visible
		_help.modulate.a = 0.0 if loadout_screen.visible else 1.0)
	carving_panel = CarvingPanel.new()
	_root.add_child(carving_panel)
	carving_panel.setup()
	carving_panel.closed.connect(func() -> void:
		if _bag.visible:
			_refresh_bag())
	recipe_book_panel = RecipeBookPanel.new()
	_root.add_child(recipe_book_panel)
	recipe_book_panel.setup()
	results_screen = ResultsScreen.new()
	_root.add_child(results_screen)
	results_screen.setup()
	results_screen.visibility_changed.connect(func() -> void:
		dim.visible = results_screen.visible
		if results_screen.visible:
			_loot.visible = false)


func open_carving_bench() -> void:
	carving_panel.open()


func toggle_recipe_book() -> void:
	recipe_book_panel.toggle()


func _show_tooltip(i: int) -> void:
	if combat == null:
		return
	var a := combat.abilities[i]
	# Long tooltips reach up over the Rune Slate, so draw on top of it.
	_tooltip.move_to_front()
	var size := Settings.tooltip_font_size()
	_tooltip_text.add_theme_font_size_override("normal_font_size", size)
	_tooltip_text.add_theme_font_size_override("bold_font_size", size)
	var key := Settings.key_for(ClassCombat.SLOT_ACTIONS[i])
	if a == null:
		_tooltip_text.text = "Nothing on %s. Right-click to choose an ability, or press %s for the whole screen." % [key, Settings.key_for(&"toggle_loadout")]
		_tooltip.visible = true
		_place_tooltip.call_deferred(i)
		return
	var info := "[font_size=%d][b][color=#%s]%s[/color][/b]   [color=#ffe680]%s[/color][/font_size]\n%s" % [size + 3, AbilityIcon.tint(a).to_html(false), a.display_name, key, LoadoutScreen.described(combat, a)]
	var bits := LoadoutScreen.cost_bits(combat, a)
	if not bits.is_empty():
		info += "\n[color=#9fb6d8]" + "   ".join(bits) + "[/color]"
	info += LoadoutScreen.pairs_line(combat, a)
	_tooltip_text.text = info
	_tooltip.visible = true
	_place_tooltip.call_deferred(i)
	tooltip_shown.emit()


## Above the hovered slot, kept inside the screen (after the text has been measured).
func _place_tooltip(i: int) -> void:
	_tooltip.reset_size()
	var slot := _slots[i]["panel"] as Control
	var vp := get_viewport().get_visible_rect().size
	var pos := slot.global_position + Vector2(slot.size.x * 0.5 - _tooltip.size.x * 0.5, -_tooltip.size.y - 12)
	pos.x = clampf(pos.x, 8.0, vp.x - _tooltip.size.x - 8.0)
	pos.y = maxf(pos.y, 8.0)
	_tooltip.position = pos


# ---------------------------------------------------------------- per frame

func _process(delta: float) -> void:
	if player == null:
		return
	_announce_time -= delta
	_announce.modulate.a = clampf(_announce_time, 0.0, 1.0)
	_error_time -= delta
	_error.modulate.a = clampf(_error_time, 0.0, 1.0)
	_layout()
	_update_player()
	_update_target()
	_update_bar()
	_update_slate()
	_update_meter()
	_update_prompt()
	_update_run()
	_reticle.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if player.targeting.reticle_target != null else Color(1, 1, 1, 0.7))


func _aura_text(auras: AuraSet, names: Dictionary) -> String:
	var parts: Array[String] = []
	for id in auras.ids():
		if names.has(id):
			var left := auras.remaining(id)
			var label: String = names[id]
			if id in Player.ABSORB_AURAS:
				label += " %d" % int(auras.value(id))
			if id == &"grave_chill" or id == VowEffects.BURNING:
				label += " x%d" % ceili(auras.value(id))
			parts.append("%s %ds" % [label, int(ceil(left))] if not is_inf(left) else label)
	return "  ".join(parts)


const HP_COLOR := Color(0.2, 0.75, 0.3)
const HP_LOW_COLOR := Color(0.9, 0.2, 0.15)
@onready var _feel := load("res://data/tuning/feel_tuning.tres") as FeelTuning
const PLAYER_AURAS := {
	&"storm_rush": "Swift water", &"storm_haste": "Quick lightning",
	&"soaked": "Soaked", &"mire_grip": "Mire Grip", &"tide_barrier": "Tide Barrier", &"rain_ward": "Rain Ward", &"maelstrom": "Maelstrom",
	&"stunned": "Stunned", &"rooted": "Rooted", &"silenced": "Silenced", &"grave_chill": "Grave Chill",
	&"bindrune_seal": "BINDING OATH (step on a grave or get healed!)", &"blood_scrawl": "Blood Scrawl", &"seers_blessing": "Seer's Blessing",
	&"judgment": "JUDGED (move or brace!)", &"chained": "CHAINED (run apart!)", &"strangled": "Strangled", &"resting": "Resting",
	&"bone_wall": "Bone Wall", &"bone_ward": "Bone Ward", &"bone_shield": "Bone shield", &"blood_mend": "Blood Mend",
	&"unquiet_rest": "SHADE (get healed!)", &"barkskin_ward": "Barkskin Ward", &"rowan_ward": "Rowan Ward",
	&"bleed": "Bleed", &"rot": "Rot (less healing)", &"sunder": "Sunder (more damage taken)", &"cc_immune": "CC immune",
	&"rune_shield": "Vow shield", &"storm_mantle": "Storm Mantle", &"bonewhirl": "Bonewhirl",
	&"dragged_under": "DRAGGED UNDER (a friend can hit the thrall)", &"dazzled": "Dazzled", &"lanternlight": "Lanternlight",
	&"lantern_leash": "YOU CARRY THE LIGHT", &"wisp_lantern": "Wisp lantern", &"name_stolen": "Name stolen (no targeted heals)",
	&"curse_cord": "CORD (dash, or let friends cut it!)", &"curse_blow": "BLOW (shield or defensive!)",
	&"curse_drowning": "DROWNING (leave the pool!)", &"fair_bargain": "Fair Bargain", &"walking_grove": "Walking Grove", &"wildwood_stride": "Wildwood Stride",
	VowEffects.BURNING: "BURNING (move or get wet!)", VowEffects.EMBER: "Phoenix ember",
	VowEffects.WINDOW: "The Phoenix stirs", VowEffects.REBORN: "Reborn",
}
const ENEMY_AURAS := {
	&"soaked": "Soaked", &"warded": "Warded", &"shelled": "Shell Up", &"locked_out": "Locked out", &"named": "NAMED",
	&"rooted": "Rooted", &"taunted": "Taunted", &"frenzy": "FRENZY", &"rended": "Rended",
	&"curse_of_the_grave": "Curse of the Grave", &"hawthorn_hex": "Hawthorn Hex", &"squall_hex": "Squall Hex",
	&"weakened": "Weakened", &"slowed": "Slowed", &"grave_mark": "Marked",
	&"briar_ward": "BRIAR WARD (hit it up close)", &"flickering": "Flickering",
}


func _update_player() -> void:
	_player_hp.value = player.health / player.max_health
	_hp_fill.bg_color = HP_LOW_COLOR if _player_hp.value < _feel.low_health_share else HP_COLOR
	var shield := player.shield_total()
	_player_hp_text.text = "%d / %d%s" % [int(player.health), int(player.max_health), ("  (+%d shield)" % int(shield)) if shield > 0 else ""]
	_player_mana.value = combat.resource_value() / maxf(combat.resource_max(), 0.01)
	_player_mana_text.text = "%s %d / %d" % [combat.resource_name().capitalize(), int(combat.resource_value()), int(combat.resource_max())]
	var extra := combat.extra_resource_text()
	if extra != "":
		_player_mana_text.text += "     " + extra
	var t := _aura_text(player.auras, PLAYER_AURAS)
	if player.carrying == &"hunt_rune":
		t = "Carrying the HUNT'S VOW  " + t
	elif player.carrying == &"name_rune":
		t = "Carrying a BROKEN VOW (swear it at the Oathstone)  " + t
	var buffs: Array[String] = []
	for b in player.party_buffs:
		buffs.append(GroupBuffs.display_name(b))
	if not buffs.is_empty():
		t = "Party: " + ", ".join(buffs) + ("  " + t if t != "" else "")
	_player_auras.text = t
	_update_party()


## Party frames (group roles spec G10): every party member but you, solo none.
func _update_party() -> void:
	var others: Array[Node] = []
	for n in get_tree().get_nodes_in_group(&"party"):
		if n != player:
			others.append(n)
	_party_box.visible = not others.is_empty()
	for i in _party_rows.size():
		var r: Dictionary = _party_rows[i]
		(r["row"] as Control).visible = i < others.size()
		if i >= others.size():
			continue
		var m := others[i]
		var cid: StringName = m.call(&"party_class_id") if m.has_method(&"party_class_id") else &""
		var nm := r["name"] as Label
		nm.text = String(m.get(&"display_name")) if m.get(&"display_name") != null else Game.class_title(cid)
		nm.add_theme_color_override("font_color", Game.class_look(cid)["ui"])
		if m is RemotePlayer and cid == &"wreck_captain" and m.crew >= 0:
			nm.text = ("EXPOSED " if m.crew == 0 else "Crew %d " % m.crew) + nm.text
			if m.crew == 0:
				nm.add_theme_color_override("font_color", Color("ffa279"))
		if combat is GriefBinderCombat and (combat as GriefBinderCombat).linked(m):
			nm.text = "◆ " + nm.text
		var hp: float = m.get(&"health")
		var mhp: float = maxf(m.get(&"max_health"), 1.0)
		(r["bar"] as ProgressBar).value = hp / mhp
		(r["text"] as Label).text = "DEAD" if m.get(&"is_dead") == true else "%d / %d" % [int(hp), int(mhp)]


func _update_target() -> void:
	var t := player.targeting.current_target
	if t == null or not is_instance_valid(t) or t.is_dead:
		t = player.targeting.reticle_target
	if t != null and (not is_instance_valid(t) or t.is_dead):
		t = null
	_target_panel.visible = t != null
	if t == null:
		return
	_target_name.text = t.display_name + ("" if t == player.targeting.current_target else "  (reticle)")
	_target_hp.value = t.health / t.max_health
	_target_hp_text.text = "%d / %d  (%d%%)" % [int(t.health), int(t.max_health), int(100.0 * t.health / t.max_health)]
	_target_cast.visible = t.is_casting()
	if t.is_casting():
		_target_cast.value = 1.0 - t.cast_remaining / maxf(t.cast_total, 0.01)
		_target_cast_text.text = t.cast_name + ("" if t.cast_interruptible else "  (can't interrupt)")
	_target_auras.text = _aura_text(t.auras, ENEMY_AURAS) + ("  Soaked (water)" if t.permanently_soaked else "") + ""
	_target_threat.text = _threat_text(t)
	_target_threat.visible = _target_threat.text != ""


## Group roles spec G11: who the target is attacking, and a warning for a non-tank near the top.
func _threat_text(t: EnemyBase) -> String:
	if Game.party_size < 2 or not t.is_fighting() or t is TrainingDummy:
		return ""
	var on := t.threat.current as Node
	if on == null or not is_instance_valid(on):
		return ""
	var who := "YOU" if on == player else String(on.get(&"display_name"))
	var text := "Attacking: " + who
	if on != player and combat.class_data.role_id() != &"tank":
		var gt := GroupRolesTuning.load_default()
		var share := t.threat.share(player)
		if gt != null and share >= gt.threat_warning_share:
			text += "   THREAT %d%% (ease off!)" % int(share * 100.0)
	return text


func _update_bar() -> void:
	for i in _slots.size():
		var a := combat.abilities[i]
		var s := _slots[i]
		var sz: float = s["size"]
		(s["key"] as Label).text = Settings.key_badge(ClassCombat.SLOT_ACTIONS[i])
		(s["icon"] as AbilityIcon).ability = a
		if a == null:
			(s["cd"] as Label).text = ""
			(s["shade"] as ColorRect).size = Vector2(sz, 0)
			(s["style"] as StyleBoxFlat).border_color = Color(0.22, 0.22, 0.26)
			continue
		var cd_left := combat.cooldowns.remaining(a.id)
		var gcd_left := combat.cooldowns.gcd_remaining if a.on_gcd else 0.0
		var frac := 0.0
		var text := ""
		if cd_left > gcd_left and cd_left > 0.0:
			frac = cd_left / maxf(combat.cooldowns.total(a.id), 0.01)
			text = str(int(ceil(cd_left)))
		elif gcd_left > 0.0:
			frac = gcd_left / maxf(combat.cooldowns.gcd_total, 0.01)
		var shade := s["shade"] as ColorRect
		shade.size = Vector2(sz, sz * frac)
		shade.position = Vector2(0, sz * (1.0 - frac))
		(s["cd"] as Label).text = text
		var sb := s["style"] as StyleBoxFlat
		var taken := HollowSpells.is_locked(player.auras, i)
		if taken:
			shade.size = Vector2(sz, sz)
			shade.position = Vector2.ZERO
			(s["cd"] as Label).text = "X"
		var usable := combat.can_afford(a) and not taken
		if a.is_spender() and not combat.can_spend():
			usable = false
		sb.border_color = AbilityIcon.tint(a) if usable else Color(0.3, 0.3, 0.35)
		if combat.slot_highlighted(a):
			sb.border_color = Color.WHITE
	if not _hard_hit.is_empty():
		_update_hard_hit()
	_cast_bar.visible = combat.casting != null
	if combat.casting != null:
		_cast_bar.value = 1.0 - combat.cast_remaining / maxf(combat.cast_total, 0.01)
		_cast_text.text = "%s  %.1f" % [combat.casting.display_name, maxf(combat.cast_remaining, 0.0)]


func _update_hard_hit() -> void:
	var a := FourSpells.tuning().hard_hit
	var left := combat.cooldowns.remaining(a.id)
	var size: float = _hard_hit["size"]
	var frac := left / maxf(combat.cooldowns.total(a.id), 0.01) if left > 0.0 else 0.0
	(_hard_hit["shade"] as ColorRect).size = Vector2(size, size * frac)
	(_hard_hit["shade"] as ColorRect).position = Vector2(0, size * (1.0 - frac))
	(_hard_hit["cd"] as Label).text = str(ceili(left)) if left > 0.0 else ""
	# It lights up while the enemy you aim at casts something you can stop.
	var foe := player.targeting.resolve_enemy()
	var now := left <= 0.0 and foe != null and foe.is_casting() and foe.cast_interruptible
	(_hard_hit["style"] as StyleBoxFlat).border_color = Color.WHITE if now else AbilityIcon.tint(a)


func _update_slate() -> void:
	var trial := combat as BalanceKnightCombat
	_spine.visible = trial != null
	if trial != null:
		_spine.combat = trial
		for box in _slate_boxes:
			box.visible = false
		_slate_hint.visible = false
		return
	_charges.visible = combat is StormChargesCombat
	if _charges.visible:
		_charges.combat = combat as StormChargesCombat
		for box in _slate_boxes:
			box.visible = false
		_slate_hint.visible = false
		return
	_saplings.visible = combat is SaplingsSeerCombat
	if _saplings.visible:
		_saplings.combat = combat as SaplingsSeerCombat
		for box in _slate_boxes:
			box.visible = false
		_slate_hint.visible = false
		return
	_row.visible = combat is StephensReiverCombat
	_stone.visible = _row.visible
	if _row.visible:
		_row.combat = combat as StephensReiverCombat
		_stone.combat = _row.combat
		for box in _slate_boxes:
			box.visible = false
		_slate_hint.visible = false
		return
	if combat is GriefBinderCombat:
		var grief := combat.resource_value()
		for i in _slate_boxes.size():
			var plate := _slate_boxes[i].get_theme_stylebox("panel") as StyleBoxFlat
			plate.bg_color = Color("773d88") if i < grief else Color("2b1831")
			_slate_letters[i].text = "◆" if i < grief else "–"
		_slate_hint.text = combat.extra_resource_text()
		return
	if combat is WreckCaptainCombat:
		var captain := combat as WreckCaptainCombat
		for i in _slate_boxes.size():
			var plate := _slate_boxes[i].get_theme_stylebox("panel") as StyleBoxFlat
			plate.bg_color = Color("176057") if i < captain.crew else Color("351b1a")
			_slate_letters[i].text = "◆" if i < captain.crew else "–"
		_slate_hint.text = "EXPOSED" if captain.crew == 0 else ("ALL HANDS" if captain.armed else "CREW")
		return
	var runes := combat.slate.runes
	for i in RuneSlate.SIZE:
		var sb := _slate_boxes[i].get_theme_stylebox("panel") as StyleBoxFlat
		if i < runes.size():
			sb.bg_color = combat.rune_color(runes[i])
			_slate_letters[i].text = combat.rune_letter(runes[i])
		else:
			sb.bg_color = Color(0.15, 0.15, 0.18, 0.85)
			_slate_letters[i].text = ""
	_slate_hint.text = combat.pattern_hint()


func _update_meter() -> void:
	var lines: Array[String] = []
	lines.append("METER")
	lines.append("Damage: %d   DPS: %d" % [int(combat.meter_total), int(combat.meter_dps())])
	lines.append_array(combat.meter_lines())
	lines.append("Targeting: " + player.targeting.mode_name())
	lines.append("Gear: " + Game.gear_label(combat.tuning))
	lines.append("Gear score: %.1f" % Game.gear_score())
	var flags: Array[String] = []
	if Game.debug_god_mode:
		flags.append("GOD MODE")
	if Game.debug_damage_multiplier != 1.0:
		flags.append("DAMAGE x%d" % int(Game.debug_damage_multiplier))
	if Game.debug_one_shot:
		flags.append("ONE-SHOT")
	if Game.debug_no_cooldowns:
		flags.append("NO COOLDOWNS")
	if player.flying:
		flags.append("FLYING")
	if not flags.is_empty():
		lines.append(" ".join(flags))
	_meter.text = "\n".join(lines)


func _update_prompt() -> void:
	var best: Interactable = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group(&"interactables"):
		var it := n as Interactable
		if it == null or not it.is_visible_in_tree():
			continue
		var d := it.flat_distance(player.global_position)
		if d <= it.use_radius and d < best_d and it.current_prompt(player) != "":
			best = it
			best_d = d
	_prompt.text = ("%s: %s" % [Settings.key_for(&"interact"), best.current_prompt(player)]) if best != null else ""
	player.nearby_interactable = best


func _update_run() -> void:
	if run == null or not is_instance_valid(run):
		_tracker.get_parent().visible = false
		_boss_panel.visible = false
		return
	_tracker.get_parent().visible = true
	_tracker.text = run.tracker_text()
	var boss: EnemyBase = run.active_boss()
	_boss_panel.visible = boss != null
	if boss != null:
		_boss_name.text = boss.display_name
		_boss_hp.value = boss.health / boss.max_health
		_boss_info.text = boss.status_text()
