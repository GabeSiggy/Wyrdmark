extends Node
## Autoload "Game": run settings, debug switches, saved progress and scene changes.

signal announced(text: String, color: Color)
signal log_line(text: String)
## A dungeon run ended (mark ladder spec L16). mark 0 = Normal. timed = beat par with no testing keys.
signal run_finished(dungeon_id: StringName, mark: int, timed: bool, upgrade: int)

const SAVE_PATH := "user://wyrdmark_save.cfg"
const TRAINING_YARD := "res://scenes/training_yard.tscn"
const SALTGRAVE := "res://scenes/saltgrave_barrow.tscn"

## The playable classes. One class per character is the plan (classes spec); until characters
## exist, the Training Yard's class stones switch this, and it is saved.
const CLASSES: Array[StringName] = [&"stormcaller", &"barrow_knight", &"ogham_seer"]
var player_class: StringName = &"stormcaller"
## The class in the save file (autotests never overwrite it).
var _saved_class: StringName = &"stormcaller"


func _is_autotest() -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			return true
	return false

## 1 to 3. The demo is solo, so this stays 1, but every scaling table reads it.
var party_size: int = 1
## The Mark of this run (mark ladder spec): 0 = Normal, 1 to 10 = Mark 1 to Mark 10. Replaces Hard mode.
var mark: int = 0
## The Mark picked at the Training Yard's Mark Stone (saved).
var picked_mark: int = 1
## Affixes on for this run, set when the run starts.
var active_affixes: Array[StringName] = []
## Old name, kept read-only so older code still works: &"hard" for any Mark, else &"normal".
var difficulty: StringName:
	get:
		return &"hard" if mark >= 1 else &"normal"
var ladder: MarkLadder = null

var debug_god_mode: bool = false
var debug_damage_multiplier: float = 1.0
## Testing switch (F10, third press): any hit from the player kills the enemy or boss outright.
var debug_one_shot: bool = false
## Index into CombatTuning.gear_tier_names. Starts at best in slot.
var gear_tier: int = 4
signal gear_changed

## Saved progress
var normal_clears: int = 0
## Clears at Mark 1 or higher (they count toward the clear streak). Old saves' Hard clears load here.
var marked_clears: int = 0
## Per dungeon id: highest Mark unlocked, and highest Mark timed.
var unlocked_marks: Dictionary = {}
var best_timed_marks: Dictionary = {}
var won_recipes: Array = []
var bag := Bag.new()

var _scaling: Resource = null
var _forced_affixes: Array[StringName] = []
## Game clock in seconds. Use this instead of the wall clock so recordings and
## slow frames keep every timer in step with the game.
var time: float = 0.0


func _ready() -> void:
	InputSetup.register()
	load_progress()
	# Developer hook: `-- --class=barrow_knight` picks a class for this run. Autotests play
	# the Stormcaller unless they name a class, whatever class is saved.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			player_class = &"stormcaller"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			var c := StringName(arg.trim_prefix("--class="))
			if c in CLASSES:
				player_class = c
	_scaling = load("res://data/dungeons/saltgrave/dungeon.tres")
	ladder = MarkLadder.load_default()
	# Developer hooks: `-- --mark=4` starts runs at Mark 4; `-- --affixes=rallying,runeburst`
	# forces those affixes whatever the week (autotests).
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mark="):
			mark = clampi(int(arg.trim_prefix("--mark=")), 0, ladder.max_mark)
			active_affixes = ladder.affixes_for(mark, current_week())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--affixes="):
			_forced_affixes = []
			for a in arg.trim_prefix("--affixes=").split(",", false):
				_forced_affixes.append(StringName(a))
			active_affixes = _forced_affixes.duplicate()
	# Developer hook: `godot -- --autotest=NAME` runs res://tests/autotest_NAME.gd,
	# a script that plays the game by itself and takes screenshots.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			var script := load("res://tests/autotest_%s.gd" % arg.trim_prefix("--autotest=")) as GDScript
			if script != null:
				var bot: Node = script.new()
				bot.name = "Autotest"
				add_child(bot)


func _process(delta: float) -> void:
	time += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_gear"):
		var t := load("res://data/tuning/combat_tuning.tres") as CombatTuning
		gear_tier = (gear_tier + 1) % t.gear_tier_names.size()
		announce("Gear level: %s (%d%% power)" % [t.gear_tier_names[gear_tier], int(t.gear_tier_power[gear_tier] * 100)], Color.ORANGE)
		gear_changed.emit()
	elif event.is_action_pressed(&"debug_god_mode"):
		debug_god_mode = not debug_god_mode
		announce("God mode " + ("ON" if debug_god_mode else "OFF"), Color.ORANGE)
	elif event.is_action_pressed(&"debug_damage"):
		cycle_debug_damage()


## Makes the combat node for the current class.
func make_combat() -> ClassCombat:
	match player_class:
		&"barrow_knight":
			return BarrowKnightCombat.new()
		&"ogham_seer":
			return OghamSeerCombat.new()
	return StormcallerCombat.new()


func class_title(c: StringName) -> String:
	match c:
		&"barrow_knight":
			return "Barrow Knight"
		&"ogham_seer":
			return "Ogham Seer"
	return "Stormcaller"


## Greybox colours per class: body, trim and the HUD name colour.
func class_look(c: StringName) -> Dictionary:
	match c:
		&"barrow_knight":
			return {"body": Color(0.28, 0.3, 0.3), "trim": Color(0.45, 0.48, 0.45), "ui": Color(0.6, 0.95, 0.75)}
		&"ogham_seer":
			return {"body": Color(0.25, 0.42, 0.25), "trim": Color(0.35, 0.3, 0.18), "ui": Color(0.7, 1.0, 0.55)}
	return {"body": Color(0.22, 0.32, 0.5), "trim": Color(0.12, 0.18, 0.3), "ui": Color(0.7, 0.85, 1.0)}


