class_name AdminPanel
extends GameWindow
## Every testing action in one window (specs/admin-panel). F1 or the Esc menu opens it.
## Things that change the world belong to the party leader; the rest is yours alone.

const ON := Color(0.6, 1.0, 0.75)
const HEAD := Color(1.0, 0.84, 0.44)

var _tuning: CombatTuning
var _left: VBoxContainer
var _right: VBoxContainer
## Boss -> the label that shows how it is doing.
var _boss_lines: Dictionary[BossBase, Label] = {}


static func show_in(tree: SceneTree) -> AdminPanel:
	if tree.get_first_node_in_group(&"player") == null:
		return null
	return GameWindow.pop_up(tree, AdminPanel.new(), Vector2(1040, 0)) as AdminPanel


func _on_open() -> void:
	_tuning = load("res://data/tuning/combat_tuning.tres") as CombatTuning
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(GameWindow.label("Admin panel", 20, Color(0.7, 0.95, 0.9)))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	box.add_child(columns)
	_left = VBoxContainer.new()
	_right = VBoxContainer.new()
	for c: VBoxContainer in [_left, _right]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(c)
	box.add_child(GameWindow.button("Close (F1 or Esc)", close))
	refresh()


func _process(_delta: float) -> void:
	for b in _boss_lines:
		if is_instance_valid(b):
			_boss_lines[b].text = "%s: %s" % [b.display_name, _doing(b)]


## Draws every button again, so the ones that are on light up.
func refresh() -> void:
	GameWindow.clear(_left)
	GameWindow.clear(_right)
	_boss_lines.clear()
	var me := Net.local_player()
	if me == null:
		return  # The level is on its way out.
	var leader := Net.is_authority()
	_heading(_left, "You")
	_row(_left, [
		["God mode", Game.debug_god_mode, func() -> void: Game.debug_god_mode = not Game.debug_god_mode],
		["No cooldowns", Game.debug_no_cooldowns, func() -> void: Game.debug_no_cooldowns = not Game.debug_no_cooldowns],
		["Heal me", false, heal_me],
	])
	var fly: Array = [["Free fly", me.flying, func() -> void: me.flying = not me.flying]]
	for speed in _tuning.fly_speeds:
		fly.append(["Speed x%d" % int(speed), me.fly_speed == speed, func() -> void: me.fly_speed = speed])
	_row(_left, fly)
	_left.add_child(GameWindow.label("Flying: move keys go where you look, %s up, %s down. Enemies don't notice you." % [Settings.key_for(&"jump"), Settings.key_for(&"rest")], 13, Color(0.65, 0.7, 0.76)))
	_heading(_left, "Your damage")
	_row(_left, [
		["Normal", not Game.debug_one_shot and Game.debug_damage_multiplier == 1.0, set_damage.bind(1.0, false)],
		["x5", Game.debug_damage_multiplier == 5.0, set_damage.bind(5.0, false)],
		["Every hit kills", Game.debug_one_shot, set_damage.bind(1.0, true)],
	])
	_heading(_left, "Kill now")
	_row(_left, [["My target", false, kill_target], ["Everything near me", false, kill_near], ["Bring back enemies near me", false, bring_back_near]], leader)
	_heading(_left, "Gear")
	var gear: Array = [["My own", Game.gear_tier == Game.WORN_GEAR, set_gear.bind(Game.WORN_GEAR)]]
	for i in _tuning.gear_tier_names.size():
		gear.append([_tuning.gear_tier_names[i], Game.gear_tier == i, set_gear.bind(i)])
	_row(_left, gear)
	_row(_left, [["Vow stones and a test piece", false, Game.give_test_rune_kit], ["Skip to next week", false, Game.debug_next_week]])
	_heading(_left, "Class (loads this place again)")
	var classes: Array = []
	for id in ClassData.IDS:
		classes.append([Game.class_title(id), Game.player_class == id, Game.switch_class.bind(id)])
	_row(_left, classes, not Net.is_online())
	_boss_part(leader)
	_heading(_right, "Go to")
	_row(_right, [
		["Hawmoor", false, _travel.bind(Game.RUNEWICK)],
		["Training Yard", false, _travel.bind(Game.TRAINING_YARD)],
		["Cairnmoor", false, _travel.bind(Game.CAIRNMOOR)],
	], leader)
	_row(_right, [
		["Saltgrave Barrow", false, _travel.bind(Game.SALTGRAVE)],
		["Salt Court: pick a start and party size", false, _pick_start],
	], leader)
	_row(_right, [["Load this place again", false, func() -> void: _travel(Net.current_scene_path(), Game.forced_start)]], leader)


