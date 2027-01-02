class_name LoadoutScreen
extends GameWindow
## The ability screen (P): ability-screen spec U8 to U20. Left: your bar. Click a key. Right: every
## ability. Click one and it goes on that key. Every valid change goes on the bar and is saved.

const SIZE := Vector2(1530, 800)
const LEFT_WIDTH := 540.0
## The bar here is spread out a little more than the real one.
const BAR_SPREAD := 1.13
const CARD_SIZE := Vector2(96, 117)
const CARD_ICON := 72.0
const GOLD := Color(1.0, 0.85, 0.45)
const GREY := Color(0.62, 0.68, 0.78)
const GOOD := Color(0.55, 0.9, 0.6)
const WARN := Color(1.0, 0.8, 0.4)
const BAD := Color(1.0, 0.45, 0.4)
## What each kind is for, shown over its section.
const KIND_NOTES := {
	&"builder": ["Builders", "swear vows"],
	&"spender": ["Spenders", "use up your vows"],
	&"skill": ["Skills", "swear no vows"],
	&"ultimate": ["Ultimates", "one per build"],
	&"interrupt": ["Interrupt", "stop a cast"],
	&"movement": ["Movement", "in or out fast"],
	&"guard": ["Guards", "stay alive"],
	&"role": ["Role", "group job"],
	&"passive": ["Passives", "always on, no key to press"],
}

var combat: ClassCombat
## The loadout being edited. It goes on the bar as soon as it is valid (U2).
var working: Loadout
var selected_slot: int = 0
var range_filter: String = ""

var _tiles: Array[AbilityTile] = []
var _saved_buttons: Array[Button] = []
var _range_buttons: Dictionary = {}
## Cards on show, by ability file, and what they were made for: they are only rebuilt when the
## search, the filter or the kind of slot changes.
var _cards: Dictionary = {}
var _cards_for: String = "-"
var _sound := AudioStreamPlayer.new()
## The card under the mouse, so a key press can place it ("" for none).
var _hovered_card: String = ""
var _pool_box: HFlowContainer
var _pick_title: Label
var _search: LineEdit
var _checks: GridContainer
var _detail_icon: AbilityIcon
var _detail: RichTextLabel
var _status: Label
var _code_edit: LineEdit
var _title: Label
var _key_title: Label
var _tip: Label
var _blocked: String = ""
var _block_timer: float = 0.0


func setup(c: ClassCombat) -> void:
	combat = c
	GameWindow.centre(self, SIZE)
	# Solid: this window is for reading, so the game mustn't show through the words.
	(get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a = 1.0
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	root.add_child(_build_header())
	var under_header := Control.new()
	under_header.custom_minimum_size.y = 4
	root.add_child(under_header)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_left())
	body.add_child(VSeparator.new())
	body.add_child(_build_right())
	root.add_child(_build_footer())
	add_child(_sound)
	Settings.device_changed.connect(func(_pad: bool) -> void: 
		if visible:
			_refresh()
			_update_focus())


## The header band in the class's colour, a carved gold line and corner strokes.
func _draw() -> void:
	if combat == null:
		return
	var c := combat.class_data.ui_color
	var top := Color(c, 0.3)
	var none := Color(c, 0.0)
	draw_polygon(PackedVector2Array([Vector2(2, 2), Vector2(size.x - 2, 2), Vector2(size.x - 2, 92), Vector2(2, 92)]), PackedColorArray([top, top.darkened(0.4), none, none]))
	var y := 52.0
	draw_line(Vector2(14, y), Vector2(size.x - 14, y), Color(GOLD, 0.45), 1.5, true)
	for i in 3:
		var at := Vector2(size.x / 2.0 + (i - 1) * 22.0, y)
		var r := 7.0 if i == 1 else 4.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), GOLD)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := corner * size
		var into := Vector2(1, 1) - corner * 2.0
		draw_polyline(PackedVector2Array([at + into * Vector2(4, 30), at + into * Vector2(4, 4), at + into * Vector2(30, 4)]), GOLD, 2.0, true)
		draw_line(at + into * Vector2(4, 16), at + into * Vector2(16, 4), Color(GOLD, 0.7), 2.0, true)


# ---------------------------------------------------------------- building

