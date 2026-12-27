class_name MeterBoardSign
extends Interactable
## The big board over the Dummy Yard (hub spec H18 to H20). Shows the local player's live
## damage and healing, recent fights, and a timed trial started with E. The numbers come from
## MeterBoard (pure logic); this node only feeds it and draws the text.

var board := MeterBoard.new()
var _text: Label3D
var _last_damage: float = 0.0
var _last_heal: float = 0.0
var _flash: String = ""
var _flash_until: float = 0.0


func _ready() -> void:
	super._ready()
	use_radius = 4.0
	touch_radius = 0.0
	var data := load("res://data/hub/runewick.tres") as HubData
	var tuning := load("res://data/tuning/combat_tuning.tres") as CombatTuning
	board.trial_seconds = data.trial_seconds
	board.recent_kept = data.recent_fights_kept
	board.out_of_combat_seconds = tuning.out_of_combat_seconds
	board.best_trials = Game.best_trials
	board.trial_finished.connect(_on_trial_finished)
	# A tall wooden board on two carved posts.
	Scenery.block(self, Vector3(5.6, 4.7, 0.3), Vector3(0, 2.35, 0))
	var s := Sculpt.new(44)
	for x: float in [-2.9, 2.9]:
		s.box(Vector3(0.3, 5.1, 0.3), Vector3(x, 2.55, 0), Props.DARK_WOOD, Vector3.ZERO, Vector2(0.8, 0.8))
		CourtProps.antler(s, Vector3(x, 5.05, 0), signf(x), 0.8)
	for i in 7:
		s.box(Vector3(5.7, 0.48, 0.14), Vector3(0, 1.55 + i * 0.49, -0.02), s.vary(Color(0.2, 0.15, 0.11), 0.1))
	for y: float in [1.22, 4.78]:
		s.box(Vector3(6.1, 0.18, 0.28), Vector3(0, y, 0), Props.WOOD)
	s.commit(self)
	_text = Label3D.new()
	_text.font_size = 40
	_text.outline_size = 8
	_text.pixel_size = 0.006
	_text.position = Vector3(0, 3.0, 0.15)
	_text.width = 900
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.modulate = Color(1.0, 0.92, 0.75)
	add_child(_text)
	Greybox.label(self, "DUMMY YARD METER", Vector3(0, 5.2, 0), 48)


func current_prompt(_player: Player) -> String:
	if board.trial_running:
		return "Trial running"
	if board.trial_armed:
		return "Trial ready: hit a dummy to start"
	return "Start a %ds damage trial" % int(board.trial_seconds)


func interact(_player: Player) -> void:
	if not board.trial_running:
		board.arm_trial()
		Game.announce("Trial ready. Your first hit on a dummy starts the %ds clock." % int(board.trial_seconds), Color(1.0, 0.85, 0.5))


func _process(delta: float) -> void:
	super._process(delta)
	var p := get_player()
	if p == null or p.combat == null:
		return
	var c := p.combat
	board.class_title = c.class_title
	board.gear_name = c.tuning.gear_tier_names[Game.gear_tier] if Game.gear_tier >= 0 else "Worn"
	# The class meter resets itself between fights; feed the board only what's new.
	var d := c.meter_total - _last_damage if c.meter_total >= _last_damage else c.meter_total
	var h := c.meter_heal_total - _last_heal if c.meter_heal_total >= _last_heal else c.meter_heal_total
	_last_damage = c.meter_total
	_last_heal = c.meter_heal_total
	if d > 0.0 or h > 0.0:
		board.record(Game.time, d, h)
	board.tick(Game.time)
	_text.text = _board_text()


func _board_text() -> String:
	var now := Game.time
	var lines: Array[String] = []
	if board.trial_running:
		lines.append("TRIAL  %ds left" % ceili(board.trial_left(now)))
	elif board.trial_armed:
		lines.append("TRIAL READY: hit a dummy")
	if board.in_fight():
		lines.append("%s  (%s gear)" % [board.class_title, board.gear_name])
		lines.append("DPS %s   Damage %s" % [_n(board.dps(now)), _n(board.damage)])
		if board.healing > 0.0:
			lines.append("HPS %s   Healing %s" % [_n(board.hps(now)), _n(board.healing)])
		lines.append("Time %ds" % int(board.seconds(now)))
	else:
		lines.append("Hit a dummy to start the meter.")
	if Game.time < _flash_until:
		lines.append(_flash)
	var best := board.best_for(board.class_title, board.gear_name)
	if best > 0.0:
		lines.append("Best trial (%s, %s): %s DPS" % [board.class_title, board.gear_name, _n(best)])
	if not board.recent.is_empty():
		lines.append("Recent fights:")
		for r: Dictionary in board.recent:
			lines.append("  %s %s  %s DPS  %ds" % [r["class"], r["gear"], _n(r["dps"]), int(r["seconds"])])
	return "\n".join(lines)


func _on_trial_finished(r: Dictionary) -> void:
	Game.best_trials = board.best_trials
	Game.save_progress()
	_flash = "Trial done: %s DPS%s" % [_n(r["dps"]), "  NEW BEST!" if r["new_best"] else ""]
	_flash_until = Game.time + 20.0
	Game.announce(_flash, Color(0.6, 1.0, 0.6))


static func _n(v: float) -> String:
	var s := str(int(round(v)))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
