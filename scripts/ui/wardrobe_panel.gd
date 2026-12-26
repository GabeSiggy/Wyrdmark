class_name WardrobePanel
extends Control
## The Wardrobe (U): pick head, outfit and weapon looks, two dyes and a title (cosmetics spec
## K7 to K13, K17). Locked cosmetics are listed greyed out with how to earn them.

const ROWS: Array[Array] = [
	["head", "Head"], ["outfit", "Outfit"], ["weapon", "Weapon"],
	["dye_main", "Main dye"], ["dye_trim", "Trim dye"], ["title", "Title"],
]

var _panel: PanelContainer
var _pickers: Dictionary = {}       # slot -> OptionButton
var _ids: Dictionary = {}           # slot -> Array[StringName] matching the picker items
var _count: Label
var _hint: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	add_child(_panel)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -470.0
	_panel.offset_right = -30.0
	_panel.offset_top = -230.0
	_panel.custom_minimum_size = Vector2(430, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.1, 0.9)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	_panel.add_child(box)
	box.add_child(_label("Wardrobe", 22, Color(1, 0.88, 0.55)))
	_count = _label("", 13, Color(0.7, 0.75, 0.8))
	box.add_child(_count)
	for row in ROWS:
		var h := HBoxContainer.new()
		var t := _label(row[1], 15)
		t.custom_minimum_size.x = 90
		h.add_child(t)
		var ob := OptionButton.new()
		ob.custom_minimum_size.x = 310
		ob.fit_to_longest_item = false
		ob.item_selected.connect(_on_pick.bind(row[0]))
		h.add_child(ob)
		box.add_child(h)
		_pickers[row[0]] = ob
	_hint = _label("Looks only: nothing here changes your stats. Locked items show how to earn them.  U closes.", 12, Color(0.65, 0.7, 0.75))
	box.add_child(_hint)
	_panel.visible = false
	Cosmetics.unlocked.connect(func(_it: CosmeticItem) -> void: refresh())


func _label(text: String, size: int, color: Color = Color(0.85, 0.88, 0.92)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func is_open() -> bool:
	return _panel.visible


func toggle() -> void:
	_panel.visible = not _panel.visible
	if _panel.visible:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_wardrobe"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open() and event.is_action_pressed(&"clear_target"):
		toggle()
		get_viewport().set_input_as_handled()


## Items a slot can list for the current class, in catalog order.
func _choices(slot: String) -> Array[CosmeticItem]:
	var cat := Cosmetics.catalog
	match slot:
		"dye_main", "dye_trim":
			return cat.of_kind(CosmeticItem.Kind.DYE)
		"title":
			return cat.of_kind(CosmeticItem.Kind.TITLE)
	return cat.looks_for(StringName(slot), Game.player_class)


func refresh() -> void:
	var total := 0
	var have := 0
	for it in Cosmetics.catalog.items:
		total += 1
		if Cosmetics.is_unlocked(it.id):
			have += 1
	_count.text = "%s, %s.  Collected %d of %d cosmetics." % [Cosmetics.look.char_name, Game.class_title(Game.player_class), have, total]
	for row in ROWS:
		var slot: String = row[0]
		var ob: OptionButton = _pickers[slot]
		ob.clear()
		var ids: Array[StringName] = []
		var current: StringName = Cosmetics.look.title if slot == "title" else Cosmetics.look.get_slot(Game.player_class, slot)
		if slot == "title":
			ob.add_item("None")
			ids.append(&"")
		for it in _choices(slot):
			var open := Cosmetics.is_unlocked(it.id)
			ob.add_item(it.display_name if open else "%s   (locked: %s)" % [it.display_name, it.source_text()])
			var i := ob.item_count - 1
			ob.set_item_disabled(i, not open)
			ob.set_item_tooltip(i, it.source_text())
			if it.kind == CosmeticItem.Kind.DYE and it.id != &"dye_class":
				var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
				img.fill(it.color)
				ob.set_item_icon(i, ImageTexture.create_from_image(img))
			ids.append(it.id)
		_ids[slot] = ids
		ob.select(maxi(ids.find(current), 0))


func _on_pick(index: int, slot: String) -> void:
	var ids: Array = _ids.get(slot, [])
	if index < 0 or index >= ids.size():
		return
	pick(slot, ids[index])


## Wears a cosmetic if it is unlocked (used by the picker and the autotest).
func pick(slot: String, id: StringName) -> bool:
	if id != &"" and not Cosmetics.is_unlocked(id):
		return false
	var it := Cosmetics.catalog.find(id)
	if it != null and it.kind == CosmeticItem.Kind.LOOK and not it.fits_class(Game.player_class):
		return false
	Cosmetics.equip(slot, id)
	return true