func _build_header() -> Control:
	var head := HBoxContainer.new()
	_title = GameWindow.label("", 22, GOLD)
	_title.add_theme_constant_override("outline_size", 6)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(GameWindow.label("Saved builds", 14, GREY))
	for i in LoadoutBook.SAVED_COUNT:
		var idx := i
		var b := GameWindow.button(str(i + 1), func() -> void: _switch_saved(idx), 40)
		head.add_child(b)
		_saved_buttons.append(b)
	var gap := Control.new()
	gap.custom_minimum_size.x = 16
	head.add_child(gap)
	head.add_child(GameWindow.button("Close (%s)" % Settings.key_for(&"toggle_loadout"), close, 90))
	return head


func _build_left() -> Control:
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = LEFT_WIDTH
	left.add_theme_constant_override("separation", 10)
	_key_title = GameWindow.label("", 16, Color(0.8, 0.88, 1.0))
	left.add_child(_key_title)
	# The bar, in the same shape as the real one. Tiles are made in slot order.
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(LEFT_WIDTH, Hud.bar_rows().size() * (Hud.SLOT_SIZE + 6) * BAR_SPREAD + 4)
	left.add_child(bar)
	var origin := Vector2(Hud.SMALL_SLOT_SIZE + 28, 6)
	for i in Loadout.SLOT_COUNT:
		var r := Hud.slot_rect(i)
		var t := AbilityTile.make_key(r.size.x)
		t.position = origin + r.position * BAR_SPREAD
		t.visible = FourSpells.is_open(i)
		bar.add_child(t)
		_wire_key(t, i)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	left.add_child(row)
	var pl := GameWindow.label("Passives", 14, GREY)
	pl.custom_minimum_size.x = 76
	row.add_child(pl)
	for i in Loadout.PASSIVE_COUNT:
		var t := AbilityTile.make_key(56)
		row.add_child(t)
		_wire_key(t, Loadout.SLOT_COUNT + i)
	_tip = GameWindow.label("", 13, GREY)
	row.add_child(_tip)
	_checks = GridContainer.new()
	_checks.columns = 3
	_checks.add_theme_constant_override("h_separation", 22)
	_checks.add_theme_constant_override("v_separation", 2)
	left.add_child(_checks)
	left.add_child(HSeparator.new())
	# What the hovered (or selected) ability does.
	var box := HBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 14)
	left.add_child(box)
	_detail_icon = AbilityIcon.new()
	_detail_icon.custom_minimum_size = Vector2(84, 84)
	_detail_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.add_child(_detail_icon)
	_detail = GameWindow.rich(LEFT_WIDTH - 100)
	_detail.fit_content = false
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_detail)
	return left


func _wire_key(t: AbilityTile, i: int) -> void:
	t.pressed.connect(func() -> void:
		_select_slot(i)
		if Settings.using_pad:
			_focus_card())
	t.focus_entered.connect(func() -> void: _show_detail(_ability_in(i)))
	t.right_clicked.connect(func() -> void: _empty_slot(i))
	t.dropped.connect(func(f: String) -> void:
		selected_slot = i
		_place(f))
	t.mouse_entered.connect(func() -> void: _show_detail(_ability_in(i)))
	t.mouse_exited.connect(_show_selected)
	_tiles.append(t)


func _build_right() -> Control:
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	right.add_child(top)
	_pick_title = GameWindow.label("", 16, Color(0.8, 0.88, 1.0))
	_pick_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_pick_title)
	_search = LineEdit.new()
	_search.placeholder_text = "Search, e.g. pull or stun"
	_search.clear_button_enabled = true
	_search.custom_minimum_size.x = 230
	_search.text_changed.connect(func(_t: String) -> void: _refresh())
	for r: Array in [["", "Any range"], ["melee", "Melee"], ["ranged", "Ranged"]]:
		var b := GameWindow.button(r[1], func() -> void: _set_filter(r[0]), 80)
		top.add_child(b)
		_range_buttons[r[0]] = b
	top.add_child(_search)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_pool_box = HFlowContainer.new()
	_pool_box.add_theme_constant_override("h_separation", 12)
	_pool_box.add_theme_constant_override("v_separation", 8)
	_pool_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_pool_box)
	return right


