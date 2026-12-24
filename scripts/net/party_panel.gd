class_name PartyPanel
extends CanvasLayer
## The Party panel (O) to host or join friends (online co-op spec N1, N2, N7), and the small
## party frames on the left of the screen while in a party (N10). It lives under the Net autoload,
## so it stays up through scene changes.

var _window: PanelContainer
var _name_edit: LineEdit
var _address_edit: LineEdit
var _status: Label
var _members: Label
var _frames: VBoxContainer
var _frame_timer: float = 0.0


func _ready() -> void:
	layer = 20
	_build_window()
	_build_frames()
	Net.status_changed.connect(func(t: String) -> void: _status.text = t)
	Net.roster_changed.connect(_refresh_members)
	_window.visible = false


func toggle() -> void:
	_window.visible = not _window.visible
	if _window.visible:
		_name_edit.text = Net.player_name
		_refresh_members()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_window() -> void:
	_window = PanelContainer.new()
	_window.position = Vector2(560, 160)
	_window.custom_minimum_size = Vector2(480, 0)
	add_child(_window)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_window.add_child(box)
	var title := Label.new()
	title.text = "PARTY  (P to close)"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var help := Label.new()
	help.text = "Play with up to 2 friends. One of you presses Host. The others type the host's\naddress and press Join. Over the internet the host must forward UDP port %d." % Net.DEFAULT_PORT
	help.add_theme_font_size_override("font_size", 13)
	box.add_child(help)
	_name_edit = _row(box, "Your name", Net.player_name)
	_address_edit = _row(box, "Host address", "127.0.0.1")
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	_button(buttons, "Host", func() -> void:
		Net.player_name = _name_edit.text.strip_edges()
		Net.host())
	_button(buttons, "Join", func() -> void:
		Net.player_name = _name_edit.text.strip_edges()
		Net.join(_address_edit.text))
	_button(buttons, "Leave", func() -> void: Net.leave(true))
	_status = Label.new()
	_status.text = Net.status_text
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(460, 0)
	box.add_child(_status)
	_members = Label.new()
	box.add_child(_members)


func _row(box: VBoxContainer, label: String, value: String) -> LineEdit:
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(120, 0)
	row.add_child(l)
	var e := LineEdit.new()
	e.text = value
	e.custom_minimum_size = Vector2(320, 0)
	row.add_child(e)
	return e


func _button(row: HBoxContainer, text: String, on_press: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(100, 32)
	b.pressed.connect(on_press)
	row.add_child(b)


func _refresh_members() -> void:
	if _members == null:
		return
	if not Net.is_online():
		_members.text = "Not in a party."
		return
	var lines: Array[String] = ["In the party:"]
	var ids := Net.roster.keys()
	ids.sort()
	for id: int in ids:
		var info: Dictionary = Net.roster[id]
		lines.append("  %s%s  (%s)" % [info["name"], "  [leader]" if id == 1 else "", Game.class_title(StringName(info["class"]))])
	_members.text = "\n".join(lines)


# ---------------------------------------------------------------- party frames (N10)

func _build_frames() -> void:
	_frames = VBoxContainer.new()
	_frames.position = Vector2(16, 300)
	_frames.add_theme_constant_override("separation", 4)
	add_child(_frames)


func _process(delta: float) -> void:
	_frame_timer -= delta
	if _frame_timer > 0.0:
		return
	_frame_timer = 0.1
	_frames.visible = Net.is_online()
	if not _frames.visible:
		return
	var members := Party.members(get_tree())
	members.sort_custom(func(a: Player, b: Player) -> bool: return a.peer_id < b.peer_id)
	while _frames.get_child_count() < members.size():
		_frames.add_child(_make_frame())
	for i in _frames.get_child_count():
		var f := _frames.get_child(i)
		f.visible = i < members.size()
		if f.visible:
			_fill_frame(f, members[i])


func _make_frame() -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(200, 0)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.add_theme_font_size_override("font_size", 14)
	box.add_child(name_label)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.custom_minimum_size = Vector2(200, 14)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.8, 0.35)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	return box


func _fill_frame(f: Node, p: Player) -> void:
	var label := f.get_node("Name") as Label
	var bar := f.get_node("Bar") as ProgressBar
	var who: String = Net.player_name
	if p is RemotePlayer:
		who = (p as RemotePlayer).display_name
	label.text = "%s  %s%s" % [who, Game.class_title(p.class_id), "  (dead)" if p.is_dead else ""]
	label.modulate = Game.class_look(p.class_id)["ui"] if not p.is_dead else Color(0.6, 0.6, 0.6)
	bar.max_value = maxf(p.max_health, 1.0)
	bar.value = p.health
