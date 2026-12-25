class_name LoadoutScreen
extends GameWindow
## The loadout screen (P): build-discovery B3 to B10, classes spec C16 to C22.
## Click a slot, then an ability from the pool to put it there. Right-click a slot to empty it.
## Every valid change goes straight onto the bar and is saved.

var combat: ClassCombat
## The loadout being edited. It goes on the bar as soon as it is valid (C18).
var working: Loadout
var selected_slot: int = 0
var range_filter: String = ""

var _slot_buttons: Array[Button] = []
var _saved_buttons: Array[Button] = []
var _pool_box: VBoxContainer
var _detail: RichTextLabel
var _status: Label
var _code_edit: LineEdit
var _title: Label


func setup(c: ClassCombat) -> void:
	combat = c
	GameWindow.centre(self, Vector2(980, 640))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	# Header: title and the 3 saved loadouts
	var head := HBoxContainer.new()
	root.add_child(head)
	_title = GameWindow.label("", 20, Color(1.0, 0.85, 0.45))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	for i in LoadoutBook.SAVED_COUNT:
		var idx := i
		var b := GameWindow.button("Loadout %d" % (i + 1), func() -> void: _switch_saved(idx), 100)
		head.add_child(b)
		_saved_buttons.append(b)
	head.add_child(GameWindow.button("Close (%s)" % Settings.key_for(&"toggle_loadout"), close, 90))
	# Body: slots on the left, pool on the right
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var slots := GridContainer.new()
	slots.columns = 2
	slots.add_theme_constant_override("h_separation", 6)
	slots.add_theme_constant_override("v_separation", 4)
	body.add_child(slots)
	for i in Loadout.SLOT_COUNT + Loadout.PASSIVE_COUNT:
		var idx := i
		var b := GameWindow.button("", func() -> void: _select_slot(idx), 210)
		b.custom_minimum_size.y = 34
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.gui_input.connect(func(ev: InputEvent) -> void: _slot_gui_input(idx, ev))
		b.mouse_entered.connect(func() -> void: _show_detail(_ability_in(idx)))
		slots.add_child(b)
		_slot_buttons.append(b)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var filters := HBoxContainer.new()
	right.add_child(filters)
	filters.add_child(GameWindow.label("Show:", 14))
	for f: String in ["", "melee", "ranged"]:
		var ff := f
		filters.add_child(GameWindow.button("All" if f == "" else f.capitalize(), func() -> void: _set_filter(ff), 70))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 250)
	right.add_child(scroll)
	_pool_box = VBoxContainer.new()
	_pool_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_pool_box)
	_detail = GameWindow.rich(500)
	_detail.custom_minimum_size = Vector2(500, 130)
	_detail.fit_content = false
	right.add_child(_detail)
	# Footer: build codes
	var foot := HBoxContainer.new()
	root.add_child(foot)
	foot.add_child(GameWindow.label("Build code:", 14))
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Paste a friend's code here, e.g. WM1-SC-..."
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_code_edit)
	foot.add_child(GameWindow.button("Copy build code", _copy_code, 140))
	foot.add_child(GameWindow.button("Load code", _load_code, 100))
	_status = GameWindow.label("", 14, Color(1.0, 0.8, 0.5))
	root.add_child(_status)


func _on_open() -> void:
	working = combat.loadout.copy()
	_status.text = "Click a slot, then an ability. Right-click a slot to empty it."
	var why := combat.swap_blocked_reason()
	if why != "":
		_status.text = why + ". You can look, but changes wait until you are out of combat."
	_select_slot(selected_slot)


func _on_close() -> void:
	_code_edit.release_focus()
	if not working.is_valid(combat.pool_kinds()):
		Game.announce("Loadout not changed: it had an empty slot.", Color(1.0, 0.6, 0.4))


# ---------------------------------------------------------------- drawing

func _refresh() -> void:
	var book := Game.loadout_book(combat.class_id)
	_title.text = "%s loadout  (%s)" % [combat.class_title, book.current().name]
	for i in _saved_buttons.size():
		_saved_buttons[i].modulate = Color(1.0, 0.9, 0.5) if i == book.active else Color.WHITE
	var bad := working.invalid_slots(combat.pool_kinds())
	for i in _slot_buttons.size():
		var a := _ability_in(i)
		var key := Settings.key_for(Loadout.SLOT_ACTIONS[i]) if i < Loadout.SLOT_COUNT else "-"
		var lock := "  (fixed)" if Loadout.is_fixed(i) else ""
		_slot_buttons[i].text = "%s  %s: %s%s" % [key, Loadout.slot_label(i), a.display_name if a != null else "empty", lock]
		var col := Color.WHITE
		if bad.has(i):
			col = Color(1.0, 0.45, 0.4)
		if i == selected_slot:
			col = Color(1.0, 0.9, 0.45)
		_slot_buttons[i].modulate = col
	for c in _pool_box.get_children():
		c.queue_free()
	var kind := Loadout.kind_of_slot(selected_slot)
	_pool_box.add_child(GameWindow.label("Abilities for the %s slot:" % Loadout.slot_label(selected_slot), 15, Color(0.75, 0.85, 1.0)))
	var shown := 0
	for f: String in combat.class_data.pool:
		var a := combat.pool[f] as AbilityData
		if not Loadout.kind_fits(StringName(a.slot_kind), selected_slot):
			continue
		if range_filter != "" and a.range_style != range_filter and a.range_style != "any":
			continue
		var in_slot := working.slots.find(f)
		var where := ""
		if in_slot >= 0:
			where = "  (in %s)" % (Settings.key_for(Loadout.SLOT_ACTIONS[in_slot]) if in_slot < Loadout.SLOT_COUNT else "passive")
		var ff := f
		var b := GameWindow.button("%s  [%s]%s" % [a.display_name, a.range_style.capitalize(), where], func() -> void: _place(ff), 0)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_entered.connect(func() -> void: _show_detail(a))
		_pool_box.add_child(b)
		shown += 1
	if shown == 0:
		_pool_box.add_child(GameWindow.label("Nothing fits this slot with that filter.", 14, Color(0.7, 0.7, 0.75)))
	if kind in Loadout.FIXED_KINDS:
		_pool_box.add_child(GameWindow.label("This slot always holds your class's own ability.", 14, Color(0.7, 0.7, 0.75)))