func _build_footer() -> Control:
	var foot := HBoxContainer.new()
	_status = GameWindow.label("", 14, WARN)
	_status.custom_minimum_size.x = LEFT_WIDTH
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(_status)
	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Paste a friend's build code, e.g. %s-%s-..." % [Loadout.CODE_VERSION, combat.class_data.code]
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_code_edit)
	foot.add_child(GameWindow.button("Copy build code", _copy_code, 140))
	foot.add_child(GameWindow.button("Load code", _load_code, 100))
	return foot


# ---------------------------------------------------------------- opening and closing

## Opens with this key selected (right-clicking the real bar, U15).
func open_on(slot: int) -> void:
	selected_slot = slot
	open()
	_select_slot(slot)


func _on_open() -> void:
	working = combat.loadout.copy()
	_search.text = ""
	range_filter = ""
	_blocked = combat.swap_blocked_reason()
	_say_ready()
	_cards_for = "-"
	_select_slot(selected_slot)
	_update_focus()
	modulate.a = 0.0
	pivot_offset = size / 2.0
	scale = Vector2.ONE * 0.97
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.12)
	t.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_close() -> void:
	_code_edit.release_focus()
	_search.release_focus()
	var why := working.why_invalid(combat.pool_kinds())
	if why != "":
		Game.announce("Your bar didn't change. %s." % why, Color(1.0, 0.6, 0.4))


func _say_ready() -> void:
	_say(("Trial builds last until you close the game." if FourSpells.on else "Changes are saved as you make them.") if _blocked == "" else _blocked + ". You can still look.", GREY if _blocked == "" else WARN)


func _say(text: String, color: Color = WARN) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


## Combat can start or end while the window is open (U17).
func _process(delta: float) -> void:
	if not visible:
		return
	_block_timer -= delta
	if _block_timer > 0.0:
		return
	_block_timer = 0.3
	var why := combat.swap_blocked_reason()
	if why != _blocked:
		_blocked = why
		_say_ready()
		_refresh()


# ---------------------------------------------------------------- drawing

func _refresh() -> void:
	var book := Game.loadout_book(combat.class_id)
	var kinds := combat.pool_kinds()
	_title.text = "%s abilities" % combat.class_title
	for i in _saved_buttons.size():
		_mark(_saved_buttons[i], i == book.active)
	for v: Variant in _range_buttons:
		_mark(_range_buttons[v], v == range_filter)
	var bad := working.invalid_slots(kinds)
	for i in _tiles.size():
		var key := Settings.key_badge(Loadout.SLOT_ACTIONS[i]) if i < Loadout.SLOT_COUNT else ""
		_tiles[i].show_ability(working.slots[i], _ability_in(i), key, i == selected_slot, bad.has(i))
	_refresh_checks(kinds)
	_refresh_pool(kinds)
	_show_selected()


func _mark(b: Button, on: bool) -> void:
	b.modulate = Color(1.0, 0.88, 0.5) if on else Color(0.8, 0.84, 0.92)


## The build check (U16): there, missing but fine, or missing and needed. The words say it too,
## so it doesn't rely on colour.
func _refresh_checks(kinds: Dictionary) -> void:
	GameWindow.clear(_checks)
	for k: StringName in [&"builder", &"spender", &"ultimate", &"interrupt", &"movement", &"guard"]:
		if FourSpells.on and k in [&"builder", &"interrupt"]:
			continue
		var n := working.slots.filter(func(f: String) -> bool: return kinds.get(f, &"") == k).size()
		var text := "%s: %d" % [String(k).capitalize(), n]
		var col := GOOD
		if n == 0:
			var needed := k in Loadout.REQUIRED_KINDS and not FourSpells.on
			text = "%s: %s" % [String(k).capitalize(), "needed!" if needed else "none"]
			col = BAD if needed else WARN
		var l := GameWindow.label(text, 14, col)
		l.custom_minimum_size.x = 130
		_checks.add_child(l)


func _refresh_pool(kinds: Dictionary) -> void:
	var passive := Loadout.is_passive_slot(selected_slot)
	var pad := Settings.using_pad
	_key_title.text = "1.  %s the key you want to change" % ("Press A on" if pad else "Click")
	_tip.text = "Press X on a key to empty it.\nB goes back." if pad else "Drag to swap keys.\nRight-click a key to empty it."
	var pick := "2.  Press A on" if pad else "2.  Click"
	_pick_title.text = pick + " a passive for this slot" if passive else pick + (" an ability to put on %s" if pad else " an ability to put on key %s") % Settings.key_for(Loadout.SLOT_ACTIONS[selected_slot])
	var made_for := "%s|%s|%s|%s" % [passive, FourSpells.on and selected_slot == FourSpells.MOVE_SLOT, range_filter, _search.text]
	if made_for != _cards_for:
		_cards_for = made_for
		_build_cards(kinds, passive)
	for f: String in _cards:
		var card := _cards[f] as AbilityTile
		var at := working.slots.find(f)
		card.show_ability(f, combat.pool[f], _slot_name(at) if at >= 0 else "", at == selected_slot)
		card.modulate.a = 0.55 if _blocked != "" else 1.0


