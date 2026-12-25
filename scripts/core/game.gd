extends Node
## Autoload "Game": run settings, debug switches, saved progress and scene changes.

signal announced(text: String, color: Color)
signal log_line(text: String)
## A dungeon run ended (mark ladder spec L16). mark 0 = Normal. timed = beat par with no testing keys.
signal run_finished(dungeon_id: StringName, mark: int, timed: bool, upgrade: int)

const SAVE_PATH := "user://wyrdmark_save.cfg"
const TRAINING_YARD := "res://scenes/training_yard.tscn"
const SALTGRAVE := "res://scenes/saltgrave_barrow.tscn"
## Test room for Wispmire Hollow's bog rules (WT1).
const BOG_YARD := "res://scenes/bog_yard.tscn"
## The hub town (specs/hub-town): every session starts here and every run ends here.
const RUNEWICK := "res://scenes/runewick.tscn"
const CAIRNMOOR := "res://scenes/cairnmoor.tscn"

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
## F7 testing switch. -1 = Worn gear (your real gear score, the default); 0 and up = an index into
## CombatTuning.gear_tier_names (White ... Best in slot). Autotests start at Best in slot.
const WORN_GEAR := -1
var gear_tier: int = WORN_GEAR
signal gear_changed
## Fires when weekly goals, the Wyrd Cache or worn gear change (the Weekly Board listens).
signal weekly_changed

## Saved progress
var normal_clears: int = 0
## Clears at Mark 1 or higher (they count toward the clear streak). Old saves' Hard clears load here.
var marked_clears: int = 0
## Per dungeon id: highest Mark unlocked, and highest Mark timed.
var unlocked_marks: Dictionary = {}
var best_timed_marks: Dictionary = {}
## Enchant recipes the player knows (their enchant book, gearing spec R6).
var won_recipes: Array = []
var bag := Bag.new()
## Saved loadouts per class (build-discovery B4, B5): class id -> LoadoutBook.
var _loadout_books: Dictionary = {}
## Raw loadout saves read from disk, kept so autotests never overwrite your own loadouts.
var _loadout_saves: Dictionary = {}
## Account-wide rune fusion discoveries (B16).
var recipe_book := RecipeBook.new()
var _fusion_save: Dictionary = {}
## Worn gear, weekly goals and the Wyrd Cache (specs/weekly-progression).
var progression: ProgressionTuning = load("res://data/progression/progression.tres")
var equipment := Equipment.new(progression)
var weekly := WeeklyGoals.new(progression)
## Gold from selling to hub vendors (hub spec H8).
var gold: int = 0
## Best timed dummy trial DPS by "<class>|<gear level>" (hub spec H20).
var best_trials: Dictionary = {}

var _scaling: Resource = null
## Every machine in a party gets the same seed for a level, so its random packs match (D34, N11).
var level_seed: int = randi()
var _forced_affixes: Array[StringName] = []
## Game clock in seconds. Use this instead of the wall clock so recordings and
## slow frames keep every timer in step with the game.
var time: float = 0.0


func _ready() -> void:
	InputSetup.register()
	weekly.equipment = equipment
	weekly.bag = bag
	weekly.loot_table = load("res://data/dungeons/saltgrave/loot.tres")
	equipment.fill_starter()
	load_progress()
	weekly.refresh()
	if _is_autotest():
		gear_tier = 4
	# Developer hook: `-- --class=barrow_knight` picks a class for this run. Autotests play
	# the Stormcaller unless they name a class, whatever class is saved.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			player_class = &"stormcaller"
	for arg in OS.get_cmdline_user_args():
		# Developer hook: `-- --difficulty=hard` starts this run at Mark 1, the old Hard (chain-pull tests).
		if arg == "--difficulty=hard":
			mark = 1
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
			# Older autotests were written for the Training Yard, which used to be the first
			# scene. Runewick is first now, so those start in the yard unless they name a scene.
			if arg.trim_prefix("--autotest=") != "hub":
				_autotest_in_yard.call_deferred()
			var script := load("res://tests/autotest_%s.gd" % arg.trim_prefix("--autotest=")) as GDScript
			if script != null:
				var bot: Node = script.new()
				bot.name = "Autotest"
				add_child(bot)


