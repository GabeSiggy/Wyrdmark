extends Node
## Autoload "Cosmetics": your character's name and look, the wardrobe and what you have unlocked
## (cosmetics spec). The look belongs to the loaded character; unlocks are shared by all of them.
## Game.save_progress() writes both.

signal look_changed
signal unlocked(item: CosmeticItem)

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


func _ready() -> void:
	catalog = load(CosmeticCatalog.PATH)
	options = load(CreationOptions.PATH)
	load_character()
	if SaveFile.is_test_run():
		look.char_name = "Tester"
		has_character = true
	if not has_character:
		_open_creation_first.call_deferred()


## K1, CH4: with no characters the creation screen opens, whatever scene the game started in.
func _open_creation_first() -> void:
	var scene := get_tree().current_scene
	# The select screen does this itself, after the title (title-screen spec T4).
	if scene != null and scene.scene_file_path in [CREATION_SCENE, Game.CHARACTER_SELECT]:
		return
	open_creation()


## The creation screen for a new character (CH3).
func open_creation() -> void:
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
	Game.save_progress()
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
		Game.save_progress()


# ------------------------------------------------------------ creation and the Mirror

## Saves a character made or edited on the creation screen (K5, K6).
func finish_creation(new_look: CharacterLook, player_class: StringName) -> void:
	if not edit_mode:
		Game.create_character(new_look, player_class)
		return
	look = new_look
	Game.save_progress()
	look_changed.emit()
	cancel_edit()


## Leaves the Mirror for the scene it was opened in.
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


func start_run() -> void:
	run_unlocks.clear()


# ------------------------------------------------------------ the loaded character

## Reads the look of the character Game has loaded, and the shared unlocks.
func load_character() -> void:
	if Game.store == null:
		refresh()
		return
	collection = CosmeticCollection.from_save(SaveFile.value(Game.store.account, "account", "collection", {}))
	if Game.character_id > 0:
		set_character(read_look(Game.store.read(Game.character_id)))


func set_character(new_look: CharacterLook) -> void:
	look = new_look
	has_character = true
	run_unlocks.clear()
	refresh()
	look_changed.emit()


## The look saved in a character file. A file without one gives a plain look.
func read_look(cfg: ConfigFile) -> CharacterLook:
	var saved := CharacterLook.from_save(SaveFile.value(cfg, "character", "look", {}))
	saved.clamp_to(options)
	return saved