func _build_cards(kinds: Dictionary, passive: bool) -> void:
	GameWindow.clear(_pool_box)
	_cards.clear()
	_hovered_card = ""
	for k in Loadout.KINDS:
		if not Loadout.kind_fits(k, selected_slot):
			continue
		var files := combat.class_data.pool.filter(func(f: String) -> bool: return kinds.get(f, &"") == k and _matches(combat.pool[f]))
		if files.is_empty():
			continue
		var plate := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.12, 0.17, 0.75)
		sb.border_color = Color(0.25, 0.31, 0.41, 0.8)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(7)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 9
		plate.add_theme_stylebox_override("panel", sb)
		# Boxes share out each row, so every row ends at the same edge.
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_pool_box.add_child(plate)
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 2)
		plate.add_child(section)
		var head := HBoxContainer.new()
		head.add_child(GameWindow.label(KIND_NOTES[k][0], 15, GOLD))
		var note: String = KIND_NOTES[k][1]
		if combat.built_word() != "vow":
			note = note.replace("vow", combat.built_word()).replace("swear", "add")
		head.add_child(GameWindow.label(note, 13, GREY))
		section.add_child(head)
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", 1)
		section.add_child(cards)
		for f: String in files:
			_cards[f] = _make_card(f)
			cards.add_child(_cards[f])
	if _cards.is_empty():
		_pool_box.add_child(GameWindow.label("No ability matches. Clear the search or the filter to see them all.", 14, GREY))
	_update_focus()


func _make_card(f: String) -> AbilityTile:
	var a := combat.pool[f] as AbilityData
	var card := AbilityTile.make_card(CARD_ICON, CARD_SIZE)
	if a.carves_rune != &"":
		card.show_rune(combat.rune_letter(a.carves_rune), combat.rune_color(a.carves_rune))
	card.pressed.connect(func() -> void: _place(f))
	var point_at := func() -> void:
		_hovered_card = f
		_show_detail(a, f)
	var leave := func() -> void:
		_hovered_card = ""
		_show_selected()
	card.mouse_entered.connect(point_at)
	card.focus_entered.connect(point_at)
	card.mouse_exited.connect(leave)
	card.focus_exited.connect(leave)
	return card


func _matches(a: AbilityData) -> bool:
	if range_filter != "" and a.range_style != range_filter and a.range_style != "any":
		return false
	var q := _search.text.strip_edges().to_lower()
	return q == "" or a.display_name.to_lower().contains(q) or a.tooltip.to_lower().contains(q)


func _slot_name(i: int) -> String:
	return "On" if Loadout.is_passive_slot(i) else Settings.key_badge(Loadout.SLOT_ACTIONS[i])


func _show_selected() -> void:
	_show_detail(_ability_in(selected_slot))


## `card_file` is set when hovering a card in the list: then it also says what a click would do.
func _show_detail(a: AbilityData, card_file: String = "") -> void:
	_detail_icon.ability = a
	var px := Settings.tooltip_font_size()
	_set_detail_size(px)
	if a == null:
		_detail.text = "[color=#9ab]Nothing here yet. Pick an ability on the right.[/color]"
		return
	var tags: Array[String] = [String(Loadout.job_of(a)).capitalize()]
	if a.range_style != "any":
		tags.append(a.range_style.capitalize())
	var bits: Array[String] = [
		"[font_size=%d][b][color=#%s]%s[/color][/b][/font_size]" % [px + 4, AbilityIcon.tint(a).to_html(false), a.display_name],
		"[color=#9ab]%s[/color]" % "   ".join(tags)]
	var costs := cost_bits(combat, a)
	if not costs.is_empty():
		bits.append("[color=#9fb6d8]%s[/color]" % "   ".join(costs))
	bits.append(described(combat, a))
	if a.carves_rune != &"":
		bits.append("[color=#9ab]%s:[/color] [color=#%s]%s[/color]" % [combat.built_word().capitalize(), combat.rune_color(a.carves_rune).lightened(0.25).to_html(false), combat.rune_display_name(a.carves_rune)])
	var text := "\n".join(bits) + LoadoutScreen.pairs_line(combat, a, true)
	if card_file != "" and _blocked == "":
		text += "\n[color=#ffd770]%s[/color]" % _click_hint(card_file)
	_detail.text = text
	# The longest spenders don't fit at the Large size: shrink the words rather than cut them off.
	while _detail.get_content_height() > _detail.size.y and px > 12 and _detail.size.y > 0.0:
		px -= 1
		_set_detail_size(px)


