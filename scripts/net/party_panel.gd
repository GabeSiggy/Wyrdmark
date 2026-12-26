class_name PartyPanel
extends CanvasLayer
## The Party panel (O) to host or join friends (online co-op spec N1, N2, N7).
## It lives under the Net autoload, so it stays up through scene changes. The party's health bars
## (N10) are part of the HUD, under your own (group roles spec G10).

var _window: PanelContainer
var _name_edit: LineEdit
var _address_edit: LineEdit
var _title: Label
var _status: Label
var _members: Label


func _ready() -> void:
	layer = 20
	_build_window()
	Net.status_changed.connect(func(t: String) -> void: _status.text = t)
	Net.roster_changed.connect(_refresh_members)
	_window.visible = false


func toggle() -> void:
	_window.visible = not _window.visible
	if _window.visible:
		_title.text = "PARTY  (%s to close)" % Settings.key_for(&"toggle_party")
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
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	box.add_child(_title)
	var help := Label.new()
	help.text = ("Play with up to %d friends. One of you presses Host. The others type the host's\naddress and press Join while the host is in town. Over the internet the host must\nforward UDP port %d, or you all join the same VPN network."
		% [Net.MAX_PLAYERS - 1, Net.DEFAULT_PORT])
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