## Switches class and reloads the Training Yard.
func switch_class(c: StringName) -> void:
	if c == player_class or not (c in CLASSES):
		return
	player_class = c
	save_progress()
	go_to_training_yard()


## F10 cycles: normal damage, then x5, then one-shot (every hit kills), then back to normal.
func cycle_debug_damage() -> void:
	if debug_one_shot:
		debug_one_shot = false
		debug_damage_multiplier = 1.0
		announce("Damage normal", Color.ORANGE)
	elif debug_damage_multiplier == 1.0:
		debug_damage_multiplier = 5.0
		announce("Damage x5", Color.ORANGE)
	else:
		debug_damage_multiplier = 1.0
		debug_one_shot = true
		announce("One-shot ON: every hit kills", Color.ORANGE)


func announce(text: String, color: Color = Color(1.0, 0.85, 0.3)) -> void:
	announced.emit(text, color)
	log_line.emit(text)


func log_text(text: String) -> void:
	log_line.emit(text)


func enemy_health_scale() -> float:
	return _scale_value(&"health")


func enemy_damage_scale() -> float:
	return _scale_value(&"damage")


func _scale_value(kind: StringName) -> float:
	if _scaling == null:
		return 1.0
	var idx := clampi(party_size, 1, 3) - 1
	var v: float = 1.0
	if kind == &"health":
		v = _scaling.health_by_party_size[idx]
		if ladder != null:
			v *= ladder.health_scale(mark)
	else:
		v = _scaling.damage_by_party_size[idx]
		if ladder != null:
			v *= ladder.damage_scale(mark)
	return v


## Extra multiplier from this run's focus affixes (Hardened, Crowned) for
## &"trash_health", &"trash_damage", &"boss_health" or &"boss_damage".
func affix_scale(kind: StringName) -> float:
	if ladder == null or active_affixes.is_empty():
		return 1.0
	return ladder.affix_scale(active_affixes, kind)


## "Normal" or "Mark 4".
func mark_title(m: int = -1) -> String:
	var v := mark if m < 0 else m
	return "Normal" if v <= 0 else "Mark %d" % v


func has_affix(id: StringName) -> bool:
	return id in active_affixes


func current_week() -> int:
	return MarkLadder.week_index(Time.get_unix_time_from_system())


## Highest Mark you can pick for a dungeon. Mark 1 is always open while testing (like Hard was).
func unlocked_mark(dungeon_id: StringName = &"saltgrave") -> int:
	return maxi(1, int(unlocked_marks.get(dungeon_id, 1)))


func best_timed_mark(dungeon_id: StringName = &"saltgrave") -> int:
	return int(best_timed_marks.get(dungeon_id, 0))


func total_clears() -> int:
	return normal_clears + marked_clears


func record_clear() -> void:
	if mark >= 1:
		marked_clears += 1
	else:
		normal_clears += 1
	save_progress()


## Called once when a run ends: unlocks higher Marks, saves the best timed Mark, tells listeners.
func finish_run(dungeon_id: StringName, timed: bool, upgrade: int) -> void:
	if mark >= 1 and timed:
		var new_top := mini(mark + upgrade, ladder.max_mark)
		unlocked_marks[dungeon_id] = maxi(unlocked_mark(dungeon_id), new_top)
		best_timed_marks[dungeon_id] = maxi(best_timed_mark(dungeon_id), mark)
		picked_mark = maxi(picked_mark, new_top)
	save_progress()
	run_finished.emit(dungeon_id, mark, timed, upgrade)


func go_to_training_yard() -> void:
	get_tree().call_deferred(&"change_scene_to_file", TRAINING_YARD)


## p_mark 0 = Normal, 1+ = that Mark. Picks this week's affixes for the Mark.
## Old callers may still pass &"normal" or &"hard"; &"hard" means the Mark picked at the Mark Stone.
func go_to_dungeon(p_mark: Variant) -> void:
	var m := 0
	if p_mark is StringName or p_mark is String:
		m = picked_mark if StringName(p_mark) == &"hard" else 0
	else:
		m = int(p_mark)
	mark = clampi(m, 0, ladder.max_mark)
	active_affixes = _forced_affixes.duplicate() if not _forced_affixes.is_empty() else ladder.affixes_for(mark, current_week())
	get_tree().call_deferred(&"change_scene_to_file", SALTGRAVE)


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "normal_clears", normal_clears)
	cfg.set_value("progress", "marked_clears", marked_clears)
	cfg.set_value("progress", "unlocked_marks", unlocked_marks)
	cfg.set_value("progress", "best_timed_marks", best_timed_marks)
	cfg.set_value("progress", "picked_mark", picked_mark)
	cfg.set_value("progress", "won_recipes", won_recipes)
	cfg.set_value("progress", "bag", bag.to_save())
	# Autotests keep whatever class you picked yourself.
	cfg.set_value("progress", "player_class", String(_saved_class if _is_autotest() else player_class))
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	normal_clears = cfg.get_value("progress", "normal_clears", 0)
	marked_clears = cfg.get_value("progress", "marked_clears", cfg.get_value("progress", "hard_clears", 0))
	unlocked_marks = cfg.get_value("progress", "unlocked_marks", {})
	best_timed_marks = cfg.get_value("progress", "best_timed_marks", {})
	picked_mark = cfg.get_value("progress", "picked_mark", 1)
	won_recipes = cfg.get_value("progress", "won_recipes", [])
	bag.load_from(cfg.get_value("progress", "bag", []))
	var c := StringName(cfg.get_value("progress", "player_class", "stormcaller"))
	if c in CLASSES:
		player_class = c
		_saved_class = c
