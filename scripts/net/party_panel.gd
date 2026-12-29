class_name PartyPanel
extends CanvasLayer
## The Party panel (O) to host or join friends (online co-op spec N1, N2, N7).
## It lives under the Net autoload, so it stays up through scene changes. The party's health bars
## (N10) are part of the HUD, under your own (group roles spec G10).

var _window: PanelContainer
var _name_edit: LineEdit
var _address_edit: LineEdit
var _title: Label
var _host: Button
var _join: Button
var _leave: Button
var _status: Label
var _members: Label
var _steam_line: Label
var _steam_host: Button
var _friends: VBoxContainer
var _friends_scroll: ScrollContainer
## The friends on screen now, so the buttons are only rebuilt when something changed.
var _shown: Array = []
var _refresh_timer: float = 0.0


func _ready() -> void:
	layer = 20
	_build_window()
	Net.status_changed.connect(func(t: String) -> void: _status.text = t)
	Net.status_changed.connect(func(_t: String) -> void: _refresh_buttons())
	Net.roster_changed.connect(_refresh_members)
	Settings.device_changed.connect(func(_pad: bool) -> void: _refresh_buttons())
	Net.steam.changed.connect(_refresh_steam)
	Net.roster_changed.connect(_refresh_steam)
	_window.visible = false


func _process(delta: float) -> void:
	if not _window.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = Net.steam.tuning.friends_refresh
		_refresh_steam()


func toggle() -> void:
	_window.visible = not _window.visible
	if _window.visible:
		_title.text = "PARTY  (%s to close)" % Settings.key_for(&"toggle_party")
		_name_edit.text = Net.player_name
		_refresh_members()
		_refresh_buttons()
		Net.steam.start()
		_refresh_timer = 0.0
		MousePointer.show(get_viewport())


## Esc closes this window before it opens the menu, like every other window.
func _input(event: InputEvent) -> void:
	if _window.visible and not Settings.is_menu_open() and event.is_action_pressed(&"clear_target"):
		toggle()
		get_viewport().set_input_as_handled()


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
	help.text = "Play with up to %d friends. One of you hosts and the others join while the host is in town." % (Net.MAX_PLAYERS - 1)
	help.add_theme_font_size_override("font_size", 13)
	box.add_child(help)
	_heading(box, "Game version: %s. Everyone needs the same one." % Net.VERSION, 13)
	_name_edit = _row(box, "Your name", Net.player_name)
	_heading(box, "THROUGH STEAM")
	_steam_line = _heading(box, "", 13)
	var steam_buttons := HBoxContainer.new()
	box.add_child(steam_buttons)
	_steam_host = _button(steam_buttons, "Host with Steam", func() -> void:
		Net.player_name = _name_edit.text.strip_edges()
		Net.steam.host())
	_friends_scroll = ScrollContainer.new()
	_friends_scroll.custom_minimum_size = Vector2(460, 150)
	_friends_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_friends_scroll)
	_friends = VBoxContainer.new()
	_friends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_scroll.add_child(_friends)
	_heading(box, "BY ADDRESS")
	_heading(box, "The host forwards UDP port %d, or you all join the same VPN network." % Net.DEFAULT_PORT, 13)
	_address_edit = _row(box, "Host address", "127.0.0.1")
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	_host = _button(buttons, "Host", func() -> void:
		Net.player_name = _name_edit.text.strip_edges()
		Net.host())
	_join = _button(buttons, "Join", func() -> void:
		Net.player_name = _name_edit.text.strip_edges()
		Net.join(_address_edit.text))
	_leave = _button(buttons, "Leave", func() -> void: Net.leave_party(true))
	_status = Label.new()
	_status.text = Net.status_text
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(460, 0)
	box.add_child(_status)
	_members = Label.new()
	box.add_child(_members)


func _heading(box: VBoxContainer, text: String, size: int = 16) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(460, 0)
	box.add_child(l)
	return l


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


func _button(row: HBoxContainer, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(100, 32)
	# Also lets go of the text field you typed in, so the keys move your character again.
	b.pressed.connect(func() -> void:
		get_viewport().gui_release_focus()
		on_press.call())
	row.add_child(b)
	return b


## A button only keeps the focus for controller players. With a keyboard, Space (jump) would press
## it again. Host and Join also switch off in a party, because pressing them would end it (N1).
func _refresh_buttons() -> void:
	for b: Button in [_host, _join, _leave]:
		b.focus_mode = Control.FOCUS_ALL if Settings.using_pad else Control.FOCUS_NONE
	_steam_host.focus_mode = _host.focus_mode
	_steam_host.disabled = Net.is_online() or not Net.steam.is_ready()
	_host.disabled = Net.is_online()
	_join.disabled = Net.is_online()


## The Steam line and one row for each friend who is online: Join if they are in a party, Invite if you
## are in one yourself (N33).
func _refresh_steam() -> void:
	if not _window.visible:
		return
	_steam_line.text = Net.steam.describe()
	_refresh_buttons()
	var rows := Net.steam.friends()
	_friends_scroll.visible = Net.steam.is_ready()
	var now: Array = [rows, Net.steam.lobby_id, Net.is_online(), Settings.using_pad]
	if now == _shown:
		return
	_shown = now
	for old in _friends.get_children():
		old.queue_free()
	if rows.is_empty():
		_heading(_friends, "None of your Steam friends are online.", 13)
	for friend in rows:
		_friend_row(friend)


func _friend_row(friend: Dictionary) -> void:
	var row := HBoxContainer.new()
	_friends.add_child(row)
	var who := Label.new()
	who.text = friend["name"]
	who.clip_text = true
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(who)
	var b: Button = null
	if friend["lobby"] > 0 and not Net.is_online():
		b = _button(row, "Join", func() -> void:
			Net.player_name = _name_edit.text.strip_edges()
			Net.steam.join(friend["lobby"]))
	elif Net.steam.lobby_id != 0 and friend["lobby"] != Net.steam.lobby_id:
		b = _button(row, "Invite", func() -> void:
			var sent := Net.steam.invite(friend["id"])
			_status.text = ("Invited %s. They need the game open, then press Join in the Steam chat."
				if sent else "Steam couldn't send the invite to %s.") % friend["name"])
	if b != null:
		b.focus_mode = _host.focus_mode


func _refresh_members() -> void:
	if _members == null:
		return
	_refresh_buttons()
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
