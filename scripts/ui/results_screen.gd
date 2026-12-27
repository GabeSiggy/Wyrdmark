class_name ResultsScreen
extends GameWindow
## The screen after a dungeon (specs/results-screen): Results with feats, the party's numbers with
## funny awards, and your loot. It shows RunResults.last.

const GOLD := Color(1.0, 0.84, 0.42)
const PALE := Color(0.92, 0.93, 0.96)
const QUIET := Color(0.62, 0.68, 0.76)
const GOOD := Color(0.5, 0.88, 0.5)
const BAD := Color(1.0, 0.47, 0.45)
const WINDOW := Vector2(1440, 900)
## Room left around the window on a small screen or a large interface scale (RS11).
const MARGIN := 24.0
## The rows under each player: RunStats key, name, which end is gold ("" = neither).
const ROWS: Array = [
	[&"best_hit", "Biggest hit", "most"], [&"damage", "Damage", "most"], [&"healing", "Healing", "most"],
	[&"taken", "Damage taken", "least"], [&"deaths", "Deaths", "least"], [&"interrupts", "Interrupts", "most"],
	[&"jumps", "Jumps", "most"], [&"metres", "Travelled", "most"], [&"wet_seconds", "In water", ""],
	[&"rest_seconds", "Sitting", ""],
]
const NAME_COLUMN := 160.0

var tab: int = 0
var _heading: Label
var _sub: Label
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _page: VBoxContainer
var _results: RunResults


func setup() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	_heading = label("", 36, GOLD)
	names.add_child(_heading)
	_sub = label("", 18, QUIET)
	names.add_child(_sub)
	var shut := button("Close (Esc)", close, 130.0)
	shut.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(shut)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	v.add_child(bar)
	for i in 3:
		var b := button("", show_tab.bind(i), 210.0)
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 21)
		b.toggle_mode = true
		bar.add_child(b)
		_tabs.append(b)
	v.add_child(HSeparator.new())
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 10)
	_scroll.add_child(_page)
	get_viewport().size_changed.connect(_fit)
	Net.roster_changed.connect(_on_roster_changed)
	_fit()


## Shows the last finished run, if there is one.
func show_last(first_tab: int = 0) -> void:
	if RunResults.last == null:
		return
	if _results != RunResults.last:
		if _results != null:
			_results.changed.disconnect(_refresh)
		_results = RunResults.last
		_results.changed.connect(_refresh)
	tab = first_tab
	open()
	_refresh()


func show_tab(i: int) -> void:
	tab = posmod(i, _tabs.size())
	_scroll.scroll_vertical = 0
	_refresh()


func _on_roster_changed() -> void:
	if _results != null:
		_results.keep_only(Net.roster.keys() if Net.is_online() else [1])


func _fit() -> void:
	var room := get_viewport().get_visible_rect().size - Vector2.ONE * MARGIN * 2.0
	centre(self, Vector2(minf(WINDOW.x, room.x), minf(WINDOW.y, room.y)))


func _unhandled_input(event: InputEvent) -> void:
	if visible:
		var pad := event as InputEventJoypadButton
		var step := 0
		if event.is_action_pressed(&"ui_left") or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_LEFT_SHOULDER):
			step = -1
		elif event.is_action_pressed(&"ui_right") or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_RIGHT_SHOULDER):
			step = 1
		if step != 0:
			show_tab(tab + step)
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


func _refresh() -> void:
	if not visible or _results == null:
		return
	var r := _results
	_heading.text = "%s cleared" % r.dungeon
	_sub.text = "%s, %d player%s%s" % [r.difficulty, r.players.size(), "" if r.players.size() == 1 else "s",
		", admin panel used" if r.assisted else ""]
	_tabs[0].text = "Results"
	_tabs[1].text = "Party" if r.players.size() > 1 else "You"
	_tabs[2].text = "Loot (%d)" % (r.loot.size() + r.unlocks.size())
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == tab)
		_tabs[i].add_theme_color_override("font_pressed_color", GOLD)
	clear(_page)
	match tab:
		0:
			_results_page(r)
		1:
			_party_page(r)
		_:
			_loot_page(r)


# ---------------------------------------------------------------- Results tab

