extends Node
## Autoload "Cosmetics": your character's name and look, the wardrobe and what you have unlocked
## (cosmetics spec). Kept apart from Game so the two save files and scripts stay small.
## Saved in user://wyrdmark_character.cfg. Autotests never overwrite it.

signal look_changed
signal unlocked(item: CosmeticItem)

const SAVE_PATH := "user://wyrdmark_character.cfg"
const CREATION_SCENE := "res://scenes/character_creation.tscn"

var catalog: CosmeticCatalog
var options: CreationOptions
var look := CharacterLook.new()
var collection := CosmeticCollection.new()
var has_character: bool = false
## True while the Mirror has the creation screen open for an existing character (K6).
var edit_mode: bool = false
## Where the Mirror sends you back to.
var return_scene: String = ""
## Names of cosmetics unlocked since the current dungeon run started (K18).
var run_unlocks: Array[String] = []
var _autotest: bool = false


func _ready() -> void:
	catalog = load(CosmeticCatalog.PATH)
	options = load(CreationOptions.PATH)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--autotest="):
			_autotest = true
	load_character()
	if not has_character and _autotest:
		look.char_name = "Tester"
		has_character = true
	refresh()
	if not has_character:
		_open_creation_first.call_deferred()


## K1: the first launch shows the creation screen, whatever scene the game started in.
func _open_creation_first() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == CREATION_SCENE:
		return
	edit_mode = false
	get_tree().change_scene_to_file(CREATION_SCENE)


## The dictionary ClassModel.build() reads for a class, starting from its base colours.
func model_look(player_class: StringName, base: Dictionary) -> Dictionary:
	return look.model_look(player_class, base, options, catalog)


func is_unlocked(id: StringName) -> bool:
	return collection.is_unlocked(id)


func title_text() -> String:
	var t := catalog.find(look.title)
	return t.display_name if t != null and is_unlocked(t.id) else ""


## Wear a look or dye on the current class (K7, K10), or pick a title (K13).
func equip(slot: String, id: StringName) -> void:
	if slot == "title":
		look.title = id
	else:
		look.set_slot(Game.player_class, slot, id)
	save_character()
	look_changed.emit()


# ------------------------------------------------------------ unlock events

func record_feat(feat_id: StringName) -> void:
	collection.feats_done[String(feat_id)] = true
	refresh()


func record_boss_kill(boss_id: StringName) -> void:
	collection.bosses_killed[String(boss_id)] = true
	refresh()


func record_loot(item_name: String) -> void:
	collection.looted[item_name] = true
	refresh()


## Unlocks everything now earned, announces it and saves (K12, K16).
func refresh() -> void:
	var fresh := collection.refresh(catalog, Game.normal_clears, Game.marked_clears)
	var earned := fresh.filter(func(it: CosmeticItem) -> bool: return it.source != CosmeticItem.Source.STARTER)
	for it: CosmeticItem in earned:
		var what := "Title" if it.kind == CosmeticItem.Kind.TITLE else ("Dye" if it.kind == CosmeticItem.Kind.DYE else "Look")
		run_unlocks.append("%s: %s" % [what, it.display_name])
		if earned.size() <= 2:
			Game.announce("New %s unlocked: %s  (U to open your Wardrobe)" % [what.to_lower(), it.display_name], Color(1.0, 0.85, 0.3))
		unlocked.emit(it)
	if earned.size() > 2:
		Game.announce("%d new cosmetics unlocked!  (U to open your Wardrobe)" % earned.size(), Color(1.0, 0.85, 0.3))
	if not fresh.is_empty():
		save_character()


# ------------------------------------------------------------ creation and the Mirror

## Saves a character made or edited on the creation screen (K5, K6).
func finish_creation(new_look: CharacterLook, player_class: StringName) -> void:
	look = new_look
	has_character = true
	save_character()
	look_changed.emit()
	if edit_mode:
		edit_mode = false
		get_tree().change_scene_to_file(return_scene if return_scene != "" else Game.TRAINING_YARD)
		return
	Game.player_class = player_class
	if not _autotest:
		Game._saved_class = player_class
		Game.save_progress()
	go_home()


func cancel_edit() -> void:
	edit_mode = false
	get_tree().change_scene_to_file(return_scene if return_scene != "" else Game.TRAINING_YARD)


func open_mirror() -> void:
	if Net.is_online():
		# The creation screen is its own scene, so using it would drop you out of the party's world.
		Game.announce("Leave the party to use the Mirror. Your Wardrobe (%s) still works." % Settings.key_for(&"toggle_wardrobe"), Color(1.0, 0.8, 0.5))
		return
	edit_mode = true
	var scene := get_tree().current_scene
	return_scene = scene.scene_file_path if scene != null else ""
	get_tree().change_scene_to_file.call_deferred(CREATION_SCENE)


## The hub when it exists (Runewick), otherwise the Training Yard.
func go_home() -> void:
	if Game.has_method(&"go_to_hub"):
		Game.call(&"go_to_hub")
	else:
		Game.go_to_training_yard()


func start_run() -> void:
	run_unlocks.clear()


# ------------------------------------------------------------ save

func save_character() -> void:
	if _autotest:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("character", "look", look.to_save())
	cfg.set_value("character", "collection", collection.to_save())
	cfg.save(SAVE_PATH)


func load_character() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var d: Dictionary = cfg.get_value("character", "look", {})
	if d.is_empty():
		return
	look = CharacterLook.from_save(d)
	look.clamp_to(options)
	collection = CosmeticCollection.from_save(cfg.get_value("character", "collection", {}))
	has_character = look.char_name != ""
