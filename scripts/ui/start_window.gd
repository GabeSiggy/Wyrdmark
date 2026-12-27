class_name StartWindow
extends GameWindow
## Playtesting: choose where the Salt Court starts, and for how many players the enemy groups are made
## (SC14). Opens at its portal, and with F5 inside. Real runs will pick one by party size, as in D40.

static var _size_picked: int = 0

var _list: VBoxContainer
var _sizes: HBoxContainer


static func show_in(tree: SceneTree) -> StartWindow:
	if Net.is_online() and not Net.is_authority():
		Game.announce("Only the party leader can pick the start.", Color.ORANGE)
		return null
	var old := tree.get_first_node_in_group(&"start_window") as StartWindow
	if old != null:
		old.close()
		return null
	var layer := CanvasLayer.new()
	layer.layer = 20
	tree.current_scene.add_child(layer)
	var w := StartWindow.new()
	w.add_to_group(&"start_window")
	layer.add_child(w)
	GameWindow.centre(w, Vector2(640, 0))
	w.closed.connect(layer.queue_free)
	w.open()
	return w


func _on_open() -> void:
	if _size_picked == 0 or Net.is_online():
		_size_picked = Game.group_size()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	box.add_child(GameWindow.label("The Salt Court: where do you start?", 20, Color(0.7, 0.95, 0.9)))
	_sizes = HBoxContainer.new()
	box.add_child(_sizes)
	_list = VBoxContainer.new()
	box.add_child(_list)
	var hint := "Enemy groups come as they do for this many players. Their health and damage, and the bosses, stay at your real party size."
	if Net.is_online():
		hint = "Enemy groups follow the players in your party."
	var note := GameWindow.label(hint, 13, Color(0.65, 0.7, 0.76))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	box.add_child(GameWindow.button("Close", close))
	_refresh()


func _refresh() -> void:
	GameWindow.clear(_sizes)
	GameWindow.clear(_list)
	_sizes.add_child(GameWindow.label("Players:  "))
	for n in range(1, Net.MAX_PLAYERS + 1):
		var b := GameWindow.button("[ %d ]" % n if n == _size_picked else str(n), pick_size.bind(n), 56)
		b.disabled = Net.is_online() and n != _size_picked
		_sizes.add_child(b)
	var starts := Game.dungeon_data().starts
	for s in starts:
		var lo := int(s["min_party"])
		var hi := int(s["max_party"])
		var fits := _size_picked >= lo and _size_picked <= hi
		var b := GameWindow.button("%s   (made for %s)" % [s["name"], str(lo) if lo == hi else "%d or %d" % [lo, hi]], go.bind(StringName(s["id"])), 600)
		b.modulate = Color(0.7, 1.0, 0.9) if fits else Color(0.6, 0.62, 0.66)
		b.tooltip_text = s["line"]
		_list.add_child(b)


func pick_size(n: int) -> void:
	_size_picked = n
	_refresh()


func go(start_id: StringName) -> void:
	Game.pretend_party = 0 if Net.is_online() or _size_picked == Game.party_size else _size_picked
	close()
	Game.change_level(Game.SALT_COURT, 0, start_id)