func _boss_part(leader: bool) -> void:
	var run := _run()
	_heading(_right, "Bosses")
	if run == null or run.bosses.is_empty():
		_right.add_child(GameWindow.label("None here. They show up inside a dungeon.", 14))
		return
	for b in run.bosses:
		var line := HBoxContainer.new()
		_right.add_child(line)
		var name_label := GameWindow.label("")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		line.add_child(name_label)
		_boss_lines[b] = name_label
		_buttons(line, [
			["Go to", false, func() -> void: run.go_to_boss(b)],
			["Reset", false, _reset.bind(run, b)],
			["Kill", false, func() -> void:
				if not b.is_dead:
					run.kill_boss(b)],
		], leader)
	_process(0.0)


func _doing(b: BossBase) -> String:
	if b.is_dead:
		return "beaten"
	return "%d%%%s" % [ceili(100.0 * b.health / b.max_health), ", fighting" if b.is_engaged else ""]


func _run() -> DungeonRun:
	return get_tree().current_scene.get(&"run") as DungeonRun


# ---------------------------------------------------------------- what the buttons do

func heal_me() -> void:
	var me := Net.local_player()
	if me.is_dead:
		me.revive(1.0)
	me.health = me.max_health
	me.combat.cooldowns.reset_all()


func set_damage(times: float, one_shot: bool) -> void:
	Game.debug_damage_multiplier = times
	Game.debug_one_shot = one_shot


func set_gear(tier: int) -> void:
	Game.gear_tier = tier
	Game.gear_changed.emit()


func kill_target() -> void:
	var e := Net.local_player().targeting.current_target as EnemyBase
	if e == null:
		Game.announce("Target an enemy first.", Color.ORANGE)
		return
	_kill(e)


func kill_near() -> void:
	for e in _near():
		if not e is BossBase or (e as BossBase).is_engaged:
			_kill(e)


func _kill(e: EnemyBase) -> void:
	if _run() != null and e is BossBase and not e.is_dead:
		_run().kill_boss(e as BossBase)
	else:
		e.kill()


## Whole packs, so a pack counts as uncleared again.
func bring_back_near() -> void:
	if _friends_here():
		return
	var at := Net.local_player().global_position
	for p: Pack in get_tree().get_nodes_in_group(&"packs"):
		if p.members().any(func(m: EnemyBase) -> bool: return m.spawn_position.distance_to(at) < _tuning.admin_reach):
			p.bring_back()


func _reset(run: DungeonRun, b: BossBase) -> void:
	if b.is_dead and _friends_here():
		return
	run.reset_boss(b)


## Friends' games don't know how to bring back the dead yet.
func _friends_here() -> bool:
	if Net.is_online():
		Game.announce("Bringing back the dead only works when you play alone.", Color.ORANGE)
	return Net.is_online()


func _near() -> Array[EnemyBase]:
	var out: Array[EnemyBase] = []
	var at := Net.local_player().global_position
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as EnemyBase
		if e != null and not e.is_dead and e.global_position.distance_to(at) < _tuning.admin_reach:
			out.append(e)
	return out


func _travel(path: String, start: StringName = &"") -> void:
	close()
	Game.change_level(path, 0, start)


func _pick_start() -> void:
	var tree := get_tree()
	close()
	StartWindow.show_in(tree)


# ---------------------------------------------------------------- building

func _heading(box: VBoxContainer, text: String) -> void:
	box.add_child(GameWindow.label(text, 15, HEAD))


## Each entry is [text, is it on, what it does].
func _row(box: VBoxContainer, entries: Array, allowed: bool = true) -> void:
	var line := HFlowContainer.new()
	box.add_child(line)
	_buttons(line, entries, allowed)


func _buttons(line: Container, entries: Array, allowed: bool) -> void:
	for e: Array in entries:
		var act: Callable = e[2]
		var b := GameWindow.button(("● " if e[1] else "") + String(e[0]), func() -> void:
			act.call()
			if visible:
				refresh.call_deferred())
		b.name = String(e[0]).validate_node_name()
		b.disabled = not allowed
		b.add_theme_stylebox_override("normal", _button_face(Color(0.13, 0.27, 0.25) if e[1] else Color(0.14, 0.18, 0.25)))
		b.add_theme_stylebox_override("hover", _button_face(Color(0.24, 0.32, 0.44)))
		if e[1]:
			b.add_theme_color_override("font_color", ON)
		line.add_child(b)


func _button_face(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	return sb
