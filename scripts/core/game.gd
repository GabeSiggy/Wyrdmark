extends Node
## Autoload "Game": run settings, debug switches, saved progress and scene changes.

signal announced(text: String, color: Color)
signal log_line(text: String)
## A dungeon run ended (mark ladder spec L16). mark 0 = Normal. timed = beat par with no testing keys.
signal run_finished(dungeon_id: StringName, mark: int, timed: bool, upgrade: int)

const CHARACTER_SELECT := "res://scenes/character_select.tscn"
const TRAINING_YARD := "res://scenes/training_yard.tscn"
const SALTGRAVE := "res://scenes/saltgrave_barrow.tscn"
## Test room for Wispmire Hollow's bog rules (WT1).
const BOG_YARD := "res://scenes/bog_yard.tscn"
## Dungeon 2, Wispmire Hollow (specs/wispmire-hollow).
const WISPMIRE := "res://scenes/wispmire_hollow.tscn"
## Saltgrave as a mega dungeon (specs/salt-court), first playable version.
const SALT_COURT := "res://scenes/salt_court.tscn"
const STREET_WATCH := "res://prototypes/street_watch/watch.tscn"
## The hub town (specs/hub-town): every session starts here and every run ends here.
const RUNEWICK := "res://scenes/runewick.tscn"
const CAIRNMOOR := "res://scenes/cairnmoor.tscn"

## The saved characters (specs/character-select). Null in test runs, so tests save nothing (SF5).
var store: CharacterStore = null
## The loaded character's number in the store. 0 = none, and then nothing is saved.
var character_id: int = 0
## The class being played, saved with the character. Runewick's class stones switch it for testing.
var player_class: StringName = &"stormcaller"
## Playing the trial version of the class, if it has one. Never saved, so a restart is always the normal class.
var class_trial: bool = false
## Builds made in the four-spell trial. Kept apart from your saved builds, and never saved.
var _four_books: Dictionary = {}

## 1 to 3. Solo it stays 1; online, Net sets it to the number of players (spec N3).
var party_size: int = 1
## Playtesting alone: enemy groups come as big as for this many players (0 = as many as you are).
var pretend_party: int = 0
## The Mark of this run (mark ladder spec): 0 = Normal, 1 to 10 = Mark 1 to Mark 10. Replaces Hard mode.
var mark: int = 0
## The last Mark picked at a Mark Stone (saved). It is remembered while the party goes in on Normal.
var picked_mark: int = 1
## True while the entrances in Hawmoor lead to Normal (saved, hub-town H27).
var normal_picked: bool = true
## Affixes on for this run, set when the run starts.
var active_affixes: Array[StringName] = []
var ladder: MarkLadder = null

var debug_god_mode: bool = false
var debug_damage_multiplier: float = 1.0
## Testing switch (F10, third press): any hit from the player kills the enemy or boss outright.
var debug_one_shot: bool = false
## Testing switch: abilities are ready again at once (the global cooldown stays).
var debug_no_cooldowns: bool = false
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
## Raw loadout saves read from disk, for classes whose LoadoutBook hasn't been opened yet.
var _loadout_saves: Dictionary = {}
## Account-wide rune fusion discoveries (B16).
var recipe_book := RecipeBook.new()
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
## Dungeon starting spot picked by hand instead of rolled ("" = roll): the F5 testing key, or
## `-- --start=reef` on the command line. The host's choice is sent to friends (dungeon spec D48).
var forced_start: StringName = &""
var _command_line_start: StringName = &""
## Game clock in seconds. Use this instead of the wall clock so recordings and
## slow frames keep every timer in step with the game.
var time: float = 0.0