func _set_detail_size(px: int) -> void:
	for t in ["normal_font_size", "bold_font_size"]:
		_detail.add_theme_font_size_override(t, px)


## "Click: goes on 4 and swaps with Drench" so nothing about a click is a surprise.
func _click_hint(f: String) -> String:
	if working.slots[selected_slot] == f:
		return "Already here."
	var after := working.copy()
	after.place(selected_slot, f, combat.pool_kinds())
	var here := "this slot" if Loadout.is_passive_slot(selected_slot) else _slot_name(selected_slot)
	var out := "Click: goes on %s." % here
	for i in working.slots.size():
		var old := working.slots[i]
		if old == "" or old == f:
			continue
		var now_at := after.slots.find(old)
		if now_at < 0:
			out += " %s comes off your bar." % (combat.pool[old] as AbilityData).display_name
		elif now_at != i:
			out += " %s moves to %s." % [(combat.pool[old] as AbilityData).display_name, "the other slot" if Loadout.is_passive_slot(now_at) else _slot_name(now_at)]
	return out


## The description. A spender does something different for each rune, so its rune names get their
## rune's colour and its pattern names turn gold: that makes the lines easy to scan.
static func described(c: ClassCombat, a: AbilityData) -> String:
	if not a.is_spender():
		return a.tooltip
	var text := a.tooltip
	var seen: Array[StringName] = []
	for other: AbilityData in c.pool.values():
		if other == null or other.carves_rune == &"" or seen.has(other.carves_rune):
			continue
		seen.append(other.carves_rune)
		# "Tide:" is the rune. "Tide Barrier" is an ability, so a capital after it means skip it.
		var word := RegEx.create_from_string("\\b%s\\b(?! [A-Z])" % c.rune_display_name(other.carves_rune))
		text = word.sub(text, "[color=#%s]$0[/color]" % c.rune_color(other.carves_rune).lightened(0.35).to_html(false), true)
	return RegEx.create_from_string("= ([^:\\n]+):").sub(text, "= [color=#ffd770]$1[/color]:", true)


## Cost, ammo, cast time and cooldown in short words. The action bar tooltip uses it too.
static func cost_bits(c: ClassCombat, a: AbilityData) -> Array[String]:
	var bits: Array[String] = []
	if a.resource_cost > 0:
		bits.append("%d %s" % [int(a.resource_cost), c.resource_name()])
	if a.ammo_cost > 0:
		bits.append("%d %s" % [a.ammo_cost, String(a.ammo).capitalize()])
	if a.cast_time > 0:
		bits.append("%.1fs cast" % a.cast_time)
	if a.cooldown > 0:
		bits.append("%ds cooldown" % int(FourSpells.cooldown(a.cooldown)))
	return bits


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


func _empty_slot(i: int) -> void:
	if _refuse_if_blocked() or working.slots[i] == "":
		return
	_play("ui_empty")
	# The emptied key is the one you'll want to fill next.
	selected_slot = i
	working.clear_slot(i)
	_commit()


func _place(file: String) -> void:
	if _refuse_if_blocked() or working.slots[selected_slot] == file:
		return
	var before := working.slots.duplicate()
	var why := working.place(selected_slot, file, combat.pool_kinds())
	if why != "":
		_say(why)
		return
	_commit()
	_play("ui_slot")
	for i in _tiles.size():
		if working.slots[i] != before[i]:
			_tiles[i].stamp()
	if _hovered_card == file:
		_show_detail(combat.pool[file], file)
	if Settings.using_pad:
		_tiles[selected_slot].grab_focus()