func _autotest_in_yard() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == RUNEWICK:
		get_tree().change_scene_to_file(TRAINING_YARD)


func _process(delta: float) -> void:
	time += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_gear"):
		var t := load("res://data/tuning/combat_tuning.tres") as CombatTuning
		gear_tier += 1
		if gear_tier >= t.gear_tier_names.size():
			gear_tier = WORN_GEAR
		announce("Gear level: %s (%d%% power)" % [gear_label(t), int(gear_power(t) * 100)], Color.ORANGE)
		gear_changed.emit()
	elif event.is_action_pressed(&"debug_runes"):
		give_test_rune_kit()
	elif event.is_action_pressed(&"debug_next_week"):
		debug_next_week()
	elif event.is_action_pressed(&"debug_god_mode"):
		debug_god_mode = not debug_god_mode
		announce("God mode " + ("ON" if debug_god_mode else "OFF"), Color.ORANGE)
	elif event.is_action_pressed(&"debug_damage"):
		cycle_debug_damage()


## WG3.2, WG4.1: power from worn gear, or from the F7 testing tier.
func gear_power(t: CombatTuning) -> float:
	if gear_tier < 0:
		return equipment.power()
	return t.gear_tier_power[clampi(gear_tier, 0, t.gear_tier_power.size() - 1)]


func gear_label(t: CombatTuning) -> String:
	if gear_tier < 0:
		return "Worn gear (score %.1f)" % equipment.gear_score()
	return t.gear_tier_names[clampi(gear_tier, 0, t.gear_tier_names.size() - 1)]


func gear_score() -> float:
	return equipment.gear_score()


## WG2.1: wear the gear at this bag index. Returns false if it isn't gear you can wear.
func equip_from_bag(index: int) -> bool:
	var item: Dictionary = bag.items[index] if index >= 0 and index < bag.items.size() else {}
	if not equipment.equip_from_bag(bag, index):
		return false
	announce("Equipped %s. Gear score %.1f" % [item.get("name", "?"), equipment.gear_score()], Color(0.6, 1.0, 0.6))
	save_progress()
	gear_changed.emit()
	weekly_changed.emit()
	return true


## WG2.3: " ▲ +5" in green when the piece beats what you wear in its slot, else "".
func upgrade_tag(item: Dictionary) -> String:
	var up := equipment.upgrade_amount(item)
	return " [color=#6f6]▲ +%d[/color]" % up if up > 0 else ""


## WG6.2: a boss died this run.
func record_weekly_boss() -> void:
	_pay_goals(weekly.record_boss())


## WG6.2, WG8.1: a full clear. info = {tier, feats, deaths}; tier is 0 Normal, 1 Hard (later the Mark).
func record_weekly_run(info: Dictionary) -> void:
	var before := weekly.unlocked_choices(weekly.clears_this_week())
	_pay_goals(weekly.record_run(info))
	var after := weekly.unlocked_choices(weekly.clears_this_week())
	if after > before:
		announce("Wyrd Cache: %d of %d choices unlocked for next week" % [after, progression.cache_thresholds.size()], Color(0.75, 0.6, 1.0))
	save_progress()
	weekly_changed.emit()


func _pay_goals(done: Array[Dictionary]) -> void:
	for g in done:
		announce("Weekly goal done: %s" % g["title"], Color(0.75, 0.6, 1.0))
		log_text("Weekly reward: " + weekly.reward_text(g))
	if not done.is_empty():
		save_progress()
		weekly_changed.emit()


## WG7: super rare recipe luck from weekly goals, as a chance.
func wyrd_bonus_chance() -> float:
	return weekly.wyrd_bonus_chance()


## WG5.2 (testing key F8): pretend a week has passed.
func debug_next_week() -> void:
	weekly.debug_week_offset += 1
	weekly.refresh()
	save_progress()
	announce("Testing: skipped to the next week (week %d)" % weekly.week, Color.ORANGE)
	weekly_changed.emit()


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


## Colours per class (body, trim and the HUD name colour), plus your character's look and
## wardrobe from the Cosmetics autoload (cosmetics spec).
func class_look(c: StringName) -> Dictionary:
	var base := base_class_look(c)
	var cosmetics := get_node_or_null(^"/root/Cosmetics")
	return cosmetics.model_look(c, base) if cosmetics != null else base


