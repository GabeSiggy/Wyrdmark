class_name CarvingPanel
extends GameWindow
## The carving bench window: build-discovery B12 to B19, gearing spec R8 to R11.
## Pick a gear piece you wear or carry, pick a rune stone, read the preview, then carve.
## A second rune fuses the two; results you haven't found yet stay "???".

var fusion := RuneFusion.new()
var rng := RandomNumberGenerator.new()
var selected_gear: int = -1
## Slot of a worn piece picked instead of one in the bag, or "".
var selected_worn: String = ""
var selected_rune: String = ""

var _gear_box: VBoxContainer
var _stone_box: VBoxContainer
var _preview: RichTextLabel
var _status: Label
var _carve_button: Button
var _polish_button: Button


func setup() -> void:
	rng.randomize()
	GameWindow.centre(self, Vector2(980, 560))
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var t := GameWindow.label("Oath bench", 20, Color(0.6, 0.85, 1.0))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(GameWindow.button("Recipe book (%s)" % Settings.key_for(&"toggle_recipe_book"), func() -> void: get_tree().call_group(&"hud", &"toggle_recipe_book"), 130))
	head.add_child(GameWindow.button("Close (Esc)", close, 100))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	_gear_box = _column(body, "1. Pick a gear piece", 330)
	_stone_box = _column(body, "2. Pick a vow stone", 200)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	right.add_child(GameWindow.label("3. Preview", 15, Color(0.75, 0.85, 1.0)))
	_preview = GameWindow.rich(360)
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_preview)
	var buttons := HBoxContainer.new()
	right.add_child(buttons)
	_carve_button = GameWindow.button("Swear", _carve, 120)
	buttons.add_child(_carve_button)
	_polish_button = GameWindow.button("Break the vow", _polish, 170)
	buttons.add_child(_polish_button)
	_status = GameWindow.label("", 14, Color(1.0, 0.8, 0.5))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	root.add_child(_status)


