extends Node
## Autoload "Game": run settings, debug switches, saved progress and scene changes.

signal announced(text: String, color: Color)
signal log_line(text: String)

const SAVE_PATH := "user://wyrdmark_save.cfg"
const TRAINING_YARD := "res://scenes/training_yard.tscn"
const SALTGRAVE := "res://scenes/saltgrave_barrow.tscn"
## Test room for Wispmire Hollow's bog rules (WT1).
const BOG_YARD := "res://scenes/bog_yard.tscn"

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

## 1 to 3. Solo it stays 1; online, Net sets it to the number of players (spec N3).
var party_size: int = 1
## &"normal" or &"hard"
var difficulty: StringName = &"normal"

var debug_god_mode: bool = false
var debug_damage_multiplier: float = 1.0
## Testing switch (F10, third press): any hit from the player kills the enemy or boss outright.
var debug_one_shot: bool = false
## Index into CombatTuning.gear_tier_names. Starts at best in slot.
var gear_tier: int = 4
signal gear_changed

## Saved progress
var normal_clears: int = 0
var hard_clears: int = 0
var won_recipes: Array = []
var bag := Bag.new()
## Saved loadouts per class (build-discovery B4, B5): class id -> LoadoutBook.
var _loadout_books: Dictionary = {}
## Raw loadout saves read from disk, kept so autotests never overwrite your own loadouts.
var _loadout_saves: Dictionary = {}
## Account-wide rune fusion discoveries (B16).
var recipe_book := RecipeBook.new()
var _fusion_save: Dictionary = {}

var _scaling: Resource = null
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
		# Developer hook: `-- --difficulty=hard` starts this run on Hard (chain-pull tests).
		if arg == "--difficulty=hard":
			difficulty = &"hard"
		if arg.begins_with("--class="):
			var c := StringName(arg.trim_prefix("--class="))
			if c in CLASSES:
				player_class = c
	_scaling = load("res://data/dungeons/saltgrave/dungeon.tres")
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
	elif event.is_action_pressed(&"debug_runes"):
		give_test_rune_kit()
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


## The current dungeon's scaling and curse data (Saltgrave in v1), or null.
func dungeon_data() -> DungeonData:
	return _scaling as DungeonData


## Health scale for trash pack enemies: enemy_health_scale() times the dungeon's trash multiplier.
func trash_health_scale() -> float:
	var m: float = 1.0
	if _scaling != null:
		m = _scaling.trash_health_multiplier
	return enemy_health_scale() * m


func enemy_damage_scale() -> float:
	return _scale_value(&"damage")


func _scale_value(kind: StringName) -> float:
	if _scaling == null:
		return 1.0
	var idx := clampi(party_size, 1, 3) - 1
	var v: float = 1.0
	if kind == &"health":
		v = _scaling.health_by_party_size[idx]
		if difficulty == &"hard":
			v *= 1.0 + _scaling.hard_health_bonus
	else:
		v = _scaling.damage_by_party_size[idx]
		if difficulty == &"hard":
			v *= 1.0 + _scaling.hard_damage_bonus
	return v


func total_clears() -> int:
	return normal_clears + hard_clears


func record_clear() -> void:
	if difficulty == &"hard":
		hard_clears += 1
	else:
		normal_clears += 1
	save_progress()


func go_to_training_yard() -> void:
	change_level(TRAINING_YARD)


func go_to_bog_yard() -> void:
	get_tree().call_deferred(&"change_scene_to_file", BOG_YARD)


func go_to_dungeon(p_difficulty: StringName) -> void:
	change_level(SALTGRAVE, p_difficulty)


## The one way to change scene (online co-op spec N8). Offline it just loads the scene. On the
## party leader (host) every friend loads it too. A friend can only reload the scene they are
## already in (class stones do that); anything else is the leader's call.
func change_level(path: String, p_difficulty: StringName = difficulty) -> bool:
	if Net.is_client() and path != Net.current_scene_path():
		announce("Only the party leader can move the party.", Color(1.0, 0.6, 0.4))
		return false
	difficulty = p_difficulty
	Net.broadcast_level(path)
	get_tree().call_deferred(&"change_scene_to_file", path)
	return true


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "normal_clears", normal_clears)
	cfg.set_value("progress", "hard_clears", hard_clears)
	cfg.set_value("progress", "won_recipes", won_recipes)
	cfg.set_value("progress", "bag", bag.to_save())
	# Autotests keep whatever class you picked yourself.
	cfg.set_value("progress", "player_class", String(_saved_class if _is_autotest() else player_class))
	_save_builds(cfg)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	normal_clears = cfg.get_value("progress", "normal_clears", 0)
	hard_clears = cfg.get_value("progress", "hard_clears", 0)
	won_recipes = cfg.get_value("progress", "won_recipes", [])
	bag.load_from(cfg.get_value("progress", "bag", []))
	_load_builds(cfg)
	var c := StringName(cfg.get_value("progress", "player_class", "stormcaller"))
	if c in CLASSES:
		player_class = c
		_saved_class = c


# ---------------------------------------------------------------- loadouts and rune discoveries

## The class's 3 saved loadouts (B4, B5). Autotests always start from the default loadout.
func loadout_book(class_id: StringName) -> LoadoutBook:
	if _loadout_books.has(class_id):
		return _loadout_books[class_id]
	var cd := load("res://data/classes/%s.tres" % class_id) as ClassData
	var default_l := Loadout.from_list(cd.default_loadout)
	var kinds := Loadout.kinds_of(cd.load_pool())
	var book: LoadoutBook
	if _is_autotest() or not _loadout_saves.has(String(class_id)):
		book = LoadoutBook.with_default(default_l)
	else:
		book = LoadoutBook.from_dict(_loadout_saves[String(class_id)], default_l, kinds)
	_loadout_books[class_id] = book
	return book




func _save_builds(cfg: ConfigFile) -> void:
	var saves := _loadout_saves.duplicate(true)
	if not _is_autotest():
		for c: StringName in _loadout_books:
			saves[String(c)] = (_loadout_books[c] as LoadoutBook).to_dict()
	cfg.set_value("loadouts", "books", saves)
	cfg.set_value("account", "fusions", _fusion_save if _is_autotest() else recipe_book.to_save())


func _load_builds(cfg: ConfigFile) -> void:
	var saves: Variant = cfg.get_value("loadouts", "books", {})
	_loadout_saves = saves if saves is Dictionary else {}
	var f: Variant = cfg.get_value("account", "fusions", {})
	_fusion_save = f if f is Dictionary else {}
	recipe_book.load_from(_fusion_save)


## Testing key F4: a plain test gear piece, a few rune stones and Polishing Grit, so the
## carving bench can be tried without farming bosses (A163).
func give_test_rune_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var table := load("res://data/runes/rune_table.tres") as RuneTable
	var piece := {"kind": "gear", "name": "Test Carving Bracers", "rarity": "Green", "slot": "Wrists", "item_level": 100, "stats": {}}
	var ok := bag.add(piece)
	for i in 4:
		var r: String = table.runes[rng.randi_range(0, table.runes.size() - 1)]["name"]
		bag.add({"kind": "material", "name": RuneFusion.STONE_PREFIX + r, "count": 2})
	bag.add({"kind": "material", "name": RuneFusion.POLISH_ITEM, "count": 2})
	announce("Test kit: a gear piece, rune stones and Polishing Grit added to your bag" if ok else "Your bag is full", Color.ORANGE)
	save_progress()