func _ready() -> void:
	InputSetup.register()
	weekly.equipment = equipment
	weekly.bag = bag
	weekly.loot_table = load("res://data/dungeons/saltgrave/loot.tres")
	equipment.fill_starter()
	if not SaveFile.is_test_run():
		store = CharacterStore.new()
		character_id = store.last_played()
		load_progress()
	weekly.refresh()
	if SaveFile.is_test_run():
		gear_tier = 4
	# Developer hook: `-- --class=barrow_knight` picks a class for this run.
	for arg in OS.get_cmdline_user_args():
		# Developer hook: `-- --difficulty=hard` starts this run at Mark 1, the old Hard (chain-pull tests).
		if arg == "--difficulty=hard":
			mark = 1
		if arg.begins_with("--class="):
			var c := StringName(arg.trim_prefix("--class="))
			if c in ClassData.IDS or (c in ClassData.TRIAL_IDS and SaveFile.is_test_run()):
				player_class = c
	# Developer hook: `-- --four-spells` starts with the four-spell trial on.
	FourSpells.on = "--four-spells" in OS.get_cmdline_user_args()
	if "--fury" in OS.get_cmdline_user_args():
		FourSpells.variant = &"fury"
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
	# Developer hook: `-- --start=ship` always starts Saltgrave there. Autotests start on the beach
	# unless they say otherwise, so they are the same every time.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest=") and _command_line_start == &"":
			_command_line_start = &"shingle"
		elif arg.begins_with("--start="):
			_command_line_start = StringName(arg.trim_prefix("--start="))
		elif arg.begins_with("--party="):
			party_size = clampi(int(arg.trim_prefix("--party=")), 1, Net.MAX_PLAYERS)
	if _command_line_start == &"roll":
		_command_line_start = &""
	forced_start = _command_line_start
	# Developer hook: `godot -- --autotest=NAME` runs res://tests/autotest_NAME.gd,
	# a script that plays the game by itself and takes screenshots.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			# Most autotests play in the Training Yard, so they start there unless they name a scene.
			if not arg.trim_prefix("--autotest=") in ["hub", "visits", "characters", "scenery", "perf"]:
				_autotest_in_yard.call_deferred()
			var script := load("res://tests/autotest_%s.gd" % arg.trim_prefix("--autotest=")) as GDScript
			if script == null or not script.can_instantiate():
				printerr("FAIL there is no working autotest at tests/autotest_%s.gd" % arg.trim_prefix("--autotest="))
				get_tree().quit(1)
				return
			var bot: Node = script.new()
			bot.name = "Autotest"
			add_child(bot)


func _autotest_in_yard() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path in [CHARACTER_SELECT, RUNEWICK]:
		get_tree().change_scene_to_file(TRAINING_YARD)


func _process(delta: float) -> void:
	time += delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"admin_panel"):
		AdminPanel.show_in(get_tree())
	elif event.is_action_pressed(&"debug_gear"):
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


## Stats, enchants and vows of worn gear. The F7 testing tiers stand for finished gear, so they add
## nothing on top (gearing spec R18.5).
func gear_stats(for_class: StringName) -> GearStats:
	return equipment.stats(for_class) if gear_tier < 0 else GearStats.new()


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
	announce("Equipped %s. Gear score %.1f" % [ShownNames.of_item(item), equipment.gear_score()], Color(0.6, 1.0, 0.6))
	save_progress()
	gear_changed.emit()
	weekly_changed.emit()
	return true


## WG2.3: " ▲ +5" in green when the piece beats what you wear in its slot, else "".
func upgrade_tag(item: Dictionary) -> String:
	var up := equipment.upgrade_amount(item)
	return " [color=#6f6]▲ +%d[/color]" % up if up > 0 else ""


## R22.2: how a piece compares with what you wear in its slot, or "".
func compare_text(item: Dictionary) -> String:
	return GearStats.difference_text(item, equipment.item_in(String(item.get("slot", ""))))


## Call after an enchant or vow changed: saves, and updates fights if the piece is worn.
func gear_changed_by_hand() -> void:
	save_progress()
	gear_changed.emit()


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
	var d := ClassData.of(player_class)
	var four := FourSpells.class_script(player_class)
	if four != null:
		return four.new()
	return (d.trial_script if class_trial and d.trial_script != null else d.combat_script).new()


## Turns the class's trial version on or off and reloads the level (balance-knight spec BK10).
func toggle_class_trial() -> void:
	class_trial = not class_trial
	save_progress()
	change_level(Net.current_scene_path(), 0, forced_start)


## Turns the four-spell trial on or off and reloads the level (four-spells FS1).
func toggle_four_spells() -> void:
	FourSpells.on = not FourSpells.on
	save_progress()
	change_level(Net.current_scene_path(), 0, forced_start)


## The other way to play a class that has two in the trial: its own spells on the bar, and the yard again.
func set_four_variant(v: StringName) -> void:
	FourSpells.variant = v
	_four_books.erase(player_class)
	change_level(Net.current_scene_path(), 0, forced_start)


func class_title(c: StringName) -> String:
	return ClassData.of(c).title


## Colours per class (body, trim and the HUD name colour), plus your character's look and
## wardrobe from the Cosmetics autoload (cosmetics spec).
func class_look(c: StringName) -> Dictionary:
	return Cosmetics.model_look(c, base_class_look(c))


func base_class_look(c: StringName) -> Dictionary:
	var d := ClassData.of(c)
	return {"body": d.body_color, "trim": d.trim_color, "ui": d.ui_color}