func _column(parent: Control, title: String, width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	parent.add_child(col)
	col.add_child(GameWindow.label(title, 15, Color(0.75, 0.85, 1.0)))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(width, 320)
	col.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func _on_open() -> void:
	_status.text = "Vows stay on a piece until you break them. Two vows become one bargain, and the piece is then maxed."
	_refresh()


# ---------------------------------------------------------------- drawing

func _gear_indices() -> Array[int]:
	var out: Array[int] = []
	for i in Game.bag.items.size():
		if Game.bag.items[i].get("kind") == "gear":
			out.append(i)
	return out


func _refresh() -> void:
	var gear := _gear_indices()
	if not gear.has(selected_gear):
		selected_gear = -1
		if selected_worn == "" and not gear.is_empty():
			selected_gear = gear[0]
		elif selected_worn == "":
			selected_worn = Game.progression.slots[0]
	var stones := RuneFusion.stones_in(Game.bag)
	if not stones.has(selected_rune):
		selected_rune = ""
	for c in _gear_box.get_children():
		c.queue_free()
	for c in _stone_box.get_children():
		c.queue_free()
	for i in gear:
		_add_piece(Game.bag.items[i], "", i == selected_gear, _pick_gear.bind(i))
	for slot in Game.progression.slots:
		_add_piece(Game.equipment.item_in(slot), "Worn: ", slot == selected_worn, _pick_worn.bind(slot))
	if stones.is_empty():
		_stone_box.add_child(GameWindow.label("No vow stones.\nBosses drop them.", 14, Color(0.7, 0.7, 0.75)))
	var names: Array = stones.keys()
	names.sort()
	for n: String in names:
		var nn := n
		var b := GameWindow.button("%s  x%d" % [n, stones[n]], func() -> void: _pick_rune(nn))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.modulate = Color(1.0, 0.9, 0.5) if n == selected_rune else Color.WHITE
		_stone_box.add_child(b)
	_draw_preview()


func _add_piece(it: Dictionary, before: String, chosen: bool, pick: Callable) -> void:
	var held := fusion.describe(it)
	var b := GameWindow.button("%s%s%s" % [before, ShownNames.of_item(it), ("\n   " + held) if held != "" else ""], pick)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# A bargain's numbers can be longer than the column.
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.modulate = Color(1.0, 0.9, 0.5) if chosen else Color.WHITE
	_gear_box.add_child(b)


func _draw_preview() -> void:
	var lines: Array[String] = []
	var gear := _gear()
	if gear.is_empty():
		_preview.text = "[color=#9aa]Pick a gear piece.[/color]"
		_carve_button.disabled = true
		_polish_button.disabled = true
		return
	lines.append("[b]%s[/b]" % ShownNames.of_item(gear))
	var now_text := fusion.describe(gear)
	lines.append("Vows: " + (now_text if now_text != "" else "none"))
	if RuneFusion.is_maxed(gear):
		var f: Dictionary = gear["fused"]
		lines.append("[color=#ffd66b]Maxed.[/color] %s" % fusion.twist_text(String(f["a"]), String(f["b"]), String(f["tier"])))
	_polish_button.disabled = not RuneFusion.has_runes(gear)
	_polish_button.text = "Break the vow (needs %s, have %d)" % [ShownNames.of(RuneFusion.POLISH_ITEM), Game.bag.count_of(RuneFusion.POLISH_ITEM)]
	if selected_rune == "":
		lines.append("\n[color=#9aa]Pick a vow stone to see what swearing it would do.[/color]")
		_carve_button.disabled = true
	else:
		var p := fusion.preview(gear, selected_rune, Game.recipe_book, Game.player_class)
		_carve_button.disabled = p["kind"] == "maxed"
		_carve_button.text = "Strike the bargain" if p["kind"] == "fusion" else "Swear"
		var tint := "#ffffff"
		if p["class_id"] != &"":
			tint = "#" + (Game.class_look(p["class_id"])["ui"] as Color).to_html(false)
		lines.append("\n[color=%s][b]%s[/b][/color]" % [tint, p["title"]])
		for l: String in p["lines"]:
			lines.append(("[color=%s]  ???[/color]" % tint) if l == "???" else "  " + l)
		if p["kind"] == "fusion":
			lines.append("[color=#9ab]%d of %d found[/color]" % [p["found"], p["total"]])
	_preview.text = "\n".join(lines)


## Using up a material can shift bag positions, so find the piece again.
func _reselect(gear: Dictionary) -> void:
	for i in Game.bag.items.size():
		if is_same(Game.bag.items[i], gear):
			selected_gear = i
			return


func _gear() -> Dictionary:
	if selected_worn != "":
		return Game.equipment.item_in(selected_worn)
	if selected_gear < 0 or selected_gear >= Game.bag.items.size():
		return {}
	return Game.bag.items[selected_gear]


# ---------------------------------------------------------------- actions

func _pick_gear(i: int) -> void:
	selected_gear = i
	selected_worn = ""
	_refresh()


func _pick_worn(slot: String) -> void:
	selected_gear = -1
	selected_worn = slot
	_refresh()


func _pick_rune(n: String) -> void:
	selected_rune = n
	_refresh()


func _carve() -> void:
	var gear := _gear()
	if gear.is_empty() or selected_rune == "":
		return
	if not RuneFusion.stones_in(Game.bag).has(selected_rune):
		_status.text = "You have no %s vow stone." % selected_rune
		return
	var result := fusion.carve(gear, selected_rune, Game.recipe_book, rng)
	if not result["ok"]:
		_status.text = result["message"]
		return
	RuneFusion.use_material(Game.bag, RuneFusion.STONE_PREFIX + selected_rune)
	_reselect(gear)
	_status.text = result["message"]
	if result["new_tier"]:
		var f: Dictionary = gear["fused"]
		Game.announce("New bargain discovered: %s (%s)! It's in your recipe book (J)." % [f["family"], f["tier_name"]], Color(1.0, 0.85, 0.3))
		_flash()
	Game.gear_changed_by_hand()
	_refresh()


func _polish() -> void:
	var gear := _gear()
	if gear.is_empty() or not RuneFusion.has_runes(gear):
		return
	if not RuneFusion.use_material(Game.bag, RuneFusion.POLISH_ITEM):
		_status.text = "You need %s to break a vow. Bosses drop it." % ShownNames.of(RuneFusion.POLISH_ITEM)
		return
	RuneFusion.polish(gear)
	_reselect(gear)
	_status.text = "The vows are broken, and the piece can hold new ones."
	Game.gear_changed_by_hand()
	_refresh()


## The discovery flourish (gearing R10.1): a gold flash on the window.
func _flash() -> void:
	modulate = Color(1.6, 1.4, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.8)