func base_class_look(c: StringName) -> Dictionary:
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
	change_level(TRAINING_YARD, 0)


func go_to_hub() -> void:
	change_level(RUNEWICK, 0)


## "Exit to hub" in the menu (settings spec S24 to S26). Alone or as party leader this moves everyone.
## A friend can't move the party, so they leave it and go to Runewick on their own.
func exit_to_hub() -> void:
	if Net.is_client():
		Net.leave(true)
	else:
		go_to_hub()


func go_to_bog_yard() -> void:
	change_level(BOG_YARD, 0)


## p_mark 0 = Normal, 1+ = that Mark. Picks this week's affixes for the Mark.
## Old callers may still pass &"normal" or &"hard"; &"hard" means the Mark picked at the Mark Stone.
func go_to_dungeon(p_mark: Variant) -> void:
	var m := 0
	if p_mark is StringName or p_mark is String:
		m = picked_mark if StringName(p_mark) == &"hard" else 0
	else:
		m = int(p_mark)
	change_level(SALTGRAVE, clampi(m, 0, ladder.max_mark))


## The one way to change scene (online co-op spec N8). Offline it just loads the scene. On the
## party leader (host) every friend loads it too, at the same Mark and affixes. A friend can only
## reload the scene they are already in (class stones do that); anything else is the leader's call.
## p_mark -1 keeps the current Mark.
func change_level(path: String, p_mark: int = -1) -> bool:
	if Net.is_client() and path != Net.current_scene_path():
		announce("Only the party leader can move the party.", Color(1.0, 0.6, 0.4))
		return false
	if p_mark >= 0:
		mark = p_mark
		active_affixes = _forced_affixes.duplicate() if not _forced_affixes.is_empty() else ladder.affixes_for(mark, current_week())
	level_seed = randi()
	Net.broadcast_level(path)
	get_tree().call_deferred(&"change_scene_to_file", path)
	return true


## The open zone between the hub and the dungeons (zone spec Z1). It has no Marks.
func go_to_zone() -> void:
	change_level(CAIRNMOOR, 0)


## A level with its own scaling table (an open zone's ZoneData) swaps it in while it is loaded
## (zone spec Z4) and calls reset_scaling() when it closes.
func use_scaling(table: Resource) -> void:
	_scaling = table


func reset_scaling() -> void:
	_scaling = load("res://data/dungeons/saltgrave/dungeon.tres")


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "normal_clears", normal_clears)
	cfg.set_value("progress", "marked_clears", marked_clears)
	cfg.set_value("progress", "unlocked_marks", unlocked_marks)
	cfg.set_value("progress", "best_timed_marks", best_timed_marks)
	cfg.set_value("progress", "picked_mark", picked_mark)
	cfg.set_value("progress", "won_recipes", won_recipes)
	cfg.set_value("progress", "bag", bag.to_save())
	cfg.set_value("progress", "equipment", equipment.to_save())
	cfg.set_value("progress", "weekly", weekly.to_save())
	cfg.set_value("progress", "gold", gold)
	cfg.set_value("progress", "best_trials", best_trials)
	# Autotests keep whatever class you picked yourself.
	cfg.set_value("progress", "player_class", String(_saved_class if _is_autotest() else player_class))
	_save_builds(cfg)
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
	_load_builds(cfg)
	equipment.load_from(cfg.get_value("progress", "equipment", {}))
	weekly.load_from(cfg.get_value("progress", "weekly", {}))
	gold = int(cfg.get_value("progress", "gold", 0))
	best_trials = cfg.get_value("progress", "best_trials", {})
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
	var piece := {"kind": "gear", "name": "Test Carving Bracers", "rarity": "Green", "slot": "Wrists", "item_level": 100, "stats": ""}
	var ok := bag.add(piece)
	for i in 4:
		var r: String = table.runes[rng.randi_range(0, table.runes.size() - 1)]["name"]
		bag.add({"kind": "material", "name": RuneFusion.STONE_PREFIX + r, "count": 2})
	bag.add({"kind": "material", "name": RuneFusion.POLISH_ITEM, "count": 2})
	announce("Test kit: a gear piece, rune stones and Polishing Grit added to your bag" if ok else "Your bag is full", Color.ORANGE)
	save_progress()