func _show_detail(a: AbilityData) -> void:
	if a == null:
		_detail.text = ""
		return
	var bits: Array[String] = ["[b]%s[/b]  [color=#9ab](%s, %s)[/color]" % [a.display_name, a.slot_kind.capitalize(), a.range_style.capitalize()], a.tooltip]
	var costs: Array[String] = []
	if a.resource_cost > 0:
		costs.append("%d %s" % [int(a.resource_cost), combat.resource_name()])
	if a.cooldown > 0:
		costs.append("%ds cooldown" % int(a.cooldown))
	if a.cast_time > 0:
		costs.append("%.1fs cast" % a.cast_time)
	if not costs.is_empty():
		bits.append("[color=#ccd]%s[/color]" % ", ".join(costs))
	_detail.text = "\n".join(bits) + LoadoutScreen.pairs_line(combat, a, true)


## The "Pairs with" line for a tooltip (C21). Partners on the bar show in green.
static func pairs_line(c: ClassCombat, a: AbilityData, bbcode: bool = false) -> String:
	if a.pairs_with.is_empty():
		return ""
	var names: Array[String] = []
	for id in a.pairs_with:
		var p := c.ability(id)
		if p == null:
			continue
		if bbcode:
			names.append(("[color=#8f8]%s[/color]" if c.is_slotted(id) else "%s") % p.display_name)
		else:
			names.append(p.display_name + (" (slotted)" if c.is_slotted(id) else ""))
	return ("\nPairs with: " + ", ".join(names)) if not names.is_empty() else ""


func _ability_in(i: int) -> AbilityData:
	if working == null or i < 0 or i >= working.slots.size():
		return null
	var f := working.slots[i]
	return combat.pool.get(f) as AbilityData if f != "" else null


# ---------------------------------------------------------------- actions

func _select_slot(i: int) -> void:
	selected_slot = i
	_refresh()


func _set_filter(f: String) -> void:
	range_filter = f
	_refresh()


func _slot_gui_input(i: int, ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		working.clear_slot(i)
		_commit()


func _place(file: String) -> void:
	var a := combat.pool[file] as AbilityData
	var why := working.place(selected_slot, file, StringName(a.slot_kind))
	if why != "":
		_status.text = why
		return
	_commit()


## Puts the working loadout on the bar if it is valid; otherwise says which slot needs filling.
func _commit() -> void:
	var bad := working.invalid_slots(combat.pool_kinds())
	if not bad.is_empty():
		_status.text = "Fill the %s slot (red) before this loadout can be used." % Loadout.slot_label(bad[0])
		_refresh()
		return
	var why := combat.set_loadout(working)
	_status.text = why if why != "" else "Saved to %s." % Game.loadout_book(combat.class_id).current().name
	if why != "":
		working = combat.loadout.copy()
	_refresh()


func _switch_saved(i: int) -> void:
	var why := combat.switch_saved_loadout(i)
	_status.text = why if why != "" else "Switched to Loadout %d." % (i + 1)
	working = combat.loadout.copy()
	_refresh()


func _copy_code() -> void:
	var code := combat.loadout.to_code(combat.class_id, combat.class_data.pool)
	DisplayServer.clipboard_set(code)
	_code_edit.text = code
	_status.text = "Copied %s. Paste it in Discord for a friend." % code


func _load_code() -> void:
	var text := _code_edit.text if _code_edit.text.strip_edges() != "" else DisplayServer.clipboard_get()
	var titles := {}
	for c: StringName in ClassData.IDS:
		titles[c] = Game.class_title(c)
	var result := Loadout.from_code(text, combat.class_id, combat.class_data.pool, combat.pool_kinds(), titles)
	if result.has("error"):
		_status.text = result["error"]
		return
	var l: Loadout = result["loadout"]
	var why := combat.set_loadout(l)
	if why != "":
		_status.text = why
		return
	working = combat.loadout.copy()
	_status.text = "Loaded the build into %s." % Game.loadout_book(combat.class_id).current().name
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event.is_action_pressed(&"toggle_loadout") and not _code_edit.has_focus():
		toggle()
		get_viewport().set_input_as_handled()
