class_name StoneCircle
extends Node3D
## Optional Stonecircle event (Hall of Standing Stones): watch the stones glow in order,
## then touch them in the same order. Success grants Seer's Blessing for Morrigh.
## A wrong stone replays the order; a second wrong stone ends the event with no blessing.
## Solo: 3 stones. Duo: 4. Trio: 5 (paired touches not built yet).

signal completed(perfect: bool)
signal wrong_stone
signal failed

var stones: Array[OghamStone] = []
var order: Array[int] = []
var _step: int = 0
var state: StringName = &"idle"  # idle, showing, input, cooldown, done, failed
var _mistakes: int = 0


func _ready() -> void:
	var n := clampi(2 + Game.party_size, 3, 5)
	for i in n:
		var s := OghamStone.new()
		s.index = i
		s.circle = self
		add_child(s)
		var a := PI + PI * (i + 0.5) / n
		s.position = Vector3(cos(a) * 6.0, 0, sin(a) * 6.0 + 3.0)
		stones.append(s)
	Greybox.label(self, "Stonecircle\nWatch the glow, then touch the stones in order", Vector3(0, 4.5, 0), 36, Color(0.6, 1.0, 0.7))


func _process(_delta: float) -> void:
	if state != &"idle":
		return
	var p := get_tree().get_first_node_in_group(&"player") as Player
	if p != null and not p.is_dead and p.global_position.distance_to(global_position) < 9.0:
		_show_sequence()


func _show_sequence() -> void:
	state = &"showing"
	order.clear()
	for i in stones.size():
		order.append(i)
	order.shuffle()
	Game.announce("The Ogham stones stir. Watch the order...", Color(0.6, 1.0, 0.7))
	for i in order:
		await get_tree().create_timer(0.6).timeout
		stones[i].flash(Color(0.5, 1.0, 0.6), 0.8)
		await get_tree().create_timer(0.9).timeout
	state = &"input"
	_step = 0
	Game.announce("Now touch the stones in the same order.", Color(0.6, 1.0, 0.7))


func on_stone_touched(i: int) -> void:
	if state != &"input":
		return
	if i == order[_step]:
		stones[i].flash(Color(0.5, 1.0, 0.6), 0.5)
		_step += 1
		if _step >= order.size():
			state = &"done"
			for s in stones:
				s.set_lit(true)
			Game.announce("Seer's Blessing! Morrigh's Devour will be weaker.", Color(0.6, 1.0, 0.7))
			completed.emit(_mistakes == 0)
	else:
		_mistakes += 1
		wrong_stone.emit()
		for s in stones:
			s.flash(Color(1.0, 0.3, 0.3), 0.6)
		if _mistakes >= _max_mistakes():
			state = &"failed"
			Game.announce("Wrong again! The stones go dark. No blessing this run.", Color(1.0, 0.4, 0.4))
			failed.emit()
			return
		Game.announce("Wrong stone! Watch again. One more mistake and the stones go dark.", Color(1.0, 0.4, 0.4))
		state = &"cooldown"
		await get_tree().create_timer(2.0).timeout
		_show_sequence()


func _max_mistakes() -> int:
	var dd := load("res://data/dungeons/saltgrave/dungeon.tres") as DungeonData
	return dd.stonecircle_max_mistakes if dd != null else 2