func _play(id: String) -> void:
	if Sfx.tuning().sound_enabled:
		_sound.stream = Sfx.stream(id)
		_sound.volume_db = Sfx.tuning().ui_volume_db
		_sound.play()


# ---------------------------------------------------------------- controller (U21)

## With a controller, tiles and buttons can hold the focus. With a mouse they don't, so Space
## still only jumps.
func _update_focus() -> void:
	if not visible:
		return
	var mode := Control.FOCUS_ALL if Settings.using_pad else Control.FOCUS_NONE
	for n in find_children("*", "Button", true, false):
		(n as Button).focus_mode = mode
	if Settings.using_pad and get_viewport().gui_get_focus_owner() == null:
		_tiles[selected_slot].grab_focus()


func _focus_card() -> void:
	var f := working.slots[selected_slot]
	if _cards.has(f):
		(_cards[f] as AbilityTile).grab_focus()
	elif not _cards.is_empty():
		(_cards.values()[0] as AbilityTile).grab_focus()


## A picks, B goes back, X empties a key. The D-pad and left stick move, which Godot does itself.
func _pad_button(button: JoyButton) -> void:
	var at := get_viewport().gui_get_focus_owner()
	match button:
		JOY_BUTTON_B:
			if _tiles.has(at):
				close()
			else:
				_tiles[selected_slot].grab_focus()
		JOY_BUTTON_X:
			if _tiles.has(at):
				_empty_slot(_tiles.find(at))


func _refuse_if_blocked() -> bool:
	_blocked = combat.swap_blocked_reason()
	if _blocked != "":
		_say(_blocked + ".")
	return _blocked != ""


## Puts the working loadout on the bar if it is valid; otherwise says what it still needs.
func _commit() -> void:
	var why := working.why_invalid(combat.pool_kinds())
	if why != "":
		_say(why + ". Your bar changes once it has one.", BAD)
		_refresh()
		return
	why = combat.set_loadout(working)
	if why != "":
		working = combat.loadout.copy()
		_say(why)
	else:
		var warn := working.warnings(combat.pool_kinds())
		_say("Saved to build %d." % (Game.loadout_book(combat.class_id).active + 1) + ("  " + ". ".join(warn) + "." if not warn.is_empty() else ""), GOOD if warn.is_empty() else WARN)
	_refresh()


func _switch_saved(i: int) -> void:
	var why := combat.switch_saved_loadout(i)
	_say(why if why != "" else "Switched to build %d." % (i + 1), WARN if why != "" else GOOD)
	working = combat.loadout.copy()
	_refresh()


func _copy_code() -> void:
	var code := combat.loadout.to_code(combat.class_id, combat.class_data.pool)
	DisplayServer.clipboard_set(code)
	_code_edit.text = code
	_say("Copied. Paste it in Discord for a friend.", GOOD)


func _load_code() -> void:
	var text := _code_edit.text if _code_edit.text.strip_edges() != "" else DisplayServer.clipboard_get()
	var titles := {}
	for c: StringName in ClassData.IDS:
		titles[c] = Game.class_title(c)
	var result := Loadout.from_code(text, combat.class_id, combat.class_data.pool, combat.pool_kinds(), titles)
	if result.has("error"):
		_say(result["error"])
		return
	var why := combat.set_loadout(result["loadout"])
	if why != "":
		_say(why)
		return
	working = combat.loadout.copy()
	_say("Loaded into build %d." % (Game.loadout_book(combat.class_id).active + 1), GOOD)
	_refresh()


## An ability key picks that key instead of casting (U8, U18), or puts the card under the mouse on
## it (U13). This runs before the game sees the press.
func _input(event: InputEvent) -> void:
	if not visible or Settings.is_menu_open() or event is InputEventMouse:
		return
	var pad := event as InputEventJoypadButton
	if pad != null:
		if pad.pressed and pad.button_index in [JOY_BUTTON_B, JOY_BUTTON_X]:
			_pad_button(pad.button_index)
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	for i in Loadout.SLOT_COUNT:
		if FourSpells.is_open(i) and event.is_action_pressed(Loadout.SLOT_ACTIONS[i]):
			selected_slot = i
			if _hovered_card != "":
				_place(_hovered_card)
			_refresh()
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event.is_action_pressed(&"toggle_loadout"):
		toggle()
		get_viewport().set_input_as_handled()