## Switches class and reloads the level you are in (CH9).
func switch_class(c: StringName) -> void:
	if c == player_class or not (c in ClassData.IDS):
		return
	player_class = c
	save_progress()
	change_level(Net.current_scene_path(), 0, forced_start)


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
	var v: float = 1.0
	if kind == &"health":
		v = Party.by_size(_scaling.health_by_party_size, party_size)
		if ladder != null:
			v *= ladder.health_scale(mark)
	else:
		v = Party.by_size(_scaling.damage_by_party_size, party_size)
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
## The difficulty the party goes in at from Hawmoor: the leader's pick, 0 for Normal (hub-town H29).
func shown_mark() -> int:
	if Net.is_client():
		return Net.party_mark
	return 0 if normal_picked else clampi(picked_mark, 1, unlocked_mark())


## The Mark for the red portals in the yard and on the moor. They have no Normal.
func portal_mark() -> int:
	return clampi(picked_mark, 1, unlocked_mark())


## Picks the difficulty in Hawmoor. Normal keeps the last Mark for later.
func pick_difficulty(p_mark: int) -> void:
	normal_picked = p_mark <= 0
	if p_mark > 0:
		picked_mark = p_mark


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
		Net.leave_party(true)
	else:
		go_to_hub()


func go_to_bog_yard() -> void:
	change_level(BOG_YARD, 0)


func go_to_wispmire() -> void:
	change_level(WISPMIRE, 0)


func go_to_salt_court() -> void:
	change_level(SALT_COURT, 0)


## p_mark 0 = Normal, 1+ = that Mark. Picks this week's affixes for the Mark.
func go_to_dungeon(p_mark: int) -> void:
	change_level(SALTGRAVE, clampi(p_mark, 0, ladder.max_mark))


## How many players the enemy groups are made for. Health and damage always follow the real party.
func group_size() -> int:
	return pretend_party if pretend_party > 0 and not Net.is_online() else party_size


## The one way to change scene (online co-op spec N8). Offline it just loads the scene. On the
## party leader (host) every friend loads it too, at the same Mark and affixes. A friend can only
## reload the scene they are already in (class stones do that); anything else is the leader's call.
## p_mark -1 keeps the current Mark.
## True after the F5 testing key: the run doesn't count for Low Tide or the Mark timer.
func start_was_forced_by_key() -> bool:
	return forced_start != _command_line_start


func change_level(path: String, p_mark: int = -1, start: StringName = &"") -> bool:
	if Net.is_client() and path != Net.current_scene_path():
		announce("Only the party leader can move the party.", Color(1.0, 0.6, 0.4))
		return false
	if p_mark >= 0:
		mark = p_mark
		active_affixes = _forced_affixes.duplicate() if not _forced_affixes.is_empty() else ladder.affixes_for(mark, current_week())
	if path not in [SALT_COURT, STREET_WATCH]:
		pretend_party = 0
	if not Net.is_client():  # A friend who loads the level again must build the leader's level.
		level_seed = randi()
		forced_start = start if start != &"" else _command_line_start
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


# ---------------------------------------------------------------- characters (specs/character-select)

## One line per saved character for the select screen: {id, look, class, gear_score} (CH1).
func character_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if store == null:
		return out
	for id in store.ids():
		var cfg := store.read(id)
		if cfg.get_sections().is_empty():
			continue
		var worn := Equipment.new(progression)
		worn.load_from(_saved(cfg, "equipment", {}))
		out.append({"id": id, "look": Cosmetics.read_look(cfg), "class": _saved_class(cfg), "gear_score": worn.gear_score()})
	return out


## Loads a saved character and enters the world (CH2).
func play_character(id: int) -> void:
	character_id = id
	load_progress()
	weekly.refresh()
	Cosmetics.load_character()
	save_progress()
	go_to_hub()


## Starts a new character with nothing but starter gear and enters the world (CH3).
func create_character(look: CharacterLook, c: StringName) -> void:
	character_id = store.next_id() if store != null else 0
	_read_progress(ConfigFile.new())
	weekly.refresh()
	player_class = c
	Cosmetics.set_character(look)
	save_progress()
	go_to_hub()


func delete_character(id: int) -> void:
	if store.remove(id) and id == character_id:
		# Nothing is loaded now, so a later save can't bring the character back.
		character_id = 0
		Cosmetics.has_character = false


## Saves and opens the character select screen (CH6). Not for a party: that would leave its world.
func go_to_character_select() -> void:
	save_progress()
	mark = 0
	active_affixes = []
	get_tree().change_scene_to_file.call_deferred(CHARACTER_SELECT)