func _results_page(r: RunResults) -> void:
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	_page.add_child(tiles)
	_tile(tiles, "Time", r.time)
	_tile(tiles, "Deaths", str(r.deaths), GOOD if r.deaths == 0 else PALE)
	if not r.feats.is_empty():
		_tile(tiles, "Feats", "%d of %d" % [r.feats_done, r.feats.size()], GOLD if r.feats_done > 0 else PALE)
		_tile(tiles, "Recipe luck from feats", "+%.2f%%" % r.luck)
	for text in r.mark_lines:
		_page.add_child(_line(text, 20))
	# Some dungeons have no feats yet.
	if r.feats.is_empty():
		return
	_page.add_child(label("Feats", 23, GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_page.add_child(grid)
	for f in r.feats:
		grid.add_child(_feat(f))


func _tile(into: Control, title: String, value: String, color: Color = PALE) -> void:
	var box := _card()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	v.add_child(label(title, 17, QUIET))
	v.add_child(label(value, 36, color))


func _feat(f: Dictionary) -> Control:
	var state: StringName = f["state"]
	var color := GOOD if state == &"done" else (QUIET if state == &"n/a" else BAD)
	var box := _card(color if state == &"done" else Color.TRANSPARENT)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	box.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	var title := label(f["name"], 21, PALE if state == &"done" else QUIET)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(label({&"done": "Done", &"n/a": "Groups only"}.get(state, "Failed"), 18, color))
	v.add_child(_wrapped(f["how"], 17, QUIET))
	return box


# ---------------------------------------------------------------- Party tab

func _party_page(r: RunResults) -> void:
	var awards := r.awards()
	var group := r.players.size() > 1
	if group:
		var heads := _row("")
		for i in r.players.size():
			heads.add_child(_player_card(r.players[i], awards[i]))
	var stats: Array[RunStats] = []
	for p in r.players:
		stats.append(p["stats"])
	for n in ROWS.size():
		var key: StringName = ROWS[n][0]
		var row := _row(ROWS[n][1], n % 2 == 0)
		var best := _best(stats, key, ROWS[n][2])
		for s in stats:
			row.add_child(_number(s, key, s != null and group and is_equal_approx(s.of(key), best)))


## The number that turns gold, or -1 if none does: nobody told us, or everyone has the same.
func _best(stats: Array[RunStats], key: StringName, end: String) -> float:
	var known: Array[float] = []
	for s in stats:
		if s != null:
			known.append(s.of(key))
	if known.size() < stats.size() or end == "" or known.min() == known.max():
		return -1.0
	return known.max() if end == "most" else known.min()


func _player_card(p: Dictionary, awards: Array) -> Control:
	var color: Color = Game.base_class_look(p["class_id"])["ui"]
	var box := _card(color)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = 1.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	var who := label(p["name"], 23, color)
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(who)
	v.add_child(label(Game.class_title(p["class_id"]), 16, QUIET))
	if p["stats"] == null:
		v.add_child(_wrapped("Waiting for their numbers", 17, QUIET))
	for a: Dictionary in awards:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		v.add_child(line)
		line.add_child(UiIcon.make(a["id"], GOLD, 40.0))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", -2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		words.add_child(_wrapped(a["title"], 20, GOLD))
		words.add_child(_wrapped(a["text"], 16, PALE))
	return box


## A row of the table: its name on the left, then one equal column per player.
func _row(title: String, shaded: bool = false) -> HBoxContainer:
	var back := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.045) if shaded else Color.TRANSPARENT
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	back.add_theme_stylebox_override("panel", sb)
	_page.add_child(back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	back.add_child(row)
	var l := label(title, 18, QUIET)
	l.custom_minimum_size.x = NAME_COLUMN
	row.add_child(l)
	return row


func _number(s: RunStats, key: StringName, is_best: bool) -> Control:
	var text := "..."
	if s != null:
		text = PartyAwards.number(key, s.of(key))
		if key == &"best_hit" and s.best_hit_name != "":
			text += "  " + s.best_hit_name
	var l := label(text, 20, GOLD if is_best else PALE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = 10
	return l


# ---------------------------------------------------------------- Loot tab

func _loot_page(r: RunResults) -> void:
	_page.add_child(label("Won this run", 23, GOLD))
	if r.loot.is_empty():
		_page.add_child(label("Nothing this time.", 20, QUIET))
	for text in r.loot:
		_page.add_child(_line(text, 20))
	if not r.unlocks.is_empty():
		_page.add_child(label("New in your wardrobe (%s to open)" % Settings.key_for(&"toggle_wardrobe"), 23, GOLD))
		for text in r.unlocks:
			_page.add_child(_wrapped(text, 20, PALE))
	_page.add_child(_wrapped("Press %s to open your bag." % Settings.key_for(&"toggle_bag"), 17, QUIET))


# ---------------------------------------------------------------- small builders

func _card(edge: Color = Color.TRANSPARENT) -> PanelContainer:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.05)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	sb.border_color = edge
	sb.border_width_left = 3
	box.add_theme_stylebox_override("panel", sb)
	return box


func _wrapped(text: String, font_size: int, color: Color) -> Label:
	var l := label(text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 10
	return l


func _line(bbcode: String, font_size: int) -> RichTextLabel:
	var l := rich(10.0)
	l.add_theme_font_size_override("normal_font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.text = bbcode
	return l