## Saves everything: the loaded character, and what all characters share.
func save_progress() -> void:
	if store == null or character_id <= 0:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "normal_clears", normal_clears)
	cfg.set_value("progress", "marked_clears", marked_clears)
	cfg.set_value("progress", "unlocked_marks", unlocked_marks)
	cfg.set_value("progress", "best_timed_marks", best_timed_marks)
	cfg.set_value("progress", "picked_mark", picked_mark)
	cfg.set_value("progress", "normal_picked", normal_picked)
	cfg.set_value("progress", "won_recipes", won_recipes)
	cfg.set_value("progress", "bag", bag.to_save())
	cfg.set_value("progress", "equipment", equipment.to_save())
	cfg.set_value("progress", "weekly", weekly.to_save())
	cfg.set_value("progress", "gold", gold)
	cfg.set_value("progress", "best_trials", best_trials)
	cfg.set_value("progress", "player_class", String(player_class))
	_save_loadouts(cfg)
	cfg.set_value("character", "look", Cosmetics.look.to_save())
	store.write(character_id, cfg)
	store.account.set_value("account", "fusions", recipe_book.to_save())
	store.account.set_value("account", "collection", Cosmetics.collection.to_save())
	store.account.set_value("account", "last_played", character_id)
	store.save_account()


func load_progress() -> void:
	recipe_book.load_from(SaveFile.value(store.account, "account", "fusions", {}))
	_read_progress(store.read(character_id) if character_id > 0 else ConfigFile.new())


## Replaces all progress with what is in `cfg`. An empty one gives a brand new character.
func _read_progress(cfg: ConfigFile) -> void:
	normal_clears = _saved(cfg, "normal_clears", 0)
	marked_clears = _saved(cfg, "marked_clears", _saved(cfg, "hard_clears", 0))
	unlocked_marks = _saved(cfg, "unlocked_marks", {})
	best_timed_marks = _saved(cfg, "best_timed_marks", {})
	picked_mark = _saved(cfg, "picked_mark", 1)
	normal_picked = _saved(cfg, "normal_picked", true)
	won_recipes = _saved(cfg, "won_recipes", [])
	bag.load_from(_saved(cfg, "bag", []))
	equipment.load_from(_saved(cfg, "equipment", {}))
	weekly.load_from(_saved(cfg, "weekly", {}))
	gold = _saved(cfg, "gold", 0)
	best_trials = _saved(cfg, "best_trials", {})
	player_class = _saved_class(cfg)
	_loadout_books.clear()
	_loadout_saves = SaveFile.value(cfg, "loadouts", "books", {})


func _saved_class(cfg: ConfigFile) -> StringName:
	var c := StringName(_saved(cfg, "player_class", ""))
	return c if c in ClassData.IDS else &"stormcaller"


func _saved(cfg: ConfigFile, key: String, default: Variant) -> Variant:
	return SaveFile.value(cfg, "progress", key, default)


# ---------------------------------------------------------------- loadouts and rune discoveries

## The class's 3 saved loadouts (B4, B5).
func loadout_book(class_id: StringName) -> LoadoutBook:
	if FourSpells.on:
		if not _four_books.has(class_id):
			_four_books[class_id] = LoadoutBook.with_default(FourSpells.starter(class_id))
		return _four_books[class_id]
	if _loadout_books.has(class_id):
		return _loadout_books[class_id]
	var cd := ClassData.of(class_id)
	var default_l := Loadout.from_list(cd.default_loadout)
	var kinds := Loadout.kinds_of(cd.load_pool())
	var book: LoadoutBook
	if not _loadout_saves.has(String(class_id)):
		book = LoadoutBook.with_default(default_l)
	else:
		book = LoadoutBook.from_dict(_loadout_saves[String(class_id)], default_l, kinds)
	_loadout_books[class_id] = book
	return book


func _save_loadouts(cfg: ConfigFile) -> void:
	var saves := _loadout_saves.duplicate(true)
	for c: StringName in _loadout_books:
		saves[String(c)] = (_loadout_books[c] as LoadoutBook).to_dict()
	cfg.set_value("loadouts", "books", saves)


## Testing key F4: a plain test gear piece, a few rune stones and Polishing Grit, so the
## carving bench can be tried without farming bosses (A163).
func give_test_rune_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var table := load("res://data/runes/rune_table.tres") as RuneTable
	var piece := {"kind": "gear", "name": "Test Vow Bracers", "rarity": "Green", "slot": "Wrists", "item_level": 100, "rolls": {}}
	var ok := bag.add(piece)
	for i in 4:
		var r: String = table.runes[rng.randi_range(0, table.runes.size() - 1)]["name"]
		bag.add({"kind": "material", "name": RuneFusion.STONE_PREFIX + r, "count": 2})
	bag.add({"kind": "material", "name": RuneFusion.POLISH_ITEM, "count": 2})
	announce("Test kit: a gear piece, vow stones and Oathbreaker's Salt added to your bag" if ok else "Your bag is full", Color.ORANGE)
	save_progress()
